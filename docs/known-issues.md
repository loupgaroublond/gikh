# Gikh 0.1.0: known issues

## 1. What this release is

Version 0.1.0 is a first release. It holds the `gikh` command (Homebrew), the build plugin and the
Yiddish wrapper library (a Swift package). The wrapper library covers the Apple and Swift API that
five example programs needed (a command-line tool, a SwiftUI app, a charts app, a SwiftData app and
a text viewer); it does not cover all of Apple's frameworks.

When your program uses something the library lacks, `gikh to-yiddish` still writes a Yiddish name for
it, and the build stops with `cannot find '<Yiddish name>' in scope` or `has no member '<Yiddish
name>'`. Write that one name in English in the `.gikh` file, run `gikh fmt`, and build again; English
names compile. Keep them few, and see "Limits" below for how a reconversion undoes them.

Needs macOS 27 on Apple silicon and Xcode 27.2 or later (tested with 27.3). `docs/install.md` has the
setup.

## 2. Limits you may hit

### Names Swift needs in English

- **A custom `main`, `CodingKeys` or ArgumentParser option names behave differently.** You see: a
  custom `static func main()` is ignored (the default runs) or the build asks for the function you
  wrote; JSON keys are the Yiddish property names; command-line options are Yiddish (`--צאָל`). Why:
  `gikh to-yiddish` translates names that Swift reads by their English spelling. Instead: write
  these names in English in the `.gikh` file and run `gikh fmt`; for ArgumentParser, give the option
  name explicitly (`name: .customLong("count")`) and keep those calls in English too. (task 0214)
- **A reconversion undoes every English name you kept.** You see: after `gikh to-english` then `gikh
  to-yiddish`, the names above, and any name you wrote in English because the library lacks it, are
  Yiddish again and the build breaks or misbehaves. Why: the conversion translates every name it
  knows. Instead: once you work in `.gikh` files, edit them and run `gikh fmt`; do not regenerate
  them from English.
- **`to-yiddish` can report "0 names stay English" for a file that will not build.** You see: that
  report, then a build error naming a Yiddish name the library does not have (for example
  `ArgumentHelp(…, discussion:)`). Why: the converter does not check names against the library. Instead:
  write the name in the error in English. (task 0220)
- **`type(of:)` and `TaskPriority.background` do not build in Yiddish.** You see: `cannot find 'טיפּ'
  in scope`, or `type 'TaskPriority' has no member 'הינטערגרונט'`. Why: the converter writes Yiddish
  names the library does not provide. Instead: write both in English. (task 0161)
- **Your own names must be made of lexicon words.** You see: a name with a word the lexicon lacks stays
  English and is reported. Why: only the lexicon's owner adds words. Instead: rename it with common
  words.

### Library members without a Yiddish wrapper

- **A call of a library function or initializer with argument labels, where the library has no
  wrapper.** You see: a compiler error at the call (the label is Yiddish and unknown). Why: the tool
  restores English labels only for member calls (`xs.drop(while: …)`), not for bare calls such as
  `f(for: …)` or `T(for: …)`, nor for a member whose base name is a lexicon word (`prefix(while:)`),
  nor for `self.init(…)` in an extension. Instead: write the label, or the name and label, in English.
  (tasks 0207, 0161)
- **Labels of unwrapped members are restored only in targets without unknown imports.** You see: the
  same compiler error on a member call (`xs.drop(בשעת: …)`) in a target where any file imports a
  module that is not an Apple framework or a wrapper module (another module of your project, a third
  party's), or when you build with `--no-target-facts`. Why: the tool cannot see that module's own
  declarations and would otherwise call the library's member where you meant yours. Instead: write the
  English label yourself. Sources that another build plugin generates are not seen either.
- **An own member and a library member with the same name and labels.** You see: your own member is
  used and the library's call is refused (or the reverse). Why: the tool has no types and cannot tell
  the receivers apart. Instead: give your member another name or label.
- **A member that another module of your project adds to a library type may be silently bypassed.**
  You see: with a wrapped member of the same Yiddish spelling, a call reaches the library's member,
  not the module's. Why: the tool sees only the target it builds. Instead: give the member another
  name. (task 0174)
- **Key paths that name a library property.** You see: in a program that also declares a property of
  the same name (`/.צאָל`), the tool leaves the component Yiddish and reports it
  (`gikh to-hybrid … --key-path-report`). If it meant the library's property, it compiles to a
  different key path than in English (not equal, no memory offset, no string form); if it meant yours,
  it is right. Why: deciding needs the compiler's types. Instead: use the report, and write the
  component in English where you meant the library's. (task 0226)

### Initializers

- **An own initializer with a variadic parameter and a label the library also uses.** You see: the
  build stops at your declaration with a message naming the remedy. Why: the tool cannot forward such
  an initializer. Instead: use another label, or a static factory function. (task 0183)
- **Two call forms the tool cannot attribute to a type**: an implicit `.init(…)` or a metatype value
  (`type(of: x).init(…)`). You see: where English would pick the library's variadic initializer over
  your own lower-ranked one with the same labels, your own is called. Also, an initializer with such
  labels declared by an English module your target imports. Why: no type is known there. Instead:
  write the type name before `init`, or use other labels. (task 0183)
- **A twin initializer in your Mode C.** A declaration like the above gets a second, English-labelled
  initializer on the same line in the generated Swift; it is not in your `.gikh` file and you can
  ignore it. (task 0183)

### SwiftData

- **Model and stored-property names are ASCII in the store.** You see: your `@מאָדעל` class and its
  persisted properties are compiled under ASCII names (the English reading of the word where there is
  one, else a fixed spelling such as `Y_gs_b_u_kf`, with column names such as `ZY_T_Y_T_L`). Your
  Yiddish names keep working through an alias and forwarding properties. Why: Core Data aborts on
  non-ASCII entity and attribute names. Instead: nothing to do for ordinary code. A store written by a
  build that named things differently (for example the English build of the same app) opens, but
  records holding an enum value do not decode across builds. Do not share a store between them.
  (task 0214)
- **A persisted `var` without a type annotation stops the build** with `a stored property of a
  SwiftData model needs a type annotation in Gikh`. Why: the forwarding property needs the type.
  Instead: write the type. (task 0214)
- **Not handled, and not warned about:** persisted properties inside `#if`, `let` and
  several-binding declarations (SwiftData itself refuses the last two), and a model nested in another
  type and named qualified in a key path that SwiftData reads (`SortDescriptor(\Outer.Model.name)`).
  You see: a crash at run time such as `Couldn't find \Label.…`. Instead: declare models at top level
  and name them without qualification. (task 0214)
- **`#Index` and `#Unique` have no Yiddish form.** Write them in English. (task 0214)

### Macros

- **Messages from inside the Yiddish macros are in English.** You see: the compiler's own text for an
  error in a model or state declaration names `@Model`, `@State`, `@Query`, `@Observable` or
  `#Predicate`. Why: it comes from Apple's macro implementation. Instead: read it as the Yiddish macro.
  (task 0227)
- **`@Attribute`, `@Relationship`, `@Transient` and the members inside `#פּרעדיקאַט { … }` are written
  in English in the generated Swift** (reported in the fallback report). Why: SwiftData reads them by
  name. Instead: nothing; this is not a defect in your program. (task 0098, task 0100)

### Other limits

- **Regex literals are written `#/…/#` in Mode B.** You see: a bare `/…/` in imported English code is
  rewritten to `#/…/#` with a warning. Instead: write the extended form. (task 0191)
- **A target mixing English `.swift` files and `.gikh` files.** You see: an English file that calls a
  `.gikh` declaration by its English name either fails with a label error, or silently calls the
  library's member of the same name and labels. Why: no tool converts the `.swift` file against the
  `.gikh` declarations. Instead: write the callers in `.gikh` too. (task 0216)
- **`gikh compile` from Homebrew fails with `no such module`** for any program that imports a wrapper
  module. Instead: build with SwiftPM or Xcode. (docs/install.md)
- **`to-yiddish --lexicon <dir>` is not read by the other commands.** You see: `fmt`, `verify` or the
  build refuse what a custom lexicon directory produced. Instead: use the default lexicon. (task 0209)
- **`gikh scan` (and `gikh audit`) refuse some complete index stores** (a source file outside the
  target, an in-project `DerivedData`, a symlinked source directory) and cannot leave a path out.
  (task 0143)
- **No version check between the command and the package** except the warning of `--project` for
  `to-yiddish`, `to-english` and `to-hybrid`. Keep both at the same version.
- **The first build of a project is slow** (30 to 65 s, 550 to 750 MB with warm caches; longer on a new
  machine): it compiles `gikh` and swift-syntax.

### Cut from this release

- **A trailing closure given to an `@autoclosure` parameter** whose result is generic or a function
  type. You see: a wrongly chosen wrapper; the compiler reports it. Rare. (task 0131)
- **`CGPoint` and `CGFloat`.** You see: a `CGPoint` built from `CGFloat` values goes through the
  `Double` wrapper; a Foundation-only program sees `CGPoint.x` as `Double`. Costs a conversion or a
  compile error with a clear type message. (tasks 0221, 0181)
- **A word that mixes a ligature with a two-letter digraph** (for example two different digraphs in
  one word, one written as a ligature). You see: `gikh fmt` does not rewrite it and `gikh verify` does
  not report it; the word is not a known symbol and the build says so. (task 0198)
- **A static used through a concrete type** (`HierarchicalShapeStyle.secondary`, `let m: Material =
  .bar`) reaches the protocol's member, not the concrete type's, so the result can differ from the English
  program or fail to compile. (task 0219)
- **`Double(n)` in an extension of `Date`** does not compile in the generated Swift. Loud. (task 0179)

## 3. Not in this release

- The text viewer and the five example programs (command-line tool, SwiftUI, charts, SwiftData,
  viewer). They are examples in the development repository, not products.
- A prebuilt `gikh` binary or a Homebrew bottle: both the command and the plugin build from source.
- Wrapper coverage beyond the five examples (section 1).
- Yiddish forms for `#Index` and `#Unique`, and the other items listed in section 2.

## 4. Reporting a problem

Report it at `<ISSUES-URL>`, with the `.gikh` file, the command and the full error text.
