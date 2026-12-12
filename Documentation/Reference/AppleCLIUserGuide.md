# Apple CLI User Guide

## Scope

The CLI defaults to read-only access. A mutation or external action requires
`--allow-write` on that invocation and any risk flags required by the command.
The [MCP server](#mcp-setup) exposes a smaller set of read-only tools.

The project is licensed under the [Apache License 2.0](../../LICENSE).

Build both executables from this fork with the same Xcode toolchain. See the
[Release Guide](ReleaseGuide.md) for SDK and runtime requirements.

```bash
scripts/bootstrap
xcrun swift build -c release --force-resolved-versions
.build/release/apple --help
.build/release/apple reminders --help
.build/release/apple reminders complete --help
```

Examples below use `apple` and `apple-cli-mcp` as shorthand for the binaries in
`.build/release/`. Use those paths directly to avoid running a different build
on your PATH.

## Output

Use `--json` for scripts, agents, and adapters:

```bash
apple notes search --query Plan --json
```

Successful JSON returns `ok: true`; failures return `ok: false` with a stable
`error.code`. Treat `--json` only as an output mode. It never authorizes a
write or external action. macOS may ask for permission to read protected data.

Use `--pretty` only for human inspection when `--json` is active.

## Discovery

Start with `apple --help` to see accepted targets. Then inspect target help:

```bash
apple notes --help
apple reminders --help
apple photos --help
```

The accepted targets are:

```text
notes calendar reminders contacts maps finder numbers pages
keynote facetime safari photos print clipboard notifications
```

Use [Capability List](../Architecture/CapabilityList.md) for the target-level
accepted capability index.

## MCP Setup

Configure a local client with the absolute path to `.build/release/apple-cli-mcp`
as its command and `stdio` as its argument. Stdio is the default transport.

```bash
.build/release/apple-cli-mcp stdio
```

Keep both executables together. The adapter resolves symlinks to find the
sibling `apple` executable. If you override `APPLE_CLI_BIN_DIR`, point it at
the directory containing a trusted CLI built from this same checkout.

Use MCP `tools/list` to discover the available names and input schemas.
For example, call `apple_notes_list` with `{"limit":5}`. Each tool runs a
fixed read operation. Clients cannot supply arbitrary CLI arguments, approve
writes, or execute mutations. The CLI JSON envelope is in the tool result's
`stdout`. See the [MCP adapter boundary](../Architecture/McpAdapterBoundary.md)
for the supported operations.

Read access can expose private data to the connected client. Use only trusted
clients and grant the minimum macOS permissions needed.

The adapter uses the [Computer MCP Swift SDK `0.13.2-computer-mcp.1`](https://github.com/computer-mcp/swift-sdk/blob/0.13.2-computer-mcp.1/FORK.md).
MCP request integers must fit the signed 64-bit range, including values in
`_meta`. An integer outside `-9223372036854775808` through
`9223372036854775807` is rejected with JSON-RPC invalid params `-32602` and the
request's own id before the adapter runs. In-range integers retain their exact
values and follow the tool's numeric bounds, such as `timeoutSeconds` from 1
through 120.

The SDK recovers the request envelope independently of params decoding.
Invalid JSON receives `-32700` with a null id; other undecodable params receive
`-32602` with the request's id. An invalid request object receives `-32600`
with its readable id, or a null id. Notifications receive no reply, and an
undecodable response is never routed as a request.

### Streamable HTTP

HTTP decode errors return on the carrying POST or request stream, preserving
numeric and string id types for response routing. HTTP batches are rejected
with `-32600` and a null id. An `initialize` with undecodable params creates no
session.

Start the HTTP transport on loopback:

```bash
apple-cli-mcp serve http --host 127.0.0.1 --port 8765 --path /mcp
```

Connect a compatible client to `http://127.0.0.1:8765/mcp`. For access from
another machine, an SSH tunnel can reach the loopback server:

```bash
ssh -L 8765:127.0.0.1:8765 user@mac-host
```

Binding a non-loopback address requires explicit opt-in and a bearer token:

```bash
export APPLE_CLI_MCP_TOKEN="replace-with-a-secret"
apple-cli-mcp serve http \
  --host 0.0.0.0 \
  --port 8765 \
  --path /mcp \
  --allow-non-loopback \
  --token-env APPLE_CLI_MCP_TOKEN
```

Configure the client to send the matching bearer token. TLS and OAuth belong
in a reverse proxy or deployment layer. Both transports expose the same read-only
tools and use the host's macOS permissions.

## Diagnostics

Use `doctor` for setup, dependency, permission, implementation mechanism, and
readiness diagnostics:

```bash
apple notes doctor --json
apple reminders doctor --json
```

`doctor` may return remediation hints, but it is not the workflow guide. Use
command help, this guide, target user guides, and target developer guides for
operation order.

## Safe Reads First

Prefer read, search, list, preview, or report commands before mutations unless
the user explicitly asks for a write or external action.

Examples:

```bash
apple notes search --query Plan --json
apple calendar events list --from 2026-01-01 --to 2026-01-02 --json
apple reminders lists list --json
apple contacts duplicates --field email --json
apple safari pages read --window-index 1 --tab-index 1 --include text --max-bytes 20000 --json
apple photos media-items search --keyword travel --limit 20 --json
apple finder items metadata --path Package.swift --json
```

## DryRun And Risk Flags

Where supported, `--dry-run` resolves and validates the requested change
without applying it. Check `requirements.allowFlags` in the preview and the
command help before executing. Some commands, such as Photos database
inspection, require a specific flag even to generate the preview.

```bash
apple reminders complete --id REMINDER_ID --dry-run --json
```

After confirming the intended change and the selected ID, replace `--dry-run`
with `--allow-write` to execute it.

```bash
apple reminders complete --id REMINDER_ID --allow-write --json
```

Some commands require additional flags for destructive selection, external
dispatch, artifact writes, or persistent state. For example, exporting a
reminder attachment requires both write authorization and approval to create
a file. See [Reminders attachments](Reminders/UserGuide.md#tags-sections-subtasks-attachments-and-assignments).

```bash
apple reminders attachments export --id REMINDER_ID --attachment ATTACHMENT_ID \
  --output ./sample.txt --allow-write --allow-artifact-action --json
```

Authorization applies only to that command. A preview, an environment variable,
or a command-specific risk flag alone cannot authorize a write. Agents must
obtain the user's approval for the exact action before adding these flags.

When the CLI returns `unsafe_mutation_refused`, do not bypass it with a direct
mechanism, AppleScript, database write, shell command, or framework call.

## Permission Recovery

If a command fails with `permission_denied`, stop and run the target's
diagnostic command:

```bash
apple <target> doctor --json
```

After the user grants a permission in System Settings or an app prompt, rerun
`doctor --json`, then rerun the original read or preview command.

## Sensitive Output

Note bodies, contact records, Safari page text/source, clipboard
content, local file paths, and Photos metadata can be sensitive. Prefer
metadata, bounded previews, and explicit user intent. Do not echo full
sensitive content unless the user asks for it and the command surface
explicitly returns it.

## Target Guides

Detailed target usage belongs under `Documentation/Reference/<Target>/`:

- [Notes](Notes/UserGuide.md)
- [Calendar](Calendar/UserGuide.md)
- [Reminders](Reminders/UserGuide.md)
- [Contacts](Contacts/UserGuide.md)
- [Maps](Maps/UserGuide.md)
- [Finder](Finder/UserGuide.md)
- [Numbers](Numbers/UserGuide.md)
- [Pages](Pages/UserGuide.md)
- [Keynote](Keynote/UserGuide.md)
- [FaceTime](FaceTime/UserGuide.md)
- [Safari](Safari/UserGuide.md)
- [Photos](Photos/UserGuide.md)
- [Print](Print/UserGuide.md)
- [Clipboard](Clipboard/UserGuide.md)
- [Notifications](Notifications/UserGuide.md)
