# Generates the four W09 sections of bibliotek/macros-and-selectors.yaml from what `gikh to-yiddish`
# (the compiled lexicon's NameConverter, through A→B) writes for each English name in its own role.
# usage: gen.py <gikh> <attribute task> <builtin-label task> <tuple-label task>
import re, subprocess, sys, tempfile, os
gikh, t_attr, t_label, t_tuple = sys.argv[1:5]
probes = {  # english -> (Mode A line, regex with one group over the marker-free Mode B line)
 'escaping': ('func p1(_ g: @escaping () -> Void) {}', r'@(\S+) \('),
 'autoclosure': ('func p2(_ g: @autoclosure () -> Int) {}', r'@(\S+) \('),
 'Sendable': ('func p3(_ g: @Sendable () -> Void) {}', r'@(\S+) \('),
 'discardableResult': ('@discardableResult func p4() -> Int { 1 }', r'^@(\S+) '),
 'unknown': ('func p5(_ x: Int) { switch x { @unknown default: break } }', r'@(\S+) '),
 'keyPath': ('func p6(_ x: Int, _ k: KeyPath<Int, Int>) { _ = x[keyPath: k] }', r'\[(\S+): '),
 'offset': ('let p7 = [1].enumerated().map(\\.offset)', r'\(/\.(\S+)\)'),
 'element': ('let p8 = [1].enumerated().map { $0.element }', r'\$0\.(\S+) \}'),
 'error': ('func p9() { do {} catch { _ = error } }', r'_ = (\S+) \}'),
 'newValue': ('var p10: Int { get { 0 } set { _ = newValue } }', r'_ = (\S+) \}'),
 'oldValue': ('var p11 = 0 { didSet { _ = oldValue } }', r'_ = (\S+) \}'),
}
names = list(probes)
d = tempfile.mkdtemp()
open(os.path.join(d, 'probe.swift'), 'w', encoding='utf-8').write('\n'.join(probes[n][0] for n in names) + '\n')
subprocess.run([gikh, 'to-yiddish', os.path.join(d, 'probe.swift'), '-o', os.path.join(d, 'o')], capture_output=True)
lines = open(os.path.join(d, 'o', 'probe.gikh'), encoding='utf-8').read().split('\n')
found, missing = {}, []
for n, line in zip(names, lines):
    line = re.sub('[‎‏⁦-⁩؜]', '', line)
    m = re.search(probes[n][1], line)
    word = m.group(1) if m else ''
    if not word or re.search('[A-Za-z]', word): missing.append((n, word))
    else: found[n] = word
def section(key, english, task):
    rows = [n for n in english if n in found]
    if not rows: return ''
    out = key + ':\n'
    for n in rows:
        out += '  - {english: %s, yiddish: %s%s}\n' % (n, found[n], ', task: "%s"' % task if task else '')
    return out
sys.stdout.write(section('attributes', ['escaping', 'autoclosure', 'discardableResult', 'Sendable', 'unknown'], t_attr))
sys.stdout.write(section('builtin-labels', ['keyPath'], t_label))
sys.stdout.write(section('tuple-labels', ['offset', 'element'], t_tuple))
sys.stdout.write(section('implicit-names', ['error', 'newValue', 'oldValue'], ''))
for n, w in missing: sys.stderr.write('no Yiddish name for %s (A→B wrote %r)\n' % (n, w))
