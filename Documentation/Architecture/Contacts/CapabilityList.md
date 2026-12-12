# Contacts Capability List

## Source Authority

Contacts capabilities are accepted from Contacts.framework and the target-local
CLI contract.

## Supported Capabilities

| Capability | CLI surface | Implementation mechanism | Gate / verifier / gap |
| --- | --- | --- | --- |
| Contact reads | `search`, `read`, `duplicates` | Contacts.framework | Read-only or bounded private data reads. |
| Group reads | `groups list`, `groups members` | Contacts.framework | Read-only. |
| Import/export | `export`, `import` | Contacts.framework vCard APIs | Both require `--allow-write`. Export also requires `--allow-artifact-action`. Import checks an explicit limit and duplicate policy. |
| Contact mutation | `create`, `update`, `delete`, `delete-matching` | Contacts.framework | Use `--dry-run` to preview and `--allow-write` to execute. Query-based deletion also requires `--allow-destructive-selection`. |
| Group membership | `groups add-member`, `groups remove-member` | Contacts.framework | Use `--dry-run` to preview and `--allow-write` to execute. |

## Rejected / Gated

- Automatic merge/update-on-import without explicit duplicate policy.
- Broad bulk profile rewrites outside accepted selectors.
