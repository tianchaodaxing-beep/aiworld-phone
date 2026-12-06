# AIWorld phone link

See the bundled [English guide](../../../docs/guide/en/04-phone-control.md) or
[中文指南](../../../docs/guide/zh/04-phone-control.md) to pair a phone.
The [T3 Code example](t3-mcp.example.json) uses your existing SSH alias, the relay's loopback port and a local token-file path.
Replace `YOUR_HK_SSH_ALIAS` with your local alias. T3 Code
loads new MCP settings when it next starts an agent session. See the
[T3 Code settings documentation](https://t3.codes/docs/tools).

The adapter requires Python 3.11+ and OpenSSH on PATH. Supply exactly one
token source via `AIWORLD_PHONE_LINK_TOKEN_FILE` or
`AIWORLD_PHONE_LINK_TOKEN`. The token is absent from argv, SSH's environment,
MCP output and the operation log. Each tool call writes a JSON line with its
UTC time, known tool name and outcome to `~/.aiworld-phone-link/operations.jsonl`.
Text inputs are represented by `••••`. The adapter never stores request or
response bodies and never reconnects or repeats a request.

The connector follows [OpenSSH remote forwarding](https://man.openbsd.org/ssh#R):
it requests a listener at exactly `127.0.0.1:<port>` on the relay. The relay
must enforce `GatewayPorts no` or `GatewayPorts clientspecified`. A server with
`GatewayPorts yes` can override the client's bind address. The phone pins
the host fingerprint and the PC checks the relay's known host key.

[MCP transport guidance](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports)
recommends loopback binding and authentication on every connection for its
HTTP transport. We apply those two principles to the private SSH stream and
keep local stdio as newline-delimited JSON-RPC. The private prelude is one
`AIWORLD-PHONE-LINK/1 <token>\n` frame followed by
`AIWORLD-PHONE-LINK/1 OK\n`. EOF, a bad token or authentication timeout
closes the stream. The relay handles both SSH legs and must be trusted.

Each connection can own one native phone task. A fresh connection requires
new native task consent. Locking the phone, a disconnected stream or an
expired lease invalidates that task. Three minutes without a tool call
closes the forward. The external tool list excludes arbitrary Android shell,
runtime diagnostics and direct web links. The link starts with the system
clock and calendar. On the phone, confirm the lists in **Confirm app scope**
to open access to other installed apps; **Blocked apps** adds your own blocks
at any time, and the list may be empty. Built-in blocks, this app, home
screens and protected system surfaces remain excluded. See the
[phone guide](../../../docs/guide/en/04a-standing-grant.md).
