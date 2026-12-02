import re,subprocess,sys
rows=[l.split('|') for l in '''FormStyle|GroupedFormStyle|grouped
FormatStyle|Date.FormatStyle|dateTime
FormatStyle|Date.ISO8601FormatStyle|iso8601
FormatStyle|DateComponents.ISO8601FormatStyle|iso8601
FormatStyle|Decimal.FormatStyle|number
FormatStyle|FloatingPointFormatStyle<Double>|number
FormatStyle|FloatingPointFormatStyle<Float>|number
FormatStyle|IntegerFormatStyle<Int16>|number
FormatStyle|IntegerFormatStyle<Int>|number
FormatStyle|IntegerFormatStyle<UInt8>|number
LabelStyle|IconOnlyLabelStyle|iconOnly
ParseStrategy|Date.ISO8601FormatStyle|iso8601
ParseStrategy|DateComponents.ISO8601FormatStyle|iso8601
PickerStyle|MenuPickerStyle|menu
PickerStyle|SegmentedPickerStyle|segmented
PrimitiveButtonStyle|BorderlessButtonStyle|borderless
PrimitiveButtonStyle|PlainButtonStyle|plain
ShapeStyle|BackgroundStyle|background
ShapeStyle|Color|red
ShapeStyle|Color|white
ShapeStyle|Color|yellow
ShapeStyle|HierarchicalShapeStyle|primary
ShapeStyle|HierarchicalShapeStyle|secondary
ShapeStyle|Material|bar
ShapeStyle|Material|regularMaterial
SymbolEffect|BounceSymbolEffect|bounce
ToggleStyle|SwitchToggleStyle|switch
Transition|OpacityTransition|opacity
Transition|ScaleTransition|scale'''.split('\n')]
assoc={'FormatStyle':['FormatInput','FormatOutput'],'ParseStrategy':['ParseInput','ParseOutput'],'ShapeStyle':['Resolved'],
 'FormStyle':['Body'],'LabelStyle':['Body'],'PrimitiveButtonStyle':['Body'],'ToggleStyle':['Body'],'Transition':['Body'],'PickerStyle':[],'SymbolEffect':[]}
def emit(skip):
    out=['import SwiftUI','import Foundation','import Symbols']
    names={}
    for i,(p,t,e) in enumerate(rows):
        e2='`switch`' if e=='switch' else e
        out.append(f'extension {p} where Self == {t} {{')
        for form in 'APQR':
            n=f'w{i}{form}'
            names[n]=(p,t,e,form)
            if n in skip: continue
            if form=='A': body=f'Self.{e2}'
            elif form=='P': body=f'@_transparent func via<S: {p}>(_ s: S) -> S {{ s }}; let v = via(.{e2}); return v'
            elif form=='R':
                w=', '.join(f'S.{a} == Self.{a}' for a in assoc[p])
                body=f'@_transparent func via<S: {p}>(_ s: S) -> S' + (f' where {w}' if w else '') + f' {{ s }}; let v = via(.{e2}); return v'
            else:
                w=', '.join(f'S.{a} == T.{a}' for a in assoc[p])
                body=f'@_transparent func via<S: {p}, T: {p}>(_ s: S, _: T.Type) -> S' + (f' where {w}' if w else '') + f' {{ s }}; let v = via(.{e2}, Self.self); return v'
            out.append(f'    public static var {n}: {t} {{ @_transparent get {{ {body} }} }}')
        out.append('}')
    open('bulk.swift','w').write('\n'.join(out)+'\n')
    return names
sdk=subprocess.run(['xcrun','--show-sdk-path'],capture_output=True,text=True).stdout.strip()
F=['-sdk',sdk,'-target','arm64-apple-macosx27.0','-swift-version','6','-parse-as-library','-module-name','Bulk']
names=emit(set())
r=subprocess.run(['swiftc']+F+['-typecheck','bulk.swift'],capture_output=True,text=True)
bad={}
src=open('bulk.swift').read().split('\n')
for m in re.finditer(r'bulk\.swift:(\d+):\d+: error: (.*)', r.stderr):
    n=re.search(r'static var (w\d+[APQR])', src[int(m.group(1))-1]).group(1)
    bad.setdefault(n,m.group(2))
emit(set(bad))
r=subprocess.run(['swiftc']+F+['-emit-sil','bulk.swift','-o','bulk.sil'],capture_output=True,text=True)
print(r.stderr[:2000])
sil=open('bulk.sil').read()
res={}
for part in sil.split('\n\n'):
    m=re.match(r'// static (\S+)\.(w\d+[APQR])\.getter', part)
    if not m: continue
    refs=[l.split('function_ref ')[1] for l in part.split('\n') if '// function_ref' in l]
    res[m.group(2)]=refs
for i,(p,t,e) in enumerate(rows):
    def s(f):
        n=f'w{i}{f}'
        return 'ERROR: '+bad[n][:60] if n in bad else '; '.join(res.get(n,['<no ref>']))
    print(f'{p} == {t} .{e}\n   Self.E : {s("A")}\n   plain  : {s("P")}\n   assoc  : {s("Q")}\n   assocSelf: {s("R")}')
