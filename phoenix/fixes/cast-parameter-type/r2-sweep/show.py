import sys,re
path, pats = sys.argv[1], sys.argv[2:]
cur=None; buf=[]
def flush():
    if cur and any(p in cur for p in pats):
        ins=[l for l in buf if re.match(r'^\d\d: sqltype',l) or 'Statement failed' in l or l.startswith('-') or 'OUTPUT' in l]
        print(cur); [print('   ',l) for l in ins]
for l in open(path):
    l=l.rstrip('\n')
    if re.match(r'^(select|insert|update|merge)',l):
        flush(); cur=l; buf=[]
    else: buf.append(l)
flush()
