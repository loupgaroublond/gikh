+++
id = "0240"
title = "The acceptance collector and WR.6 accept an app whose product name is not the directory's name"
status = "done"
waypoint = "W12"
kind = "bug"
priority = 2
owner = ""
depends_on = []
created = 2026-12-16T22:40:00Z
updated = 2026-12-16T22:40:00Z
evidence = ["evidence/WR/0240-report.md", "evidence/WR/0240-review.md", "evidence/WR/acceptance/rebuild.tsv"]
closed_reason = ""
+++

`scripts/release/collect-acceptance.sh` (line 242) accepts the rebuilt product of a GUI program
only as `<program>.app` with an executable `<program>`, and `scripts/release/checks/WR.6.sh`
wants `app:<program>.app`. The acceptance spec asks only that each GUI program produce a `.app`.
In the run of 2026-12-16 the session set `PRODUCT_NAME: גיך־קוקער` for the viewer; the clean
rebuild succeeded (`** BUILD SUCCEEDED **`, 12 plugin outputs) and the row says `no-product`,
so WR.6 fails with two problems, both this one (D-0192).

Fix (a reviewed lock change, both files): the collector takes the one `.app` in the products
directory that holds an executable under `Contents/MacOS/`, whatever its name; WR.6 accepts
`app:<any>.app` and compares it with the session's own `products.tsv`. Then WR.6 turns green
only with a new collection, which needs the run's Homebrew install: collect and check BEFORE
`--cleanup`.

2026-12-16: done (D-0193, D-0194). The second acceptance run, collected by the changed collector, passes WR.6 with four Yiddish product names.
