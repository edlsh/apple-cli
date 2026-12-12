# FaceTime User Guide

Use `apple facetime --help` and subcommand help as the first reference.

Common reads and previews:

```bash
apple facetime contacts resolve --query Ada --json
apple facetime calls prepare --handle +15555550100 --json
```

Preview a call with `--dry-run`. Starting it requires `--allow-write` and
`--allow-external-dispatch`.

```bash
apple facetime calls start --handle +15555550100 --dry-run --json
```

The detailed capability boundary lives in
`../../Architecture/FaceTime/CapabilityList.md`.
