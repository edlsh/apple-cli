# Pages User Guide

Use `apple pages --help` and subcommand help as the first reference.

Common reads:

```bash
apple pages documents list --path . --json
apple pages documents read --path Draft.pages --json
```

Use `--dry-run` to preview. Opening and exporting both require `--allow-write`.
Opening also requires `--allow-external-dispatch`, and exporting requires
`--allow-artifact-action`.

```bash
apple pages documents export --path Draft.pages --to Draft.pdf --format pdf --dry-run --json
```

The detailed capability boundary lives in
`../../Architecture/Pages/CapabilityList.md`.
