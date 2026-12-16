# Fixtures of task 0183 (D-0139: the English-labelled twin of an extension initializer)

- `meaning/<case>/english/`: small runnable programs; an own initializer prints (`own`, `box`, …).
  `meaning/<case>/gikh/` is `gikh to-yiddish english -o <out>` (run in the case directory) of them, regenerated at the tree of the activation commit, unedited. Against the `c5959250` output only spellings changed (spelling pass D-0153: ligatures and YIVO pointing).
  The cases are probes of `evidence/W08/0183-twin-report.md` §3 (and of the five earlier reports it names):

  | case | probe | suite |
  |---|---|---|
  | `library-two-labels` | n3 | T0183_3_Meaning (control) |
  | `self-init`, `parenthesised`, `metatype-value`, `protocol-witness`, `defaulted-specific` | q01, q03, q10, q11, q07 | T0183_3_Meaning |
  | `own-defaulted-label`, `model-container` | x20, x17 | T0183_3_Meaning |
  | `alias-same-file`, `alias-three-files`, `alias-nested-other-file` | a1, a2, s3 | T0183_3_Meaning |
  | `protocol-extension`, `protocol-extension-three-files` | pe2, pe4 | T0183_3_Meaning |
  | `review29-h02-…`, `-h03-…`, `-h04-…`, `-h05-…`, `-h07-…`, `-h10-…`, `-h11-…` | h02, h03, h04, h05, h07, h10, h11 | T0183_3_Meaning |
  | `own-type-body-implicit`, `own-type-extension-every-form`, `own-type-body-beside-extension` | q04, x07, x19 | T0183_3_MeaningOwnTypes |
  | `failable-throwing-async`, `parameters`, `attributes-isolation`, `model-class`, `two-extensions-two-files` | x11, x14, x15, x12, x13 | T0183_3_MeaningOwnTypes |
  | `loud-own-variadic`, `loud-not-applicable` | x04, x05 | T0183_3_MeaningOwnTypes (a compile error is the right outcome) |
  | `limit-h01-…`, `limit-x16-…`, `limit-x18-…`, `limit-x21-…` | h01, x16, x18, x21 | T0183_4_Limits (Mode C prints something else: the documented limit) |
  | `limit-m5-two-modules` (`english/Lib`, `english/App`, `gikh/Lib`, `gikh/App`) | m5 | T0183_4_Limits |

- `held/`: the suites, to be activated by copying to `Tests/GikhCoreTests/` without `.txt`. They use only
  declarations that exist at `c5959250` (no skeleton is needed) and the helpers of the locked suites
  (`T0104`, `T0140_VariadicInitializer`, `T0163`, `W03`, `W08R`, `plainEntry`, `expectScalars`, `fp`).

The unit suites (T0183_1, T0183_2) use the fixture manifest and lexicon of `Tests/Fixtures/T0140`, whose words
are placeholders, and add the placeholder keywords `אריינארויס` (inout), `עפנטלעך` (public) and `ווידערווארפט`
(rethrows). The programs under `meaning/` were written by `gikh to-yiddish` with the lexicon of `c5959250`.
