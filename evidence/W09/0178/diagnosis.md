# Task 0178 (and W09d.8): why the Yiddish swiftdata app aborts at launch

Diagnosis lane, 2026-12-16. No product code changed. macOS 27 (Darwin 27.0.0), Swift 6.4.4, the SDK of the
Command Line Tools.

## The exception

`NSUnknownKeyException`, reason: `The key '״מחבר' is not defined for this NSKnownKeysDictionary`.

- Crash report of 10:23 today (the app's own `.ips`), last exception backtrace, reduced:
  `objc_exception_throw` ← `-[NSSQLEntity entityDescription]` ← `-[NSSQLModel _generateModelWithError:]` ←
  `-[NSSQLModel initWithManagedObjectModel:…]` ← `-[NSSQLCore initWithPersistentStoreCoordinator:…]` ←
  `-[NSPersistentStoreCoordinator addPersistentStoreWithType:…]` ← … ← `-[NSPersistentContainer
  loadPersistentStoresWithCompletionHandler:]` ← SwiftData ← `static ״ביכערײַ־שפּײַכלער.מאַכן־באַהעלטער()` ←
  `״ביכערײַ־אַפּ.init()` ← `App.main()`. The throw is in Core Data's SQL model generation, before the store
  file is read.
- The reason, from the app itself: the built Yiddish app (build of 10:23 today) launched directly with
  `--in-memory` (so no store on disk is opened) prints the line above to standard error and aborts (exit by
  SIGABRT). The English original (`Library.app`, Mode A build) launched the same way was alive after 8 s and was
  stopped by the wrapper.

## The cause

**Core Data's SQLite store cannot build its model when an entity name (or, separately, an attribute name) is
not ASCII and is not the first one; SwiftData takes entity names from the Swift class names and attribute names
from the stored property names, so every `@Model` program whose Mode C keeps the Yiddish names aborts.** It is
the names, not a stale store, and not Gikh's library: the same abort happens with no Swift at all.

Evidence, each run headless (no screen) from scratch copies:

| Program | Names | Store | Result |
|---|---|---|---|
| the app's Mode C `Models.swift` (as the plugin wrote it, compiled against the built library) + a 10-line main that builds the app's `Schema` and `ModelConfiguration("Library", …)` | Yiddish | in memory | `NSUnknownKeyException … '״מחבר'` |
| same | Yiddish | a fresh store file in scratch | same exception |
| same | Yiddish | a scratch copy of the real store | same exception |
| the Mode A `Models.swift` (English original) + the same main | English | in memory / fresh file / copy of the real store | ok (0, 0, 5 books) |
| `model-names.swift` (this directory) | English | in memory | ok |
| `model-names.swift -D YI`: two `@Model` classes `״מחבר`, `״בוך` | Yiddish classes | in memory | `NSUnknownKeyException … '״מחבר'` |
| `model-names.swift -D ATTR`: English classes, Yiddish property names | Yiddish attributes | in memory | `NSInvalidArgumentException … attempt to insert nil object from objects[4]` (the crash of `evidence/WR/review.md` row "@Model") |
| `coredata-objc.m` (Objective-C, Core Data only, no Swift, no SwiftData): `./cd Book Other` | ASCII | SQLite at /dev/null | ok |
| `./cd Book Öther`, `./cd Ab Böok`, `./cd ״בוך ״מחבר` | a non-ASCII entity not first | same | `NSUnknownKeyException … 'Öther'` (resp. `'Böok'`, `'״מחבר'`) |
| `./cd Böok Other`, `./cd Öther Zed`, `./cd ״בוך` | the non-ASCII entity first, or alone | same | ok |

Bisection (scratch, not kept; all with `isStoredInMemoryOnly: true`): Yiddish class names only → abort; Yiddish
property names only → abort (the nil-insert variant); a single `@Model` class `Böok` or a single property `ö` →
ok; any Latin-1 letter is enough (`Böok`, `Öther`), as is a lone `־` (`Bo־ok`) or a lone `״` (`״Book`). Core Data
built by hand from Swift with the Yiddish names fails the same way; one entity with the Yiddish names saves and
fetches fine. So the defect is in Core Data's SQL model (an `NSKnownKeysDictionary` lookup that does not find
non-ASCII keys other than the first); the exact rule inside Core Data was not established and need not be.

**The stale-store hypothesis is ruled out.** The app is not sandboxed; `ModelConfiguration("Library")` puts its
store at `~/Library/Application Support/Library.store`, a path both builds share (the bundle id does not enter
it). That file was last written 2026-12-15 19:55 and holds the English schema (`Z_PRIMARYKEY`: `Author`, `Book`,
`Tag`; 5 books; read from a scratch copy). The Yiddish names abort before the store is read, in memory and with a
fresh file alike; the English models open a copy of that store and read 5 books. The real file was not touched.

**Same cause as probe r4: yes.** r4's Mode C died with `The key '״זאַך' is not defined for this
NSKnownKeysDictionary` (`evidence/W08/0172-tests-report.md` §7, §11.5): two `@Model` classes with Yiddish names.
r4's own initializer, factory and metatype parameter are irrelevant; two model classes with non-ASCII names are
enough. The English names passed there for the same reason they pass here.

Why it shows only now: the Yiddish app's models have had Yiddish names since the conversion of 12-01 (D-0117);
whether W09d.8 ever launched the Yiddish swiftdata app successfully was not checked here. Whether earlier macOS
versions had the defect is not known (only macOS 27 was available).

## Proposed fix

There is no SwiftData API that names an entity or an attribute apart from the Swift declaration:
`@Model` takes no arguments; `@Attribute(originalName:)` is only a migration hint (tested: `@Attribute(originalName:
"title") var טיטל` still aborts). Gikh's library cannot change the name either (it is the user's class). So the
names must be ASCII **in Mode C**, and Mode B stays Yiddish. Where:

**In the transpiler (B→C), recommended.** For a type marked `@Model` (and its `@Model` subclasses) B→C writes:
the class declaration under its English name, and the stored properties (those the macro persists, i.e. not
`@Transient`, not computed) under their English names, at the declaration and at every use: member accesses,
key paths (`\״בוך.טיטל` in `#Predicate`, `SortDescriptor`, `@Relationship(inverse:)`), memberwise uses. The type
keeps its Yiddish spelling everywhere else through a typealias written next to it, `typealias ״בוך = Book`
(tested: `ModelContainer(for: ״בוך.self)`, `FetchDescriptor<״בוך>` with a `#Predicate` work, entity name `Book`).
The English names are the ones `to-english` already produces for these words (the regenerated Mode A matches its
hashes, so the reverse mapping exists). This is design step 2 ("where the compiler cannot accept Yiddish, B→C
writes the English name"); here it is the runtime (Core Data) that cannot, and it is recorded as a fallback/bug
like the others.

What it costs and gains:
- Silent in Mode B: the user writes Yiddish; nothing visible. The cost is in Mode C, compiler messages and the
  debugger: model types and their stored properties appear in English (the typealias keeps the type's Yiddish
  name in most diagnostics). It must be documented (docs/b-to-c.md, install troubleshooting) and covered by held
  tests: `model-names.swift -D YI` as a `.gikh` program must run, and a predicate on a stored property must work.
- Stable stores: the entity and column names follow the English word, not its Yiddish spelling, so a respelling
  pass (as on 12-15) does not orphan a user's existing store; and a Yiddish and an English build of one program
  read the same store (they share `Application Support/<name>.store` when unsandboxed). Any other ASCII scheme
  (an escape of the Yiddish spelling, or a transliteration) avoids the abort but changes the schema with every
  respelling and makes the shared store unreadable to the other build (a migration error at launch, which this
  app turns into `fatalError`).
- A name with no English in the lexicon (a user's own new word) needs a rule: fall back to an ASCII escape of the
  Yiddish spelling with a warning, or refuse with a message naming the word. This is a decision for DECISIONS.md.
- For a user's ordinary SwiftData program: it works; the Mode C schema is English; `Schema.entityName(for:)` and
  `String(describing:)` of a model type return the English name (visible only if the program prints them).

Alternatives rejected: keeping the model names English in the app's `.gikh` (breaks "Mode B is 100% Yiddish");
reordering the schema so the one non-ASCII entity is first (works only for one entity and not for attributes).

**Task 0214 covers it** (criterion "A SwiftData `@Model` type with a Yiddish name does not crash at run time";
D-0163). It must be read as covering the stored property names too (the ATTR case aborts on its own), and its
Mode B design question is the one above. Task 0178 can be closed as the same cause once 0214's tests hold
`model-names.swift` (both variants) as Gikh programs; W09d.8 for swiftdata stays red until 0214 is implemented.

## Files here

- `model-names.swift`: the smallest failing program, English passes, `-D YI` and `-D ATTR` abort (build lines at
  its top).
- `coredata-objc.m`: the same abort with Core Data alone, entity names from the command line.

## Not established

- The exact rule inside Core Data (first entity exempt; probably the first key of the `NSKnownKeysDictionary`).
- Whether macOS versions before 27 have the defect, and whether Apple documents ASCII-only entity names.
- Whether W09d.8 ever passed with the Yiddish swiftdata app.
