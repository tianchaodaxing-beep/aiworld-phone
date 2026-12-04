"""Local stdio adapter. The SSH stream carries a handshake followed by MCP lines."""
import argparse
import base64
import binascii
import datetime
import json
import os
import queue
import re
import subprocess
import sys
import threading
from pathlib import Path

TOKEN_ENV = "AIWORLD_PHONE_LINK_TOKEN"
TOKEN_FILE_ENV = "AIWORLD_PHONE_LINK_TOKEN_FILE"
HELLO = b"AIWORLD-PHONE-LINK/1 "
ACK = b"AIWORLD-PHONE-LINK/1 OK\n"
MAX_LINE = 16 * 1024 * 1024
TOOLS = frozenset({
    "apps", "open", "intent", "calendar_list", "notify", "screen",
    "collect", "focus_text", "tap", "type", "scroll", "tap_xy", "key",
    "handoff", "update_check_now",
})


class TokenFileEncodingError(ValueError):
    pass


def load_token(env):
    value, filename = env.get(TOKEN_ENV), env.get(TOKEN_FILE_ENV)
    if bool(value) == bool(filename):
        raise ValueError("Set exactly one token source")
    if filename:
        with Path(filename).open("rb") as source:
            content = source.read(128)
        if b"\0" in content or not content.isascii():
            raise TokenFileEncodingError(
                "The token file encoding is invalid. Save the file again as UTF-8 without BOM "
                "(not UTF-16) and keep the token on one line."
            )
        value = content.decode("ascii").strip()
    if not re.fullmatch(r"[A-Za-z0-9_-]{43}", value or ""):
        raise ValueError("Invalid token")
    encoded = value.encode("ascii")
    raw = base64.b64decode(encoded + b"=", altchars=b"-_", validate=True)
    if len(raw) != 32 or base64.urlsafe_b64encode(raw).rstrip(b"=") != encoded:
        raise ValueError("Invalid token")
    return encoded


def read_line(stream):
    line = stream.readline(MAX_LINE + 1)
    if line and (len(line) > MAX_LINE or not line.endswith(b"\n")):
        raise ValueError("Invalid MCP frame")
    return line


def request_id(message):
    value = message.get("id")
    if type(value) in (int, str):
        return (type(value), value)
    return None


class Audit:
    def __init__(self, output):
        self.output = output
        self.pending = {}
        self.closed = False
        self.lock = threading.Lock()

    def _write(self, tool, result):
        entry = {
            "time": datetime.datetime.now(datetime.timezone.utc).isoformat(),
            "tool": tool,
            "result": result,
        }
        if tool == "type":
            entry["input"] = "••••"
        self.output.write(json.dumps(entry) + "\n")
        self.output.flush()

    def sent(self, raw):
        message = self._parse(raw)
        if message.get("method") != "tools/call":
            return
        args = message.get("params")
        tool = args.get("name") if isinstance(args, dict) else None
        tool = tool if isinstance(tool, str) and tool in TOOLS else "unknown"
        key = request_id(message)
        with self.lock:
            if self.closed:
                raise ValueError("Phone link closed")
            if key is None:
                self._write(tool, "invalid_request")
            else:
                if key in self.pending or len(self.pending) >= 128:
                    self._write(tool, "rejected")
                    raise ValueError("Invalid tool request ID")
                self.pending[key] = tool

    def received(self, raw):
        message = self._parse(raw)
        key = request_id(message)
        with self.lock:
            tool = self.pending.pop(key, None)
            if tool is None:
                return
            result = message.get("result")
            if "error" in message or not isinstance(result, dict) or result.get("isError") is True:
                self._write(tool, "error")
            else:
                self._write(tool, "ok")

    def disconnected(self):
        with self.lock:
            self.closed = True
            for tool in self.pending.values():
                self._write(tool, "disconnected")
            self.pending.clear()

    @staticmethod
    def _parse(raw):
        try:
            message = json.loads(raw)
        except (ValueError, RecursionError):
            return {}
        return message if isinstance(message, dict) else {}


def bridge(process, token, audit, source, target, *, handshake_timeout=15):
    handshake = queue.Queue(maxsize=1)
    done = threading.Event()
    failed = threading.Event()

    def receive():
        try:
            answer = process.stdout.readline(len(ACK) + 1)
            handshake.put(answer)
            if answer != ACK:
                return
            while line := read_line(process.stdout):
                audit.received(line)
                target.write(line)
                target.flush()
        except (OSError, ValueError):
            failed.set()
        finally:
            done.set()

    def send():
        try:
            while not done.is_set() and (line := read_line(source)):
                if done.is_set():
                    return
                audit.sent(line)
                process.stdin.write(line)
                process.stdin.flush()
        except (OSError, ValueError):
            failed.set()
            process.terminate()
        finally:
            process.stdin.close()

    process.stdin.write(HELLO + token + b"\n")
    process.stdin.flush()
    threading.Thread(target=receive, daemon=True).start()
    try:
        if handshake.get(timeout=handshake_timeout) != ACK:
            return False
    except queue.Empty:
        return False
    # No input is read before authentication and nothing is retried after EOF.
    threading.Thread(target=send, daemon=True).start()
    done.wait()
    audit.disconnected()
    return not failed.is_set()


def ssh_command(host, port):
    if not re.fullmatch(r"[A-Za-z0-9_][A-Za-z0-9_.-]{0,252}", host):
        raise ValueError("Invalid SSH alias")
    if not 1 <= port <= 65535:
        raise ValueError("Port must be between 1 and 65535")
    return [
        "ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=yes",
        "-o", "ConnectTimeout=10", "-o", "ServerAliveInterval=15",
        "-o", "ServerAliveCountMax=2", "-W", f"127.0.0.1:{port}", host,
    ]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, required=True)
    parser.add_argument("--ssh-host", required=True, help="Existing OpenSSH host alias")
    options = parser.parse_args()
    try:
        command = ssh_command(options.ssh_host, options.port)
    except ValueError as error:
        parser.error(str(error))
    try:
        token = load_token(os.environ)
    except TokenFileEncodingError as error:
        print(f"Phone link: {error}", file=sys.stderr)
        return 1
    except (OSError, ValueError, binascii.Error):
        print("Phone link: set one valid token source.", file=sys.stderr)
        return 1
    child_env = {k: v for k, v in os.environ.items()
                 if k.upper() not in {TOKEN_ENV, TOKEN_FILE_ENV}}
    try:
        directory = Path.home() / ".aiworld-phone-link"
        directory.mkdir(mode=0o700, exist_ok=True)
        fd = os.open(directory / "operations.jsonl", os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
        with os.fdopen(fd, "a", encoding="utf-8") as output:
            process = subprocess.Popen(
                command, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL, env=child_env,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
            )
            try:
                if bridge(process, token, Audit(output), sys.stdin.buffer, sys.stdout.buffer):
                    return 0
            finally:
                if process.poll() is None:
                    process.terminate()
                process.wait(timeout=5)
    except (OSError, ValueError, subprocess.SubprocessError):
        pass
    print("Phone link: SSH stream or pairing failed.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
