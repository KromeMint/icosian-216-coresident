#!/usr/bin/env python3
"""manip_console -- the manipulation terminal for the icosian engine.

Drives the EXACT command set that the VIO probes will carry, against the
model today, so the FPGA step is a wiring job and not a redesign.

  inject <plate> <slot> <val>   one port, NO address decode on the fabric side
  lag <k>                       select WHICH node of the orbit you read at
  step [n] / run [n]            advance the tick
  read                          n_cert, n_active, phase, the three fixed taps
  field                         where the imbalance is readable right now
  orbit                         the live injection's orbit, family and reach
  bench                         first-arrival benchmark for all four families
  probemap                      the VIO probe assignment, for bring-up
  reset / quit

NOT a simulator of the RTL. It is the same permutation the RTL is generated
from (plate1/cell216_model.json), so commands and verdicts transfer; cycle
counts here are TICKS, not clocks.
"""
import json, sys, os, statistics as st
from collections import Counter

MODEL = os.path.expanduser("~/icosian-lattice-computer/plate1/cell216_model.json")

class Engine:
    def __init__(self, path=MODEL):
        m = json.load(open(path))
        self.P = m['perm']; self.dims = m['dims']; self.NP = m['plates']
        self.N = len(self.P)
        self.Pi = [0]*self.N
        for i,d in enumerate(self.P): self.Pi[d] = i
        self.reset()
        self._orbits = None
    def reset(self):
        self.ref = list(range(self.N))
        self.cur = list(range(self.N))
        self.phase = 0; self.lag = 1; self.inj = None; self.sticky = False
    def dec(self, n):
        s = n % 120; r = n//120; p = r % 6; r //= 6; c = r % 6; b = r//6
        return b,c,p,s
    def node(self, plate, slot):
        return plate*120 + slot
    def tick(self, s):
        n = [0]*self.N
        for i in range(self.N): n[self.P[i]] = s[i]
        return n
    def step(self, k=1):
        for _ in range(k):
            self.ref = self.tick(self.ref); self.cur = self.tick(self.cur)
            self.phase = (self.phase+1) % 30
            if self.residual_nodes(): self.sticky = True
    def inject(self, plate, slot, val):
        n = self.node(plate, slot)
        if not (0 <= n < self.N): raise ValueError(f"node {n} out of range")
        self.cur[n] = val; self.inj = n; self.sticky = True
    def back(self, n, k):
        for _ in range(k): n = self.Pi[n]
        return n
    def residual_nodes(self):
        k = self.lag
        out = []
        for n in range(self.N):
            b = self.back(n,k)
            if (self.cur[n]-self.cur[b]) != (self.ref[n]-self.ref[b]): out.append(n)
        return out
    def value_nodes(self):
        return [n for n in range(self.N) if self.cur[n] != self.ref[n]]
    def orbit_of(self, n):
        o=[n]; x=self.P[n]
        while x != n: o.append(x); x = self.P[x]
        return o
    def family(self, o):
        b=len({self.dec(n)[0] for n in o}); c=len({self.dec(n)[1] for n in o}); p=len({self.dec(n)[2] for n in o})
        return (b,c,p)
    def orbits(self):
        if self._orbits: return self._orbits
        seen=[False]*self.N; out=[]
        for i in range(self.N):
            if seen[i]: continue
            o=[]; x=i
            while not seen[x]: seen[x]=True; o.append(x); x=self.P[x]
            out.append(o)
        self._orbits=out; return out

FAM = {(6,6,6):"ALL (spans the machine)", (6,1,1):"BLOCK-global, plate-local",
       (1,6,6):"36-PLATE object", (1,1,1):"PRIVATE (one plate)"}

PROBES = """VIO PROBE MAP -- manip216_top
  OUT (host -> fabric)                IN (fabric -> host)
    0  DUMMY  (index-0 width bug)       0  DUMMY  (same bug, both directions)
    1  lag7       [6:0]                 1  n_cert      [7:0]
    2  inj_en                           2  n_active    [7:0]
    3  inj_plate  [7:0]                 3  phase       [7:0]
    4  inj_slot   [6:0]                 4  tap0        [6:0]
    5  inj_val    [6:0]                 5  tap1        [6:0]
    6  run                              6  tap2        [6:0]
    7  arst                             7  sticky_dirty
  * index 0 is a DUMMY in both directions: the Xilinx VIO index-0 width bug
    synthesized a 4-bit probe_out0 as 1-bit. Every real signal sits at >= 1.
  * lag is 7 bits though only 0..29 are used -- same first-probe truncation."""

def main():
    e = Engine()
    print(f"manip_console -- {e.N} nodes, {e.NP} plates, dims {e.dims}")
    print("  'help' for commands\n")
    while True:
        try: line = input(f"[t={e.phase:02d} lag={e.lag:02d}] ").strip()
        except EOFError: break
        if not line: continue
        a = line.split(); c = a[0].lower()
        try:
            if c in ("quit","exit","q"): break
            elif c == "help": print(__doc__)
            elif c == "probemap": print(PROBES)
            elif c == "reset": e.reset(); print("  reset")
            elif c == "lag": e.lag = int(a[1]) % 30; print(f"  lag = {e.lag}")
            elif c == "inject":
                e.inject(int(a[1]), int(a[2]), int(a[3]))
                print(f"  injected {a[3]} at plate {a[1]} slot {a[2]} (node {e.inj})")
            elif c in ("step","run"):
                k = int(a[1]) if len(a)>1 else 1
                e.step(k); print(f"  advanced {k} tick(s) -> t={e.phase}")
            elif c == "read":
                rn = e.residual_nodes(); vn = e.value_nodes()
                print(f"  n_active (residual slots) : {len(rn)}")
                print(f"  value-differing nodes     : {len(vn)}  {vn[:6]}")
                print(f"  phase={e.phase}  lag={e.lag}  sticky_dirty={int(e.sticky)}")
                print(f"  tap0(node 0)={e.cur[0]}  tap1(node 45)={e.cur[45]}  tap2(node 119)={e.cur[119]}")
            elif c == "field":
                rn = e.residual_nodes()
                print(f"  imbalance readable at {len(rn)} node(s) at lag {e.lag}:")
                for n in rn[:12]:
                    b,cc,p,s = e.dec(n); print(f"    node {n:6d} = blk {b} cell {cc} plate {p} slot {s:3d}")
                if len(rn)>12: print(f"    ... and {len(rn)-12} more")
            elif c == "orbit":
                if e.inj is None: print("  no injection"); continue
                o = e.orbit_of(e.inj); f = e.family(o)
                print(f"  injection node {e.inj} -> orbit length {len(o)}")
                print(f"  family (blocks,cells,plates) = {f}  [{FAM.get(f,'?')}]")
                print(f"  readable at {len(o)} nodes total, one per lag 0..{len(o)-1}")
            elif c == "bench":
                orbs = e.orbits(); fam = {}
                for o in orbs: fam.setdefault(e.family(o), []).append(o)
                print(f"  {len(orbs)} orbits, lengths {sorted(set(len(o) for o in orbs))}")
                print(f"  {'family':28s} {'orbits':>6s} {'t:plates':>9s} {'t:cells':>8s} {'t:blocks':>9s}")
                for k in [(6,6,6),(6,1,1),(1,6,6),(1,1,1)]:
                    if k not in fam: continue
                    def arr(o):
                        b0,c0,p0,_ = e.dec(o[0]); sp={p0}; sc={c0}; sb={b0}; tp=tc=tb=None
                        for t,n in enumerate(o[1:],1):
                            b,cc,p,_ = e.dec(n); sp.add(p); sc.add(cc); sb.add(b)
                            if tp is None and len(sp)==k[2]: tp=t
                            if tc is None and len(sc)==k[1]: tc=t
                            if tb is None and len(sb)==k[0]: tb=t
                        return tp,tc,tb
                    rs=[arr(o) for o in fam[k][:40]]
                    md=lambda i:(f"{st.median([r[i] for r in rs if r[i] is not None]):.0f}"
                                 if any(r[i] is not None for r in rs) else "-")
                    print(f"  {FAM[k]:28s} {len(fam[k]):6d} {md(0):>9s} {md(1):>8s} {md(2):>9s}")
            else: print(f"  ? {c}")
        except Exception as ex:
            print(f"  ERROR {type(ex).__name__}: {ex}")

if __name__ == "__main__": main()
