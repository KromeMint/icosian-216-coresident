#!/usr/bin/env python3
"""Exact native perm-top injection into one 120-vertex arm versus conjugate inverse mirror.
Payload-only override; original quaternion geometry remains immutable.
"""
import json,csv
from pathlib import Path
P=Path(__file__).parent
m=json.loads((P/'model.json').read_text())
C,B,J,A=[m[k] for k in ('C','M','J','NEG')]; N=len(C)
Bi=[0]*N
for i,j in enumerate(B):Bi[j]=i
assert all(Bi[J[i]]==J[C[i]] for i in range(N))
assert all(A[J[i]]==J[A[i]] for i in range(N))
assert all(J[J[i]]==i for i in range(N))
def tick(state,p):
    dest=[None]*N
    for src,v in enumerate(state):dest[p[src]]=v
    return dest

def run(site,steps=1080,both=False):
    ref=list(range(N)); mirror=[None]*N
    for i in range(N):mirror[J[i]]=i
    idx=site
    out=[]
    for t in range(1,steps+1):
        ref=tick(ref,C); mirror=tick(mirror,Bi)
        if t==1:
            # post-tick destination override in injectable B arm (the RTL semantics)
            mirror[J[site]]=127
            if both:ref[site]=127
        else:idx=C[idx]
        expected_B=[None]*N
        for i,x in enumerate(ref):expected_B[J[i]]=x
        bad=[k for k in range(N) if mirror[k]!=expected_B[k]]
        if both:
            assert not bad,(site,t,bad)
        else:
            assert bad==[J[idx]],(site,t,bad,J[idx])
            assert mirror[J[idx]]==127
            # The antipodal partner, a different node, remains unchanged.
            antipode=A[J[idx]]
            assert antipode!=J[idx] and mirror[antipode]==expected_B[antipode]
        if site==13 and t in [1,2,3,5,10,15,20,29,30,31,60,90,180,360,540,720,1080]:
            out.append(dict(tick=t,reference_location=idx,mirrored_location=J[idx],
                            mirror_antipode=A[J[idx]],different_nodes=len(bad),
                            payload_at_fault=mirror[J[idx]],
                            payload_at_antipode=mirror[A[J[idx]]],
                            clock180=t%180,binary_direction=(t//180)%2,ternary_phase=(t//360)%3))
    return out
n=0
for site in range(120):
    run(site,30,False);run(site,30,True);n+=2*30
rows=run(13,1080,False)
rows_both=run(13,1080,True)
with (P/'fault_trace.csv').open('w',newline='') as f:
    w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
results=dict(source='Native 600-cell, same fixed C and B inverse via J',
    reference_inject_site=13,mirrored_inject_site=J[13],
    injection_value=127,all_sites_checks=n,all_sites_pass=True,
    fault_only_B_1080_checks=1080,fault_only_B_diff_each_step=1,
    both_arms_mirrored_1080_checks=1080,both_arms_diff_each_step=0,
    antipodal_payload_unchanged_1080=True,
    physical_orbit_length=30,clock_labels=1080,
    limitation='Pure overwrite of 7-bit payload; no quaternion multiplication or radiative spread')
(P/'results.json').write_text(json.dumps(results,indent=2))
print(json.dumps(results,indent=2))
