import json,os,sys
root=sys.argv[1]
def load(v):
    syms={}
    d=os.path.join(root,v)
    for m in sorted(os.listdir(d)):
        for f in sorted(os.listdir(os.path.join(d,m))):
            if not f.endswith('.symbols.json'): continue
            g=json.load(open(os.path.join(d,m,f)))
            for s in g['symbols']:
                usr=s['identifier']['precise']
                decl=''.join(x['spelling'] for x in s.get('declarationFragments',[]))
                av=json.dumps(s.get('availability',[]),sort_keys=True)
                gen=json.dumps(s.get('swiftGenerics',{}),sort_keys=True)
                syms[(f[:-13],usr)]=dict(path='.'.join(s['pathComponents']),kind=s['kind']['identifier'],decl=decl,av=av,gen=gen,
                    sig=json.dumps(s.get('functionSignature',{}),sort_keys=True), ext=json.dumps(s.get('swiftExtension',{}),sort_keys=True))
    return syms
a=load('27.2'); b=load('27.3')
print('symbols',len(a),len(b))
rem=sorted(set(a)-set(b)); add=sorted(set(b)-set(a))
print('removed',len(rem)); print('added',len(add))
out=open(sys.argv[2],'w')
for k in rem: out.write('REMOVED\t%s\t%s\t%s\t%s\n'%(k[0],a[k]['kind'],a[k]['path'],a[k]['decl']))
for k in add: out.write('ADDED\t%s\t%s\t%s\t%s\n'%(k[0],b[k]['kind'],b[k]['path'],b[k]['decl']))
ch=0
for k in sorted(set(a)&set(b)):
    for fld in ('decl','av','gen','sig','ext','kind','path'):
        if a[k][fld]!=b[k][fld]:
            ch+=1; out.write('CHANGED:%s\t%s\t%s\t%s\n\t27.2: %s\n\t27.3: %s\n'%(fld,k[0],a[k]['kind'],a[k]['path'],a[k][fld],b[k][fld]))
print('changed fields',ch)
