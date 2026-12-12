# Photos User Guide

Use `apple photos --help` and subcommand help as the first reference.

Common reads:

```bash
apple photos libraries list --json
apple photos media-items search --keyword travel --limit 20 --json
apple photos albums list --json
apple photos folders list --json
```

`apple photos media-items dump` writes CSV with the same field names as the JSON
dump records, such as `originalFilename`, `isMissing` and `pathEdited`. Columns
are alphabetical and remain present when no items match. Optional absent values
are empty; string lists use comma-separated values within a quoted CSV cell.
Use `--json` for typed values and arrays.

Use `--dry-run` to preview supported operations. Imports, exports, metadata
writes, and external actions such as running a hook require `--allow-write`
and the command-specific risk flags. The CLI also requires both approvals
for raw SQL, database grep, debug dumps and orphan diagnostics. MCP exposes
only library listing and keyword searches.

Photos uses local database snapshots. On normal completion or an error, the
CLI closes the copy and removes its temporary directory. Force-quitting the
process can leave a copy behind.

```bash
apple photos exports export --library "$HOME/Pictures/Photos Library.photoslibrary" --destination ./export --dry-run --json
```

For authorized export cleanup, `.apple-cli-photos-keep` in the export
destination supplies additional keep patterns, one per line. Empty lines and
lines beginning with `#` are ignored. Cleanup protects this file and retained
matches together with current exports, reports and state.

The detailed capability boundary lives in
`../../Architecture/Photos/CapabilityList.md`.
