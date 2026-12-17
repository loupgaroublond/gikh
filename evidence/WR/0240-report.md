# Task 0240: the acceptance collector and WR.6 accept a product whose name is not the program's

Proposed lock change: `evidence/WR/0240-proposed-lock-change/product-name.patch` (`git apply` from the root; touches `scripts/release/acceptance.sh`, `checks/WR.6.sh`, `collect-acceptance.sh`). Nothing under `scripts/` is committed; the orchestrator applies it after review.

## The patch, line by line

**collect-acceptance.sh**
- Header comment: collect and run WR.6 before `--cleanup` (WR.6 reads the live Homebrew install).
- New function `gui_product DIR` (defined before the rebuild loop): for each `DIR/*.app` that is a directory and holds at least one executable regular file directly in `Contents/MacOS` (`find -maxdepth 1 -type f -perm -u+x`), count it and remember its name; succeed and print the name only if exactly one counted. Zero or several: fails.
- The GUI branch of the product test becomes `app="$(gui_product "$D")"` and the row says `app:$app`. If it fails the row says `no-product`, as before. This runs only after `** BUILD SUCCEEDED **`, as before. The cli branch is untouched.

**checks/WR.6.sh**
- `built`: program to product path from the collected `products.tsv` (rows of 4 columns).
- The `want` variable is gone. cli: product must be `executable:cli` (as before). GUI: product must start with `app:`, end with `.app`, and have a non-empty name; and must equal `app:` plus the basename of the program's `products.tsv` product, so the rebuild is tied to what the session built. A program with no row in `products.tsv` fails that equality. The `result == succeeded`, plugin-output, sha256 and all later checks are unchanged.

**acceptance.sh**: the header comment and the usage text print that `--cleanup` comes only after WR.6.

## Proof (scratch only; patch applied in the working copy, `scripts` restored before commit)

(a) The collector's rebuild step on the collected sources (`xcodegen generate`, `xcodebuild build`, derived-data path in scratch, `gui_product` extracted from the patched collector; whole collector not run). Package URL `file://~/gikh-acceptance-20261216-212338/release/gikh.git` expanded as the collector does.

| program | result | product | seconds | plugin outputs |
|---|---|---|---|---|
| viewer | succeeded | app:גיך־קוקער.app | 61 | 12 |
| charts | succeeded | app:charts.app | 47 | 11 |

(b) Patched `WR.6.sh` run unchanged with `GIKH_ROOT` pointing at a scratch root holding a copy of `evidence/WR/acceptance/`; the viewer row set to `succeeded app:גיך־קוקער.app`.

| case | exit | message |
|---|---|---|
| corrected row | 0 | passes |
| `products.tsv` names another product (`other.app`) | 1 | product is app:גיך־קוקער.app, not the session's own product other.app |
| `no-product` (result and product `-`) | 1 | clean rebuild did not succeed; product is -, not app:<name>.app |
| `app:.app` | 1 | product is app:.app, not app:<name>.app |
| result `failed` | 1 | clean rebuild did not succeed (failed) |

Not proved: the collector's end-to-end path (privacy scan, replacing the evidence directory), and the "several apps" and "app without executable" cases of `gui_product`, which were not exercised.

## Next acceptance run

```
cd ~/Documents/Projects/gikh                      # after applying and locking the patch
git apply evidence/WR/0240-proposed-lock-change/product-name.patch   # then the lock-change process
scripts/release/acceptance.sh                      # prints <run-dir>; do not wait inside it
# wait until <run-dir>/work/STATUS exists (first line DONE or BLOCKED), or the pane shows [claude exited]
scripts/release/collect-acceptance.sh <run-dir>
scripts/release/check.sh WR.6
scripts/release/collect-acceptance.sh <run-dir> --cleanup     # only after WR.6
```
