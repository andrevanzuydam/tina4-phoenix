import sys,re
def parse(p):
    blocks=[];cur=None
    for line in open(p,errors='replace'):
        line=re.sub(r' in file \S+$','',line.rstrip('\n'))
        if line.startswith('select count(*)'):
            cur=[line,[]];blocks.append(cur)
        elif cur and line.strip():
            cur[1].append(line.strip())
    return [(s,' | '.join(r)) for s,r in blocks]
m=parse(sys.argv[1]); f=parse(sys.argv[2])
assert len(m)==len(f), (len(m),len(f))
def pairs(b):
    d={}
    for i in range(0,len(b),2):
        d[b[i][0]]=(b[i][1],b[i+1][1])
    return d
pm=pairs(m); pf=pairs(f)
mw=[k for k,(i,n) in pm.items() if i!=n]; fw=[k for k,(i,n) in pf.items() if i!=n]
print('statements',len(pm),'master wrong',len(mw),'fix wrong',len(fw))
reg=[k for k in fw if k not in mw]
print('fix wrong where master right:',len(reg))
for k in reg: print('  REG',k,'master',pm[k],'fix',pf[k])
diffnat=[k for k in pm if pm[k][1]!=pf[k][1]]
print('natural differs between builds',len(diffnat))
for k in diffnat[:20]: print('  NAT',k,pm[k],pf[k])
both=[k for k in fw if k in mw]
print('wrong on both',len(both))
for k in both: print('  BOTH',k,'master',pm[k],'fix',pf[k])
fixed=[k for k in mw if k not in fw]
print('fixed',len(fixed))
for k in fixed: print('  FIXED',k,'master',pm[k],'fix',pf[k])
