#!/usr/bin/env python3
"""gen_fatnode.py -- emit arch/rtl/fatnode_plate.sv with the REAL permutation.

⛔ WHY THIS EXISTS: I hand-typed a PERM table into fatnode_plate.sv and it was
   INVENTED -- one entry was 121, outside 0..119. A hardcoded table in RTL is the
   M09 defect waiting to happen: the file says GENERATED and nothing checks it.
   This generator derives PERM and LOOPOF from the CO's machine_init.hex + the RTL's
   g5/g6, asserts the bijection, and refuses to emit if it fails.
"""
import os, sys, collections
AUDIT = os.path.expanduser("~/Desktop/coresident_audit")
src = open(os.path.join(AUDIT, "regenerate_codebook.py")).read().split("def main()")[0]
ns = {"__file__": os.path.join(AUDIT, "regenerate_codebook.py"), "__name__": "regen"}
exec(compile(src, "regen", "exec"), ns)
V = [ns["q_from_limbs"](r) for r in ns["load_machine_init"](os.path.join(AUDIT, "machine_init.hex"))]
idx = {ns["fingerprint"](v): i for i, v in enumerate(V)}
qmul, G5, G6, fp = ns["qmul"], ns["G5"], ns["G6"], ns["fingerprint"]
C = [idx[fp(qmul(qmul(G5, v), G6))] for v in V]
N = len(C)

# ⛔ THE GATE
assert N == 120, f"expected 120 vertices, got {N}"
assert sorted(C) == list(range(N)), "C IS NOT A BIJECTION -- refusing to emit"

# PULL map: ns[d] = store[src] where src is C^-1(d)
Cinv = [0] * N
for s, d in enumerate(C):
    Cinv[d] = s

seen = [False] * N
loopof = [None] * N
nloop = 0
for s in range(N):
    if seen[s]:
        continue
    x = s
    while not seen[x]:
        seen[x] = True
        loopof[x] = nloop
        x = C[x]
    nloop += 1
sizes = collections.Counter(loopof)
assert all(v is not None for v in loopof), "unassigned loop"
print(f"  bijection PASS   loops {nloop}   sizes {dict(sorted(collections.Counter(sizes.values()).items()))}")
loopmembers = {L: [k for k in range(N) if loopof[k] == L] for L in range(nloop)}
assert all(len(v) == N // nloop for v in loopmembers.values()), "loops are not equal length"
LL = N // nloop
print(f"  every loop has {LL} members   PASS")

def fmt(tab, per=16):
    out = []
    for i in range(0, len(tab), per):
        out.append("    " + ", ".join(f"{x:>3}" for x in tab[i:i+per]))
    return ",\n".join(out)

# LOOPMEM: the ordered member list of each loop, flattened. The loops INTERLEAVE.
loopmem = []
for L in range(nloop):
    x = loopmembers[L][0]
    seq = [x]
    y = C[x]
    while y != x:
        seq.append(y); y = C[y]
    assert sorted(seq) == sorted(loopmembers[L]), "loop walk != loop members"
    loopmem += seq
assert sorted(loopmem) == list(range(N)), "LOOPMEM is not a permutation of 0..119"
print(f"  LOOPMEM PASS: {nloop} loops walked, flattened, covers 0..{N-1} exactly once")

tpl = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "fatnode_plate.sv.in")).read()
txt = (tpl.replace("@PERM@", fmt(Cinv))
          .replace("@LOOPOF@", fmt(loopof))
          .replace("@LOOPMEM@", fmt(loopmem))
          .replace("@NLOOP@", str(nloop))
          .replace("@LOOPLEN@", str(LL)))
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "rtl", "fatnode_plate.sv")
open(out, "w").write(txt)
print(f"  wrote {out} ({len(txt)} B)   NLOOP={nloop} LOOPLEN={LL}")

# ---------------------------------------------------------------- the WAVE variant
# GRPOF[k] = k's position within its own loop -> its phase group.
# IDXOF[k] = k's index within that phase group's bank.
grpof=[None]*N; idxof=[None]*N
for L in range(nloop):
    x=loopmembers[L][0]; seq=[x]; y=C[x]
    while y!=x: seq.append(y); y=C[y]
    for pos,slot in enumerate(seq): grpof[slot]=pos
assert all(g is not None for g in grpof)
cnt=collections.Counter(grpof)
assert len(set(cnt.values()))==1, f"phase groups uneven: {dict(cnt)}"
PERGRP=list(cnt.values())[0]
fill=collections.defaultdict(int)
for k in range(N):
    idxof[k]=fill[grpof[k]]; fill[grpof[k]]+=1
assert all(i is not None for i in idxof)
# the gate that matters: each (group, idx) pair used exactly once
pairs=[(grpof[k],idxof[k]) for k in range(N)]
assert len(set(pairs))==N, "group/index collision -- refusing to emit"
print(f"  WAVE: {len(cnt)} phase groups x {PERGRP} slots = {len(cnt)*PERGRP} == {N}  PASS")
print(f"        one write per bank per cycle -> LUTRAM is legal")
wt=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"fatnode_wave.sv.in")).read()
wtxt=(wt.replace("@PERM@",fmt(Cinv)).replace("@GRPOF@",fmt(grpof))
        .replace("@IDXOF@",fmt(idxof)).replace("@LOOPMEM@",fmt(loopmem))
        .replace("@NLOOP@",str(nloop)).replace("@LOOPLEN@",str(LL)))
wout=os.path.join(os.path.dirname(os.path.abspath(__file__)),"rtl","fatnode_wave.sv")
open(wout,"w").write(wtxt)
print(f"  wrote {wout} ({len(wtxt)} B)  NSTEP={len(cnt)} PERGRP={PERGRP}")
