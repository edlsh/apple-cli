# Repository Identity

## Scope / Purpose

`apple-cli` is a macOS SwiftPM package that provides a scriptable,
target-first command line suite for local Apple app, Apple domain, and accepted
system domain data and workflows.

This source-only fork lives at [edlsh/apple-cli](https://github.com/edlsh/apple-cli).
Its upstream is [computer-mcp/apple-cli](https://github.com/computer-mcp/apple-cli).

The canonical executable product is `apple`. Its command contract is:

```text
apple <target> <resource?> <action> [options]
```

The optional `apple-cli-mcp` adapter exposes individual read-only tools for a
subset of commands. Only the CLI can authorize a write, using `--allow-write`
on that invocation in addition to any target-specific flags.

The `apple` executable embeds the application identity
`io.github.edlsh.apple-cli`. Notifications uses that identity for its per-app
native authorization and request namespace.

## Target Catalog

The accepted target catalog is:

- `notes`
- `calendar`
- `reminders`
- `contacts`
- `maps`
- `finder`
- `numbers`
- `pages`
- `keynote`
- `facetime`
- `safari`
- `photos`
- `print`
- `clipboard`
- `notifications`

Each target owns its local command surface, backend boundary, diagnostics,
permission handling, identity rules, and mutation or external-action safety
policy.

## Current Structure

The package exposes two executable products:

- `apple`
- `apple-cli-mcp`

`AppleCLI` is the single command entry point and root command composer. Each
`<Target>CLI` module uses `swift-argument-parser` directly for its typed
target/resource/action grammar and owns target-local implementation. `Utility`
owns repository contract mechanics such as JSON envelopes, exit codes,
diagnostics, `DryRun` preview mechanics, small shared option groups, and shared
bounded subprocess execution. Synchronous CLI callers use native `Process`
execution with independent pipe drainage; asynchronous adapter callers await
the official `swift-subprocess` API with cancellation and deadline handling.
`CLIOptions` remains only as a compatibility execution context for target-local
backend dispatch; it is not the production parser or command grammar.

Official Swift packages are direct dependencies at their ownership boundary,
not hidden behind local SDK-shaped facades. `ArgumentParser` is used directly by
target command types. The MCP Swift SDK is used directly by the MCP
server/adapter layer.

Implemented target capabilities:

- `notes`: Notes.app accounts/folders/smart folder metadata/tags/attachment
  metadata/add/remove/export/link metadata/web URL add/update/remove/app URL
  add/update/remove/file URL add/update/remove/note link add/update/remove/paragraph note-link add/remove/body structure/note
  state/list/search/read plus safety-gated create/import markdown/update/append/delete/tag
  membership.
- `calendar`: EventKit source/account and calendar reads, calendar lifecycle,
  event read/search/occurrences/availability/statistics plus iCalendar export
  and event create/update/delete with
  attendee metadata, relative/absolute alarms, and recurrence rules.
- `reminders`: ReminderKit read/search, reminder/list lifecycle mutations,
  visible URL/link cards, file/image attachments, tags, sections, subtasks,
  urgent reminder state, shared assignment, standard/shopping list type, list
  pinning, list sorting style, list order, list groups, custom Smart List
  create/update/delete/convert, and read-only SQLite enrichment/doctor paths.
- `contacts`: Contacts.framework search/read/duplicate/group-list/member-read,
  vCard export/import, contact create/update/delete, explicit-ID bulk delete,
  query-bound delete, and group membership mutation paths.
- `maps`: native MapKit address/POI search and place detail, driving/walking/cycling
  routes, transit-capable ETA, MapsSync saved favorite reads, collection lifecycle
  and existing member links, directions link previews
  and safety-gated Maps open.
- `finder`: path-validated item list/search/metadata plus safety-gated
  open/reveal/tag/move/trash/delete/write-text/overwrite-text. Delete and
  overwrite-text are limited to one regular file; write-text is create-only.
- `numbers`: path-bounded document metadata, sheets list, tables read,
  safety-gated table CSV/TSV export, single-cell table text write,
  document open, and QuickLook PDF/thumbnail/package export.
- `pages`: path-bounded document metadata, safety-gated document open, and
  QuickLook PDF/thumbnail/package export.
- `keynote`: path-bounded file/package metadata, native slide reads and PDF
  export, explicit cached preview list/export, presentation open and package copy.
- `facetime`: Contacts-backed contact resolve, call prepare, and
  safety-gated call start.
- `safari`: Safari.app windows/tabs/page reads, profile, snapshot window, and
  Tab Group read-only snapshot reads including snapshot window mappings, state-action tab
  select/open/navigate and web search, safety-gated tab close and Reading
  List add, strong-gated JavaScript/email/bookmarks/extensions/privacy-report
  SDEF actions, and proof-failed hidden/private entries.
- `photos`: Photos library discovery, read-only SQLite snapshot media
  list/search/read/query, target-local SDEF album/folder/media item actions,
  selection, import/export with edited-render and Live Photo movie export,
  derivative preview fallback, and JPEG conversion, export reports,
  sidecar/EXIF planning, slideshow/spotlight, and strong-gated Swift eval hooks
  and post-commands.
- `print`: CUPS-backed printer/job inspection plus safety-gated
  submit/cancel.
- `clipboard`: NSPasteboard type/read/write/clear with DryRun preview for
  mutation.
- `notifications`: local notification preview, settings, explicit authorization,
  callback-confirmed submission and scoped pending/delivered management for this
  tool, with DryRun previews for authorization, send and exact-ID removal.

## Constraints

- The repo is a Swift package, not an app bundle.
- CLI behavior is the canonical integration contract.
- MCP is an adapter surface. External agents use the CLI contract directly.
- Broad computer control, generic AppleScript/JXA execution, OSA tool
  discovery, Accessibility/UI automation, shell execution, scheduler behavior,
  remote Mac control, screen/OCR automation, Automator workflow generation, and
  arbitrary app control are outside the accepted target catalog.
- The canonical architecture does not require a macOS host app product.

Explicit non-goals:

- MCP-first architecture.
- Whole-macOS automation.
- A unified `AppleBridgeCore`.
- A generic AppleScript or JXA executor.
- A Notes-only RAG product.
- A macOS host app as the core product.
- Legacy `apple-*` executable aliases.

## Key Principles

- Keep capability ownership target-local even though execution enters through
  the single `apple` product.
- Prefer native macOS frameworks where they provide the required behavior.
- Make permission and safety failures explicit.
- Use shared modules only for mechanical CLI concerns.
- Keep Apple app/domain/system business logic out of utility mechanics.

## Cross-cutting Concerns

- Local Apple app data can be sensitive.
- Some capabilities need TCC permissions.
- Mutating operations need explicit target-local safety policies before
  execution.
- JSON envelopes, exit codes, diagnostics, identity, doctor, DryRun behavior
  where applicable, and risk-flag behavior must remain stable for scripts and
  adapters.

## Risks / Known Gaps

- Deep iWork content extraction, app-native export beyond implemented package
  copy-out/QuickLook-backed paths, and broader writes need target-local
  validation before support.
- Finder broad overwrite, directory delete, recursive delete, and bulk content
  mutations are rejected.

## Related Decisions

- [0001: No AppleBridgeCore](../Decisions/0001-NoAppleBridgeCore.md)
- [0002: CLI Contract Is Canonical](../Decisions/0002-CliContractIsCanonical.md)
- [0003: MCP Is Adapter, Not Core](../Decisions/0003-McpIsAdapterNotCore.md)
- [0008: Direct Official Package Mechanics](../Decisions/0008-DirectOfficialPackageMechanics.md)
- [0015: DryRun And Risk Flag Safety Model](../Decisions/0015-DryRunAndRiskFlagSafetyModel.md)
- [0007: Unified Apple Command Tree and Official Swift Mechanics](../Decisions/0007-UnifiedAppleCommandTreeAndOfficialSwiftMechanics.md)
- [0013: Options Safety Naming And Risk Flags](../Decisions/0013-OptionsSafetyNamingAndRiskFlags.md)
