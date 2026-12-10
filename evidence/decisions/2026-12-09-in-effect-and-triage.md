# DECISIONS.md: what is in effect, and what waits for the user

Edited file: `.worktrees/dec-comb/DECISIONS.md` (not committed).
143 entries: 104 `yes`, 30 `partly`, 9 `no`. Self-check at the end.

## 1. Superseded

`no` (the whole decision text is struck):

| Entry | What | By |
|---|---|---|
| D-0013 | Two agents share the main checkout on disjoint paths | D-0024 |
| D-0014 | The provisional decision ("met as written", mechanism open) | D-0020 item 1, D-0022 |
| D-0066 | Generated file named after its path | D-0067 |
| D-0094 | About two lanes | D-0110 (then D-0121, D-0128, D-0134) |
| D-0121 | Up to four lanes until 16:20Z | D-0128, D-0134 |
| D-0126 | Own initializer gets the English labels | D-0131, D-0133, finally D-0139 |
| D-0128 | Three lanes; the announced amendment of D-0126 | D-0134; D-0131 then D-0139 |
| D-0133 | B→C refuses the declaration | D-0139 |
| D-0137 | Refusal through a protocol extension | D-0139 |

`partly`, with text struck:

| Entry | What | By |
|---|---|---|
| D-0001 | The orchestrator's git worktree (the branch stands) | D-0007; subagent worktrees are jj workspaces, D-0024 (named in the line, not struck) |
| D-0002 | Checks as shell functions in one file per waypoint | D-0011 item 1 |
| D-0010 | Point 7 "directories named Fixtures"; point 8 count file and "at least"; point 9 `*.ids` | D-0011 items 6, 5, 4 |
| D-0017 | Item 7 "a maqaf marks a case hump only" (report choice 7) | D-0144 item 2 |
| D-0017 | Item 6, final forms mechanical (report choice 13): amended, not struck | D-0144 item 1 |
| D-0021 | Item 5 "114" | D-0029 |
| D-0021 | Item 10, literal `/(` needs an escape (report choice 7) | D-0144 item 6 |
| D-0021 | Report choice 12, shared keyword word only reported (not in DECISIONS.md) | D-0144 item 8 |
| D-0021 | Item 5, compound keywords only built from words: amended, not struck | D-0144 item 3 |
| D-0025 | Item 8, `nonsending` loses its keyword flag | D-0029 |
| D-0033 | Item 4 "plus the umbrella ביבליאָטעק" (report choice 30) | D-0143 |
| D-0033 | Item 4, import added to every Mode C file (report choice 9) | D-0044 item 5 |
| D-0033 | Report choice 28, Swift 6 mode; choice 7, `Self.` receiver (not in DECISIONS.md) | D-0061 item 1; D-0058 |
| D-0044 | Item 6, built-in fallback table computed from the manifest | D-0056 item 12 |
| D-0057 | Item 1, every wrapper disfavored | D-0061 item 2 |
| D-0059 | Item 2 (expected files gain the attribute); item 3's new step | D-0062 items 2, 3 |
| D-0061 | Item 1 "(mode 5 for every framework today except ObjectiveC)" | D-0062 item 4 |
| D-0061 | Item 2: amended, not struck | D-0084 item 5; D-0074 item 4 |
| D-0064 | Item 4, `lexicon --add` note and refusal | D-0077 |
| D-0065 | "Error or warning is decided with the tests… until then nothing changes" | D-0084 |
| D-0071 | Item 6, override left Yiddish for the compiler | D-0082 item 1 (D-0085) |
| D-0071 | Item 1, when the library is "found": amended, not struck | D-0080 item 4, D-0088 item 5 |
| D-0077 | Item 1 last sentence (wrong guard named); item 4 "after … 0116" | D-0083 item 5; D-0083 item 4, D-0086 |
| D-0081 | Item 5 (withdrawn, struck); items 2, 6 (made exact, widened; not struck) | D-0083 items 1, 3, 2 |
| D-0091 | Item 1 "at most 4 heavy builds at once" | D-0094, D-0110, D-0134 |
| D-0096 | Choice 2, `to-hybrid` never runs the prepass | D-0116 (D-0117) |
| D-0107 | Choice 6, how own static members are matched | D-0109 |
| D-0131 | Points 2, 3; "and the own-initializer rule" in point 1 (rule B's call forms stay) | D-0139 |

`partly`, attribute line only (amended or narrowed; no sentence is wholly void):

| Entry | What | By |
|---|---|---|
| D-0003 | Rules 3 to 5 "since `main`" | D-0010 item 3 (pinned commit) |
| D-0035 | Item 6, C→B also restores `#` + word keywords | D-0043 item 1 |
| D-0041 | Report choice 11, `/(` in string text rewritten `\u{2F}(` | D-0144 item 6 |
| D-0060 | 84 symbols are 22 | D-0061 item 2, D-0065, D-0084 item 3 |
| D-0068 | Item 7 narrowed | D-0072 item 2 |
| D-0069 | Item 4, `Foundation.CGPoint y` is not a member use | D-0072 item 4 |
| D-0072 | Item 1 narrowed to base names, made exact | D-0077 item 2, D-0083 item 3 |
| D-0078 | Item 1 corrected | D-0080 items 1, 3 |
| D-0083 | Item 4, when the W08 goldens are locked | D-0086 |
| D-0084 | Item 5 applied more narrowly | D-0106 choice 2 |

## 2. Settled by the user's rulings

- D-0007, workspaces left "tbd": D-0024.
- D-0013, shared checkout: replaced by D-0024.
- D-0014 and D-0020 item 1, the module-name question: D-0022.
- D-0079 "mechanism not settled" is not a user ruling: settled by the agent in D-0089 (I5 still open).
- D-0017 gap "library name spelled two ways" (A3): D-0143.
- D-0017 item 6 and gap "words ending in פּ" (A4, A5): D-0144 item 1; A4 is the orchestrator's conclusion from D-0142, "settled unless the user objects".
- D-0017 report choice 6 and D-0020 item 3 (task 0031), יסוד for `foundation` (A7): D-0144 item 4.
- D-0017 item 7, one English word with a maqaf (A6): reversed by D-0144 item 2.
- D-0021 item 7 and D-0026 item 1, invisible characters in names (A8): D-0144 item 5.
- D-0021 item 10 second half, literal `/(` (B2): reversed by D-0144 item 6.
- D-0021 report choice 19, `_`, `#file`, attributes are not keywords (B3): D-0144 item 7.
- D-0021 item 5, compound keywords (B4): D-0144 item 3.
- D-0021 report choice 12, sharing a keyword's word (B5): reversed by D-0144 item 8.
- D-0021 item 6, suggested words in the keyword table (B6): default stands, but as the orchestrator's conclusion in D-0144, not a ruling.
- D-0030, tentative answers B7 to B12: D-0144 item 9.
- D-0031, the SwiftPM warning (B13): D-0144 item 9.
- Spelling defaults since W02 (A1, A2): D-0141, D-0142. No DECISIONS.md entry stated them (see Doubts).

## 3. Needs the user's response

- D-0021 item 10 (first half) and D-0025 item 7. **B1**: regex literals only in the extended form, or flip their slashes too. Task 0042 waits.
- D-0141. No ID: apply the six canonical respellings, or the user edits `lexicon/canonical.yaml`. Task 0186 waits; only the user changes canonical.
- D-0142, D-0143, D-0144 item 6. No ID: may `gikh-design_5.md` be edited to match the rulings.
- D-0143. No ID: one link product named `bibliotek`, or each app names its modules. Task 0188 waits.
- D-0144 item 5 (and D-0035 item 4). **E1**: `gikh fmt` deletes an invisible character in a name, or refuses the file.
- D-0144 item 10. **C1**: which keyword "heter" meant; the pick for `default` and `init` (task 0190).
- D-0095 mentions **I6** (a screenshot with folder names in pushed history; only the user can order a rewrite).
- **I8** (may the originals' evidence go public; 10 W09 checks wait) has no entry in DECISIONS.md.

## 4. If the user has time (a default is in use, nothing waits)

- D-0045, D-0049, D-0051 items 1 to 5, D-0053. **E8**: a keyword typed without its points.
- D-0138, D-0139. **I11**: how sound the own-initializer corner must be.
- D-0057, D-0060, D-0061, D-0065. **H7**: `String` titles with no Yiddish call; underscored attributes.
- D-0041 item 7, D-0073 Q30. **G1, I2**: Yiddish `.gikh` file names.
- D-0041, D-0070 item 5. **G2 to G6**: senses, `#if DEBUG` and platform names, visible text.
- D-0120. **I9**: the generated anchor file. D-0125 item 4. **I10**: `wrappedValue` stays English.
- D-0033, D-0044. **D1 to D12**. D-0035. **E2 to E7**. D-0040, D-0064. **F1 to F5** (F4 was answered by an agent, D-0044 item 3).
- D-0073. **I1, I3**. D-0089. **I5**: time runs right to left in charts. D-0095, D-0099. **I7**: the file-panel test.
- D-0011, D-0012, D-0028 residual risks. **C2**.
- No question ID, marked "tentative" or "for the user": D-0026 items 2 to 4; D-0038 item 10; D-0039 item 2; D-0047; D-0052 items 1 and 6; D-0054; D-0055 (derived `Package.resolved`); D-0056 items 12 and 15; D-0058; D-0067; D-0069; D-0071; D-0077; D-0080; D-0082; D-0083; D-0084; D-0086; D-0088; D-0090; D-0091; D-0097 (tag with a must-fix open); D-0117 (the orchestrator corrected an unlocked test); D-0127 item 4.

## 5. Tentative only until an agent review

| Entry | Says | Did it happen |
|---|---|---|
| D-0049, D-0054 | not yet implemented | Yes: tasks 0088 and 0102 are `done` (task files; no later entry says so) |
| D-0056 | W07 review to come | Yes: D-0057, D-0061, D-0065 |
| D-0068 | W08 review not run | Yes: D-0072 |
| D-0072 | implementation follows | Yes: D-0081, reviewed in D-0083 |
| D-0074 | tentative | Yes: D-0097; item 4 found wrong, task 0131 open |
| D-0078 | review not run | Yes: D-0080 |
| D-0081 | review not run | Yes: D-0083 |
| D-0092, D-0093 | review not run | Yes: D-0097, confirmed |
| D-0095 | confirm on screen | Yes, in the entry's own outcome; file-panel test still open (I7) |
| D-0096 | until the independent review | Yes: D-0098, three must-fix, fixed by D-0100, D-0101 |
| D-0102 | until the first converted app is reviewed | Not shown: apps converted (D-0117, D-0118), no review entry |
| D-0103 | tests and lock change not locked | Yes: D-0104, D-0107, reviewed in D-0109 |
| D-0106 | until reviewed | Yes: D-0109, stands |
| D-0111 | until implemented and reviewed | Yes: D-0115, then D-0125 (disagrees on 0140) |
| D-0115 | until reviewed | Yes: D-0125 |
| D-0116 | tests author may object | Yes: D-0117 item 4, stands |
| D-0127 | tentative item 4 | Carried out (D-0135); its review, task 0177, not shown |
| D-0129, D-0130 | review owed (task 0170) | Partly: review 28 is cited in D-0133, D-0136, D-0137; no entry records its verdict on 0146 and 0151 |
| D-0135 | review owed (task 0177) | Not shown |
| D-0139 | tests and implementation in task 0183 | Not shown: task 0183 is `open` |

## 6. Doubts

Left `yes`, unsure:

- **D-0141, D-0142: no older entry states the overridden default.** "Each word as its entry was written" and "pointing only where needed" are in `QUESTIONS.md` A1, A2 and the design doc only. D-0017 item 4 and report choice 9 (ligature is a recorded variant, never derived) still agree with D-0141, so they are not marked.
- D-0017 item 1 and report choice 5 keep ביבליאָטעק in the canonical file. D-0143 says the word may stay in the lexicon; not marked.
- D-0143: only D-0033 item 4 is marked. Many entries use the name ביבליאָטעק or mention the umbrella (D-0055, D-0071, D-0078, D-0080, D-0088, D-0120); D-0143 says "nothing is changed yet" and leaves the link product open, so they stay `yes`.
- D-0030 item 3 ("one kind, `requirement`", "only the declaration is renamed", "built-in table empty until W07"): later grown by D-0071 item 6, D-0082, D-0056 item 12. Read as growth, not marked.
- D-0035 report choice 13 ("`fmt` does not apply final forms") against the orchestrator's reading in D-0144 item 1 ("a word in no lexicon gets the default"). The reading is tentative; not marked.
- D-0040 item 3 (scan output replaces the hand-written lists) against D-0069 item 3 (the selection stays hand-reviewed; the scan proposes). Not marked.
- D-0073 Q15 and Q23, D-0102 (the viewer harness's `/(` written as `\u{2F}(`): made unnecessary by D-0144 item 6, but no entry says to revert the originals. Not marked.
- D-0036 item 3 says the lexer rejects `\(` in string text; D-0144 item 6 changes that. A lock-change record, not marked.
- D-0074 item 4 and D-0075 (rule H2): D-0097 calls the rule false but says both "stand as written" until task 0131, which is open.
- D-0084 item 5 "fewest parameters" (D-0109 F2) and D-0103 rule 2 (D-0109 F3): found wrong in corners, follow-up tasks only.
- D-0096 choice 5: D-0098 faults the implementation, not the rule.
- D-0115 rule B: D-0125 found it wrong for own initializers; extended by D-0131 and D-0139, not replaced.
- D-0016 (W03 tests locked ahead): D-0034 changes the practice for later waypoints; the one-off decision was carried out.
- D-0045 against D-0142: `QUESTIONS.md` says the A2 ruling fits the default; E8 is open.

Marked, but judge:

- D-0001 is `partly`, not `no`: the branch `attempt-003` still holds; only the worktree went.
- D-0033: "plus the umbrella ביבליאָטעק" is struck on D-0143's "Supersedes" line, although whether a link product stays is open.
- D-0044 item 6 is struck on D-0056 item 12 ("the design said the built-in table would hold them").
- D-0128: the sentence "My answer to the lane…" is struck too; it is outside the Decision line.
- D-0131 point 1 is only partly struck, although D-0139's title says "points 1 to 3 replaced": D-0133 item 3 and D-0139 item 2 keep rule B's call forms.
- D-0133 is `no`, yet its items 2 and 3 live on in D-0139 items 4 and 2.
- D-0091: only "at most 4 heavy builds at once" is struck; D-0121 still cites it as the machine's cap.
- Ten `partly` entries have no strikethrough (third table above).

Not touched, for the lead:

- The entry template and "How entries are classified" still say three attributes; `tools/decisions_table.py` was not run.
- Two "Added when implemented" notes look attached to the wrong entry: the one under D-0027 describes D-0026, the one under D-0041 describes D-0039 item 1.

## Self-check

- 143 entries, each with exactly one `In effect` line directly after `Human review`; values 104 `yes`, 30 `partly (`, 9 `no (`.
- `git diff --stat`: only `DECISIONS.md` (290 insertions, 147 deletions).
- With the 143 `In effect` lines, the 39 added pointers and all 148 `~~` pairs removed, the file is byte-identical to `HEAD:DECISIONS.md` (`verify.py` in this directory; `apply.py` made the edits).
- No `~~` inside a fenced block; every `~~` pair closes on its own line; no entry marked `yes` holds a strike.
