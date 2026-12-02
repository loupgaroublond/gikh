import sys, re, collections
def parse(path):
    out = collections.OrderedDict(); key=None
    for l in open(path, encoding='utf-8'):
        l=l.rstrip('\n')
        m=re.match(r'^(\S+):(\d+): differs$', l)
        if m: key=(m.group(1),int(m.group(2))); out[key]=([],[]); continue
        if key and l.startswith('    Mode A only: '): out[key][0].append(l[17:])
        elif key and l.startswith('    Mode C only: '): out[key][1].append(l[17:])
    return out
def mask_opaque(s):
    # replace <<opaque return type of ...>>.N with <<OPQ>>
    res=[];i=0
    while True:
        j=s.find('<<opaque return type of ',i)
        if j<0: res.append(s[i:]); break
        res.append(s[i:j]); depth=0;k=j
        while k<len(s):
            if s.startswith('<<',k): depth+=1;k+=2
            elif s.startswith('>>',k):
                depth-=1;k+=2
                if depth==0: break
            else:k+=1
        m=re.match(r'\.\d+',s[k:])
        if m:k+=m.end()
        res.append('<<OPQ>>'); i=k
    return ''.join(res)
def classify_pairs(oa, oc):
    """returns list of (class, a, c) and removes matched"""
    res=[]
    oa=list(oa); oc=list(oc)
    def pair(cls, fa, fc=None, rel=None):
        nonlocal oa, oc
        for a in list(oa):
            for c in list(oc):
                if rel(a,c):
                    res.append((cls,a,c)); oa.remove(a); oc.remove(c); break
    pair('opaque-name', None, None, lambda a,c: a!=c and '<<opaque' in a and mask_opaque(a)==mask_opaque(c))
    pair('backdeploy-thunk', None,None, lambda a,c: c=='back deployment thunk for '+a)
    pair('env-extension', None,None, lambda a,c: a.startswith('SwiftUI.EnvironmentValues.') and c=='(extension):'+a)
    def shapestyle(a,c):
        m=re.match(r'static \(extension\):SwiftUI\.ShapeStyle< where A == ([\w.]+)>\.(\w+)\.getter : ([\w.]+)$',a)
        return bool(m) and c=='static %s.%s.getter : %s'%(m.group(1),m.group(2),m.group(3))
    pair('shapestyle-static', None,None, shapestyle)
    def single(cls, side, pred):
        lst = oa if side=='A' else oc
        for x in list(lst):
            if pred(x): res.append((cls, x if side=='A' else None, x if side=='C' else None)); lst.remove(x)
    single('array-alloc','C',lambda x: x.startswith('Swift._allocateUninitializedArray') or x.startswith('Swift._finalizeUninitializedArray'))
    single('string-literal-init','C',lambda x: x.startswith('Swift.String.init(_builtinStringLiteral'))
    single('default-arg-static-getter','C',lambda x: re.match(r'static [\w.]+\.(center|automatic|userInitiated|defaultDigits|\w+)\.getter : ',x) is not None and '(extension)' not in x)
    for a in oa: res.append(('UNCLASSIFIED',a,None))
    for c in oc: res.append(('UNCLASSIFIED',None,c))
    return res
if __name__=='__main__':
    d=parse(sys.argv[1]); W=int(sys.argv[2]) if len(sys.argv)>2 else 230
    linecls=collections.Counter(); refcls=collections.Counter()
    for key,(oa,oc) in d.items():
        r=classify_pairs(oa,oc)
        cs=sorted(set(x[0] for x in r))
        linecls['+'.join(cs)]+=1
        for x in r: refcls[x[0]]+=1
        if 'UNCLASSIFIED' in cs or '-v' in sys.argv:
            print('%s:%d  [%s]'%(key[0],key[1],'+'.join(cs)))
            for cls,a,c in r:
                if cls=='UNCLASSIFIED' or '-v' in sys.argv:
                    print('   %s A: %s'%(cls,(a or '-')[:W])); print('   %s C: %s'%(' '*len(cls),(c or '-')[:W]))
    print('lines by class-set:'); [print('  %3d %s'%(n,k)) for k,n in sorted(linecls.items(), key=lambda x:-x[1])]
    print('refs by class:'); [print('  %3d %s'%(n,k)) for k,n in sorted(refcls.items(), key=lambda x:-x[1])]
    print('total lines',len(d))
