import Foundation
import GikhCore

func read(_ p: String) -> String { try! String(contentsOf: URL(fileURLWithPath: p), encoding: .utf8) }
func write(_ s: String, _ p: String) {
    try? FileManager.default.createDirectory(at: URL(fileURLWithPath: p).deletingLastPathComponent(), withIntermediateDirectories: true)
    try! Data(s.utf8).write(to: URL(fileURLWithPath: p))
}
func lexicon(_ d: String) -> Lexicon { try! Lexicon.load(directory: URL(fileURLWithPath: d)) }

let a = Array(CommandLine.arguments.dropFirst())
switch a[0] {
case "a2b":
    // a2b <lexdir> <in.swift> <out.gikh>
    let lex = lexicon(a[1]); let t = try! KeywordTable.generate(from: lex).table
    let r = try! RefAToB.aToB(read(a[2]), conv: NameConverter(lexicon: lex), keywords: t, spellings: RefSpellings(lexicon: lex))
    write(r.output, a[3])
    for i in r.issues { print("\(a[2]):\(i)") }
case "b2a":
    let lex = lexicon(a[1]); let t = try! KeywordTable.generate(from: lex).table
    let r = try! RefAToB.bToA(read(a[2]), conv: NameConverter(lexicon: lex), keywords: t)
    write(r.output, a[3])
    for i in r.issues { print("\(a[2]):\(i)") }
case "corpus":
    // corpus <lexdir> <outdir> <file.swift>...
    let lex = lexicon(a[1]); let t = try! KeywordTable.generate(from: lex).table
    let conv = NameConverter(lexicon: lex); let sp = RefSpellings(lexicon: lex)
    var outcomes: [String: Int] = [:]
    var roleOutcomes: [String: Int] = [:]
    var missing: [String: Int] = [:]
    var ambiguousA: [String: Int] = [:]
    var ambiguousB: [String: Int] = [:]
    var kwCollisions: [String] = []
    var total = 0, exactPlain = 0, exactOracle = 0, files = 0, ambSpots = 0, identSpots = 0
    let dictDir = ProcessInfo.processInfo.environment["DICTS"]
    func dictEntries(_ app: String) -> [DictionaryEntry] {
        guard let d = dictDir else { return [] }
        var all: [DictionaryEntry] = []
        for n in ["bibliotek-sim", app] {
            let path = "\(d)/\(n).yaml"
            guard FileManager.default.fileExists(atPath: path) else { continue }
            all += try! ProjectDictionary.load(SourceText(text: read(path), file: path)).entries
        }
        return all
    }
    for f in a.dropFirst(3) {
        files += 1
        let src = read(f)
        let name = URL(fileURLWithPath: f).deletingPathExtension().lastPathComponent
        let app = URL(fileURLWithPath: f).deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
        do {
            var opts = RefAToBOptions(); opts.entries = dictEntries(app)
            let r = try RefAToB.aToB(src, conv: conv, keywords: t, spellings: sp, options: opts)
            write(r.output, "\(a[2])/\(app)/\(name).gikh")
            for s in r.stats {
                total += 1; outcomes[s.outcome, default: 0] += 1
                roleOutcomes["\(s.role) \(s.outcome)", default: 0] += 1
            }
            for i in r.issues {
                switch i.kind {
                case "untranslated": missing[i.detail, default: 0] += 1
                case "ambiguous": ambiguousA[i.detail, default: 0] += 1
                case "keyword-collision": kwCollisions.append("\(app)/\(name):\(i)")
                case "resolved", "ambiguous-entries": print("RES \(app)/\(name):\(i)")
                case "error", "unsupported", "untranslated-keyword": print("ISSUE \(app)/\(name):\(i)")
                default: break
                }
            }
            let plain = try RefAToB.bToA(r.output, conv: conv, keywords: t, entries: opts.entries)
            identSpots += plain.names
            if plain.names != r.englishNames.count { print("NAMECOUNT \(app)/\(name) a=\(r.englishNames.count) b=\(plain.names)") }
            for i in plain.issues where i.kind == "ambiguous" { ambiguousB[i.detail, default: 0] += 1; ambSpots += 1 }
            for i in plain.issues where i.kind == "error" { print("BPARSE \(app)/\(name):\(i)") }
            write(plain.output, "\(a[2])/\(app)/\(name).back.swift")
            let okPlain = Array(plain.output.utf8) == Array(src.utf8)
            let oracle = try RefAToB.bToA(r.output, conv: conv, keywords: t, entries: opts.entries) { ordinal, _, _ in r.englishNames[ordinal] }
            let okOracle = Array(oracle.output.utf8) == Array(src.utf8)
            if okPlain { exactPlain += 1 }
            if okOracle { exactOracle += 1 }
            write(oracle.output, "\(a[2])/\(app)/\(name).oracle.swift")
            print("FILE \(app)/\(name).swift names=\(r.englishNames.count) a2b-issues=\(r.issues.count) b2a-ambiguous=\(plain.issues.filter { $0.kind == "ambiguous" }.count) exact-table=\(okPlain) exact-index=\(okOracle)")
        } catch {
            print("FAIL \(app)/\(name): \(error)")
        }
    }
    print("TOTAL files=\(files) names=\(total) b-names=\(identSpots) exact-table=\(exactPlain) exact-index=\(exactOracle) b2a-ambiguous-spots=\(ambSpots)")
    for (k, v) in outcomes.sorted(by: { $0.key < $1.key }) { print("OUTCOME \(k) \(v)") }
    for (k, v) in roleOutcomes.sorted(by: { $0.key < $1.key }) { print("ROLE \(k) \(v)") }
    for (k, v) in missing.sorted(by: { ($0.value, $1.key) > ($1.value, $0.key) }) { print("MISSING \(k) \(v)") }
    for (k, v) in ambiguousA.sorted(by: { $0.key < $1.key }) { print("AMBIG-A \(k) \(v)") }
    for (k, v) in ambiguousB.sorted(by: { $0.key < $1.key }) { print("AMBIG-B \(k) \(v)") }
    for k in kwCollisions { print("KWCOLL \(k)") }
case "conv":
    // conv <lexdir> <name> [word=yiddish]...
    let lex = lexicon(a[1])
    var senses: [String: String] = [:]
    for kv in a.dropFirst(3) { let p = kv.split(separator: "=", maxSplits: 1).map(String.init); senses[p[0]] = p[1] }
    let c = RefAToB.convert(a[2], lexicon: lex, senses: senses)
    print(c.text, c.issues)
case "w063":
    // w063 <lexdir> <modeA.swift> <outdir> <index|noindex> [<modeB override>]
    let lex = lexicon(a[1]); let t = try! KeywordTable.generate(from: lex).table
    let conv = NameConverter(lexicon: lex); let sp = RefSpellings(lexicon: lex)
    let src = read(a[2]); let out = a[3]
    var opts = RefAToBOptions(); opts.module = "Store"
    let r = try! RefAToB.aToB(src, conv: conv, keywords: t, spellings: sp, options: opts)
    write(r.output, out + "/main.gikh")
    for i in r.issues { print("A2B \(i)") }
    let entries = r.d3.map { DictionaryEntry(dictionary: .project, namespace: Namespace($0.namespace), english: try! Signature(parsing: $0.english), yiddish: try! Signature(parsing: $0.yiddish), location: nil) }
    for d in r.d3 { print("D3 \(d.namespace) \(d.english) \(d.yiddish)") }
    let b = a.count > 5 ? read(a[5]) : r.output
    var ctx: RefIndexContext? = nil
    if a[4] == "index" || a[4] == "stale" {
        let built = a[4] == "stale" ? read(ProcessInfo.processInfo.environment["STALE_FROM"]!) : b
        let (c, map) = try! RefTranspile.bToC(built, gikhPath: "/fixtures/W06/store/main.gikh", keywords: t, fallbacks: [])
        write(c, out + "/main.swift")
        write(map.map(\.line).joined(separator: "\n") + "\n", out + "/main.map.tsv")
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        p.arguments = ["swiftc", "-index-file", "-index-file-path", out + "/main.swift", "-parse-as-library", "-swift-version", "6", "-module-name", "Store", out + "/main.swift"] + (ProcessInfo.processInfo.environment["PRELUDE"].map { [$0] } ?? []) + ["-index-store-path", out + "/store"]
        try! p.run(); p.waitUntilExit(); print("SWIFTC exit \(p.terminationStatus)")
        let idx = try! RefIndex(storePath: out + "/store")
        ctx = RefIndexContext(index: idx, modeCPath: out + "/main.swift", map: map)
    }
    let back = try! RefBToA.run(b, file: "main.gikh", module: "Store", conv: conv, keywords: t, entries: entries, index: ctx)
    write(back.output, out + "/main.back.swift")
    for i in back.issues { print("B2A \(i)") }
    print(Array(back.output.utf8) == Array(src.utf8) ? "EXACT" : "DIFFERENT")
case "latin":
    // latin <files>: word tokens with a Latin letter (W09x.5-style scan), regex literals too
    let empty = try! KeywordTable(rows: [])
    var counts: [String: Int] = [:]
    for f in a.dropFirst() {
        let lx = try! ModeBLexer(keywords: empty).lex(read(f))
        for t in lx.tokens where (t.kind == .word || t.kind == .regex) && t.text.unicodeScalars.contains(where: { $0.isASCII && $0.properties.isAlphabetic }) {
            print("\(f):\(t.range.start.line): \(t.text)")
            counts[t.text, default: 0] += 1
        }
    }
    for (k, v) in counts.sorted(by: { $0.key < $1.key }) { print("LATIN \(k) \(v)") }
case "fixture":
    // fixture <lexdir> <dict.tsv|-> <module> <out-dir> <file.swift>...
    // dict.tsv: namespace<TAB>english<TAB>yiddish (dictionaries 2, 3, 5 for the fixture)
    let lex = lexicon(a[1]); let t = try! KeywordTable.generate(from: lex).table
    let conv = NameConverter(lexicon: lex); let sp = RefSpellings(lexicon: lex)
    var entries: [DictionaryEntry] = []
    if a[2] != "-" {
        for line in read(a[2]).split(separator: "\n") where !line.hasPrefix("#") {
            let f = line.split(separator: "\t").map(String.init)
            entries.append(DictionaryEntry(dictionary: f[0].hasPrefix("#") ? .macrosAndSelectors : .project, namespace: Namespace(f[0]), english: try! Signature(parsing: f[1]), yiddish: try! Signature(parsing: f[2]), location: nil))
        }
    }
    for f in a.dropFirst(5) {
        let src = read(f)
        let stem = URL(fileURLWithPath: f).deletingPathExtension().lastPathComponent
        var opts = RefAToBOptions(); opts.entries = entries; opts.module = a[3]
        do {
            let r = try RefAToB.aToB(src, conv: conv, keywords: t, spellings: sp, options: opts)
            write(r.output, "\(a[4])/\(stem).gikh")
            for i in r.issues { print("A2B \(stem).swift:\(i)") }
            for d in r.d3 { print("D3 \(stem) \(d.namespace)\t\(d.english)\t\(d.yiddish)") }
            let all = entries + r.d3.map { DictionaryEntry(dictionary: .project, namespace: Namespace($0.namespace), english: try! Signature(parsing: $0.english), yiddish: try! Signature(parsing: $0.yiddish), location: nil) }
            let back = try RefBToA.run(r.output, file: stem + ".gikh", module: a[3], conv: conv, keywords: t, entries: all, index: nil)
            write(back.output, "\(a[4])/\(stem).back.swift")
            for i in back.issues { print("B2A \(stem).gikh:\(i)") }
            let again = try RefFormat.format(r.output, spellings: sp).output
            print("FIXTURE \(stem) roundtrip=\(Array(back.output.utf8) == Array(src.utf8)) fmt-idempotent=\(again == r.output)")
        } catch { print("FIXTURE \(stem) ERROR \(error)") }
    }
case "kwcheck":
    let t = KeywordTable.compiled
    for w in a.dropFirst() { print(w, t.english(forYiddish: w) ?? "-") }
case "loaddict":
    do {
        let m = try ProjectDictionary.load(SourceText(text: read(a[1]), file: a[1]))
        for e in m.entries { print("OK", e.namespace, e.english, e.yiddish, e.location!) }
        let lex = lexicon(a[2])
        print("missing words:", LexiconCheck.missingWords(in: m.entries, lexicon: lex).map { $0.word })
    } catch { print("ERROR", error) }
case "bparse":
    let lex = lexicon(a[1]); let t = try! KeywordTable.generate(from: lex).table
    for f in a.dropFirst(2) {
        let p = try! ModeBParser.parse(read(f), keywords: t)
        print(f, "diagnostics:", p.diagnostics.count, p.diagnostics.first.map { "\($0.position): \($0.message)" } ?? "")
    }
case "b2aonly":
    // b2aonly <lexdir> <dict.tsv> <module> <file.gikh>
    let lex = lexicon(a[1]); let t = try! KeywordTable.generate(from: lex).table
    var entries: [DictionaryEntry] = []
    for line in read(a[2]).split(separator: "\n") where !line.hasPrefix("#") {
        let f = line.split(separator: "\t").map(String.init)
        entries.append(DictionaryEntry(dictionary: .project, namespace: Namespace(f[0]), english: try! Signature(parsing: f[1]), yiddish: try! Signature(parsing: f[2]), location: nil))
    }
    let r = try! RefBToA.run(read(a[4]), file: "x", module: a[3], conv: NameConverter(lexicon: lex), keywords: t, entries: entries, index: nil)
    print(r.output); for i in r.issues { print("B2A \(i)") }
case "shared":
    // Yiddish words with several English entries, and English words with several senses.
    let lex = lexicon(a[1])
    var byY: [String: [String]] = [:], byE: [String: [String]] = [:]
    for e in lex.entries { guard let en = e.english else { continue }; byY[e.yiddish, default: []].append(en); byE[en, default: []].append(e.yiddish) }
    for (k, v) in byY.sorted(by: { $0.key < $1.key }) where v.count > 1 { print("SHARED-Y \(k) \(v.joined(separator: ","))") }
    for (k, v) in byE.sorted(by: { $0.key < $1.key }) where v.count > 1 { print("MULTI-E \(k) \(v.joined(separator: ","))") }
    print("entries=\(lex.entries.count) conflicts=\(lex.conflicts.count)")
default: print("?")
}
