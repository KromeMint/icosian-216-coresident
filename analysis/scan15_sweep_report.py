#!/usr/bin/env python3
"""scan15_sweep_report.py -- one table over every scan15 capture.

⚑ THE KEY COLUMN IS `s`. The state is (q, s) meaning q/2^s. Per tick golden_qmul adds 2 to s
  (two multiplies, each literal carrying sp=1) and golden_norm_full decrements it once per
  normalize step that fires. Init s=1, 15 scans:
        s_final = 1 + 30 - (normalize steps that fired)
  so   steps_fired = 31 - s_final.
  s=31 => the cascade fired ZERO times. s in {0,1} => it kept up.
⛔ A frequency that passes the VALUE check must also show s back near {0,1}. Reporting s for
  every point is what makes a 'pass' interpretable instead of lucky.
"""
import os, glob, sys
from collections import Counter
TOK=open(os.path.expanduser('~/icosian-lattice-computer/sim/generated/machine_init.hex')).read().split()
s16=lambda v: v-65536 if v>=32768 else v
M=[s16(int(t,16)) for t in TOK]
V=[[(M[i*9+2*c],M[i*9+2*c+1]) for c in range(4)] for i in range(120)]
def hw(q):
    f=[x for ab in q for x in ab]
    if all(x%2==0 for x in f): q=[(a//2,b//2) for a,b in q]
    v=0
    for k,x in enumerate([x for ab in q for x in ab]): v|=(x&0xFFFF)<<(16*k)
    return f"{v:032x}"
exp=[hw([(-a,-b) for a,b in V[i]]) for i in range(120)]
es=set(exp); pos={x:i for i,x in enumerate(exp)}
pats = sys.argv[1:] or ['reports/v02/scan15_*MHz_*.csv']
files=[]
for p in pats: files += glob.glob(p)
rows=[]
for f in sorted(set(files)):
    base=os.path.basename(f)
    try: mhz=int([t for t in base.split('_') if t.endswith('MHz')][0][:-3])
    except Exception: continue
    L=open(f).read().splitlines()
    if len(L)<3: continue
    h=L[0].split(',')
    iq=next(i for i,x in enumerate(h) if x.startswith('rd_q'))
    isn=next((i for i,x in enumerate(h) if x.startswith('rd_s')), None)
    data=[l.split(',') for l in L[2:] if l.strip()]
    cap=[r[iq] for r in data]
    sv=[int(r[isn],16) for r in data] if isn is not None else []
    cs=set(cap); oos=len(cs-es); miss=len(es-cs)
    if oos or miss:
        verdict='FAIL'; order='-'
    else:
        idx=[pos[x] for x in cap]; d=[(idx[i+1]-idx[i])%120 for i in range(len(idx)-1)]
        bad=sum(1 for x in d if x!=1)
        verdict='PASS' if bad==0 else f'FAIL-ORDER({bad})'; order=f"{len(d)-bad}/{len(d)}"
    sc=Counter(sv)
    smode=sc.most_common(1)[0][0] if sc else None
    steps=(31-smode) if smode is not None else None
    rows.append((mhz,verdict,len(cs),oos,miss,order,smode,steps,dict(sorted(sc.items())[:6])))
print(f"{'MHz':>5} {'verdict':>14} {'dist':>5} {'oos':>5} {'miss':>5} {'order':>11} "
      f"{'s(mode)':>8} {'norm steps':>11}")
for r in sorted(rows, key=lambda x: x[0]):
    print(f"{r[0]:>5} {r[1]:>14} {r[2]:>5} {r[3]:>5} {r[4]:>5} {r[5]:>11} {str(r[6]):>8} {str(r[7]):>11}")
print(f"\ns distribution per point (first 6 values):")
for r in sorted(rows, key=lambda x: x[0]): print(f"  {r[0]:>5} MHz : {r[8]}")
P=[r[0] for r in rows if r[1]=='PASS']; F=[r[0] for r in rows if r[1].startswith('FAIL')]
print(f"\nPASS at: {sorted(P)}")
print(f"FAIL at: {sorted(F)}")
if P and F:
    mono = max(P) < min(F)
    print(f"\nMONOTONIC? highest PASS {max(P)} vs lowest FAIL {min(F)}  -> "
          f"{'consistent with a single boundary' if mono else 'NOT MONOTONIC -- OPERABLE BANDS EXIST'}")
    if not mono:
        print(f"  ⇒ a PASS above a FAIL means 'fmax' is the wrong concept here.")
