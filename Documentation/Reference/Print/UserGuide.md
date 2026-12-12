# Print User Guide

Use `apple print --help` and subcommand help as the first reference.

Common reads:

```bash
apple print printers list --json
apple print jobs list --json
```

Use `--dry-run` to preview a print request. Submitting or canceling a job
requires both `--allow-write` and `--allow-external-dispatch`.

```bash
apple print jobs submit --printer PRINTER_ID --file document.pdf --dry-run --json
```

The detailed capability boundary lives in
`../../Architecture/Print/CapabilityList.md`.
