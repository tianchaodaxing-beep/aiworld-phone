import base64
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path

from adapter import ACK, HELLO, Audit, TOKEN_ENV, TOKEN_FILE_ENV, bridge, load_token, main, ssh_command


class AdapterTest(unittest.TestCase):
    TOKEN = base64.urlsafe_b64encode(bytes(range(32))).rstrip(b"=")

    def test_ssh_accepts_only_an_alias_and_preserves_loopback_target(self):
        command = ssh_command("hk-test", 22410)
        self.assertEqual(command[-3:], ["-W", "127.0.0.1:22410", "hk-test"])
        self.assertIn("StrictHostKeyChecking=yes", command)
        for alias in ("-oProxyCommand=bad", "name with space", "user@host", ""):
            with self.assertRaises(ValueError):
                ssh_command(alias, 22410)

    def test_token_sources_and_canonical_length(self):
        with tempfile.TemporaryDirectory() as temp:
            file = Path(temp) / "local"
            file.write_bytes(self.TOKEN + b"\n")
            self.assertEqual(load_token({TOKEN_ENV: self.TOKEN.decode()}), self.TOKEN)
            self.assertEqual(load_token({TOKEN_FILE_ENV: str(file)}), self.TOKEN)
            for env in (
                {}, {TOKEN_ENV: "short"}, {TOKEN_ENV: self.TOKEN.decode(), TOKEN_FILE_ENV: str(file)},
                {TOKEN_ENV: (self.TOKEN[:-1] + b"9").decode()},
            ):
                with self.assertRaises(ValueError):
                    load_token(env)

    def test_file_encoding_error_explains_how_to_save_without_disclosing_token(self):
        with tempfile.TemporaryDirectory() as temp:
            file = Path(temp) / "token"
            token = self.TOKEN.decode("ascii")
            for content in (
                token.encode("utf-8-sig"),
                b"\xff\xfe" + token.encode("utf-16-le"),
                b"\xfe\xff" + token.encode("utf-16-be"),
                token.encode("utf-16-le"),
            ):
                with self.subTest(prefix=content[:2]):
                    file.write_bytes(content)
                    errors = io.StringIO()
                    with (
                        patch.dict(os.environ, {TOKEN_FILE_ENV: str(file)}, clear=True),
                        patch.object(sys, "argv", ["adapter.py", "--port", "22410", "--ssh-host", "hk-test"]),
                        patch.object(sys, "stderr", errors),
                        patch("adapter.subprocess.Popen") as ssh,
                    ):
                        self.assertEqual(main(), 1)
                        ssh.assert_not_called()
                    self.assertIn("token file encoding", errors.getvalue())
                    self.assertIn("UTF-8 without BOM", errors.getvalue())
                    self.assertNotIn(token, errors.getvalue())
                    self.assertNotIn(str(file), errors.getvalue())

    def test_logs_only_allowed_names_and_summary_and_masks_input(self):
        output = io.StringIO()
        audit = Audit(output)
        audit.sent(b'{"method":"tools/call","id":1,"params":{"name":"type","arguments":{"text":"private"}}}\n')
        audit.sent(b'{"method":"tools/call","id":2,"params":{"name":"private"}}\n')
        audit.received(b'{"id":1,"result":{"content":[{"text":"private"}],"isError":false}}\n')
        audit.disconnected()
        self.assertNotIn("private", output.getvalue())
        rows = [json.loads(line) for line in output.getvalue().splitlines()]
        self.assertTrue(all(row["time"] for row in rows))
        self.assertEqual([(row["tool"], row["result"]) for row in rows],
                         [("type", "ok"), ("unknown", "disconnected")])
        self.assertEqual(rows[0]["input"], "••••")

    def test_handshake_precedes_unchanged_stdio(self):
        request = b'{ "jsonrpc" : "2.0", "id":1, "method":"ping" }\n'
        fixture = (
            "import sys\n"
            "stdin, stdout = sys.stdin.buffer, sys.stdout.buffer\n"
            f"if stdin.readline() != {HELLO + self.TOKEN + bytes([10])!r}: sys.exit(2)\n"
            f"stdout.write({ACK!r}); stdout.flush()\n"
            "stdout.write(stdin.readline()); stdout.flush()\n"
        )
        with subprocess.Popen([sys.executable, "-c", fixture], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as proc:
            target = io.BytesIO()
            self.assertTrue(bridge(proc, self.TOKEN, Audit(io.StringIO()), io.BytesIO(request), target))
            self.assertEqual(target.getvalue(), request)
            self.assertEqual(proc.wait(timeout=3), 0)

    def test_rejected_handshake_never_reads_mcp_stdin(self):
        class Unreadable:
            def readline(self, _limit):
                raise AssertionError("MCP input was read before authentication")

        fixture = "import sys; sys.stdin.buffer.readline(); print('Denied', flush=True)"
        with subprocess.Popen([sys.executable, "-c", fixture], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as proc:
            target = io.BytesIO()
            self.assertFalse(bridge(proc, self.TOKEN, Audit(io.StringIO()), Unreadable(), target, handshake_timeout=3))
            self.assertEqual(target.getvalue(), b"")
