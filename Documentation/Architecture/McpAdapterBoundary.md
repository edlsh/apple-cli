# MCP adapter boundary

`apple-cli-mcp` exposes selected reads and local previews from `apple`.
Both stdio and Streamable HTTP use the same tool definitions. A client can
choose a tool and supply its named input fields. It cannot choose an executable,
target, subcommand, raw argument list or authorization flag. Writes and external
actions are available only through the [CLI](CliContract.md).

## Tool selection and validation

Use MCP `tools/list` for the exact input schemas. For example, sending
`{"query":"meeting","folder":"Work","limit":10}` to `apple_notes_search`
runs `apple notes search --query=meeting --folder=Work --limit=10 --json`.

The [adapter](../../Sources/AppleMCPAdapter/AppleMCPAdapter.swift) defines a
fixed CLI path and permitted fields for each tool. The same definitions drive
discovery and dispatch. Adding a CLI command does not expose it through MCP.
Before starting a subprocess, the adapter checks the tool name, rejects unknown
fields and validates required fields, types and numeric bounds. Each string
becomes one argument with a fixed option name and an attached value. Blank
strings, leading dashes and embedded NULs are rejected. The CLI still checks
target-specific rules such as date ranges, selectors and file types.

Every tool accepts an optional integer `timeoutSeconds` from 1 through 120
(default 30). Where a tool advertises `limit`, it accepts an integer from 1
through 100 (default 50). Other fields are strings.

| Target | Available MCP tools |
| --- | --- |
| Notes | `apple_notes_accounts_list`, `apple_notes_folders_list`, `apple_notes_list`, `apple_notes_search`, `apple_notes_read` |
| Calendar | `apple_calendar_calendars_list`, `apple_calendar_events_list`, `apple_calendar_events_search`, `apple_calendar_events_read`, `apple_calendar_availability_check` |
| Reminders | `apple_reminders_lists_list`, `apple_reminders_list`, `apple_reminders_search`, `apple_reminders_read`, `apple_reminders_attachments_list` |
| Contacts | `apple_contacts_search`, `apple_contacts_read` |
| Maps | `apple_maps_favorites_list`, `apple_maps_directions_preview` |
| Finder | `apple_finder_items_list`, `apple_finder_items_search`, `apple_finder_items_metadata` |
| Numbers | `apple_numbers_documents_list` |
| Pages | `apple_pages_documents_list` |
| Keynote | `apple_keynote_presentations_list` |
| FaceTime | `apple_facetime_calls_prepare` |
| Safari | `apple_safari_window_list`, `apple_safari_window_tab_list` |
| Photos | `apple_photos_libraries_list`, `apple_photos_media_items_search` |
| Print | `apple_print_printers_list`, `apple_print_jobs_list` |
| Clipboard | `apple_clipboard_types`, `apple_clipboard_read` |
| Notifications | `apple_notifications_preview` |

## Access and results

Read access can expose private data, including clipboard text and note bodies.
A read can trigger a macOS permission prompt. Connect only trusted clients.
Use client-side controls to limit which tools are available to an agent.
Keep the server and CLI together. If you set `APPLE_CLI_BIN_DIR`, use a
trusted directory containing the matching CLI. See the
[setup guide](../Reference/AppleCLIUserGuide.md#mcp-setup).

The adapter awaits the CLI subprocess asynchronously. Cancellation propagates
to process cleanup while independent requests can continue. A forced stop,
including a timeout, can leave a temporary Photos or Safari snapshot on disk.
Results include
`target`, `exitCode`, `ok`, `stdout` and `stderr`. The CLI JSON envelope is in
`stdout`. The adapter does not copy the request arguments into the response.
CLI output may itself contain inputs, for example the body of a notification
preview. Unexpected adapter errors use a fixed message. Typed CLI errors retain
their codes and recovery details.

## Transport

`AppleMCPServerFactory` registers the Swift SDK's `ListTools` and `CallTool`
handlers. The [Computer MCP Swift SDK](https://github.com/computer-mcp/swift-sdk/blob/0.13.2-computer-mcp.1/FORK.md)
owns JSON-RPC, protocol types, sessions, stdio and Streamable HTTP. Hummingbird
hosts the HTTP endpoint. Stdio is the default. `apple-cli-mcp serve http`
binds to loopback by default. Non-loopback serving requires explicit opt-in
and authentication. Session limits include pending initializations and release
capacity on failure or close.

The SDK preserves signed 64-bit integers exactly. Out-of-range integers fail
params decoding with JSON-RPC error `-32602` and the request's ID before the
adapter runs. Invalid JSON receives `-32700` with a null ID. Invalid requests
receive `-32600` with a readable ID or null. Notifications receive no response.
HTTP batches are rejected with `-32600` and a null ID.

## Verification

The in-memory SDK tests check schemas, fixed argument construction, rejected
requests and error privacy. Executable tests run the local notification preview
through both transports without sending a notification.

## Related decisions

- [Repository identity](RepositoryIdentity.md)
- [MCP as an adapter](../Decisions/0003-McpIsAdapterNotCore.md)
- [Direct official package mechanics](../Decisions/0008-DirectOfficialPackageMechanics.md)
- [Streamable HTTP with Hummingbird](../Decisions/0009-McpStreamableHttpUsesHummingbird.md)
