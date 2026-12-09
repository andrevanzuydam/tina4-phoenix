# robust per-statement compare: keys are the one-line statements of the .sql file
import sys, re
sql, m, f = sys.argv[1:4]
stm = [l.rstrip('\n') for l in open(sql) if re.match(r'(select|insert|update|merge|execute block)', l, re.I)]
def chunks(p):
    lines = [l.rstrip('\n') for l in open(p, errors='replace')]
    out, cur = {}, None
    for l in lines:
        if l in stm: cur = l; out[cur] = []; continue
        if cur and not l.startswith('After line') and not l.startswith('At line') and l.strip(): out[cur].append(l)
    return out
M, F = chunks(m), chunks(f)
cnt = {'same':0,'fixed':0,'both-same':0,'both-diff':0,'CHANGED':0}
prep = 0
for s in stm:
    a, b = M.get(s, ['<missing>']), F.get(s, ['<missing>'])
    mf = any('Statement failed' in x for x in a); ff = any('Statement failed' in x for x in b)
    if not mf: prep += 1
    if a == b: k = 'both-same' if mf else 'same'
    elif mf and not ff: k = 'fixed'
    elif mf and ff: k = 'both-diff'
    else: k = 'CHANGED'
    cnt[k] += 1
    if k in ('CHANGED', 'both-diff'): print(k, s)
print(len(stm), 'statements; prepare/run on master:', prep, cnt)
