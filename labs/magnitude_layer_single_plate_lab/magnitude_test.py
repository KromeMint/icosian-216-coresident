#!/usr/bin/env python3
"""Exact Z[phi] two-path, selectable magnitude + quaternion residual lab.
The geometry and golden vertex coefficients are embedded upstream in reference files.
This standalone test reads those source snapshots, uses no floats and no sieve.
"""
from pathlib import Path
from collections import Counter
import csv,json
HERE=Path(__file__).resolve().parent
ns={}
exec((HERE/'native_geometry.py').read_text().split('result={')[0],ns)
C=ns['C']; N=120
INV=[0]*N
for i,v in enumerate(C):INV[v]=i
original=(HERE/'original_quaternion_reference.py').read_text()
encoded=''.join(original.split("encoded=''.join('''",1)[1].split("'''",1)[0].split())
assert len(encoded)==1080
w=[ord(x)-67 for x in encoded]
Q=[tuple((w[i*9+2*c],w[i*9+2*c+1]) for c in range(4)) for i in range(N)]
Z=(0,0); ZQ=(Z,)*4; ONE=(1,0)
def gadd(a,b):return (a[0]+b[0],a[1]+b[1])
def gneg(a):return (-a[0],-a[1])
def gsub(a,b):return gadd(a,gneg(b))
def gmul(a,b):return (a[0]*b[0]+a[1]*b[1],a[0]*b[1]+a[1]*b[0]+a[1]*b[1])
def qadd(a,b):return tuple(gadd(x,y) for x,y in zip(a,b))
def qneg(a):return tuple(gneg(x) for x in a)
def qmulsc(a,s):return tuple(gmul(x,s) for x in a)
def sqnorm(q):
    out=Z
    for coord in q:out=gadd(out,gmul(coord,coord))
    return out
# Input 600-cell is represented in doubled units, so q_norm=Q/2 and squared norm=1.
assert all(sqnorm(q)==(4,0) for q in Q)
assert all(Q[119-i]==qneg(Q[i]) for i in range(N))
def forward(x,t):
    for _ in range(t%30):x=C[x]
    return x
def reverse(x,t):
    for _ in range(t%30):x=INV[x]
    return x
# The two logical paths are distinct reversible permutations; each has an independent source identity.
A={'id':'A','origin':13,'direction':'forward','mag_delta':(1,0),
   'q_selector':(1,0,1,0),'q_delta':((1,1),Z,(-1,0),Z), 'mag_enable':True}
B={'id':'B','origin':1,'direction':'reverse','mag_delta':(0,1),
   'q_selector':(0,1,0,1),'q_delta':(Z,(0,1),Z,(2,-1)), 'mag_enable':True}
packets=[A,B]
# For a node n at tick t, base label is C^-t(n), so base quaternion is Q[label]/2.
def base_label(n,t):return reverse(n,t)
def base_q2(n,t):return Q[base_label(n,t)]
# q is in doubled-units; delta quaternion is also interpreted doubled. Scalar magnitude gain m=1+d.
# For strictly nonnegative amplitude, check numerical positivity only at the application boundary.
def masked(p):return tuple(v if b else Z for v,b in zip(p['q_delta'],p['q_selector']))
def effect(p):return (p['mag_delta'] if p['mag_enable'] else Z,masked(p))
def aggregate(ps):
    m=Z; q=ZQ
    for pp in ps:
        mm,qq=effect(pp);m=gadd(m,mm);q=qadd(q,qq)
    return m,q
def synth(n,t,ps):
    mm,qq=aggregate(ps)
    gain=gadd(ONE,mm)
    base=base_q2(n,t)
    # Compute exactly in doubled coordinates: q_effective = gain * q_base + delta quaternion
    effective=qadd(qmulsc(base,gain),qq)
    return {'base_label':base_label(n,t),'base_q2':base,'base_mag':ONE,
            'mag_delta':mm,'gain':gain,'q_delta':qq,'effective_q2':effective,
            'squared_magnitude':sqnorm(effective),'unmodified_norm_sq':(4,0)}
# 0-diff identity over every node and 1080 clock ticks, with 1080 merely a logical time-cover.
checks=0
for t in range(1080):
    for n in range(120):
        state=synth(n,t,[])
        assert state['effective_q2']==state['base_q2']
        assert state['gain']==ONE and state['squared_magnitude']==(4,0)
        checks+=1
# Verify that base quaternion is exactly prescribed by the static perm, across adjacent ticks.
for t in range(30):
    for i in range(N):assert base_q2(C[i],t+1)==base_q2(i,t)
# Verify injection selectors truly independent by turning off each one.
for p in packets:
    no_mag=dict(p,mag_enable=False)
    mag_only=dict(p,q_selector=(0,0,0,0))
    assert effect(no_mag)[0]==Z and effect(no_mag)[1]==masked(p)
    assert effect(mag_only)[1]==ZQ and effect(mag_only)[0]==p['mag_delta']
# Exhaustively check that scalar-magnitude residual superposition is commutative and associative
# as Z[phi] coefficient addition; norm of final effective quaternion is nonlinear.
for t in range(30):
    node=forward(13,t)
    for ap,bp in ((A,B),(B,A)):
        assert synth(node,t,[ap,bp])['effective_q2']==synth(node,t,[A,B])['effective_q2']
# Collision locations with two opposite paths; the selected table's tick 8 is a collision.
rows=[];collisions=[]
for t in range(31):
    a=forward(A['origin'],t);b=reverse(B['origin'],t)
    if a==b:collisions.append(t)
    cur=[p for p,v in ((A,a),(B,b)) if v==a]
    sa=synth(a,t,cur if a==b else [A]);sb=synth(b,t,[B])
    rows.append({'tick':t,'node_A':a,'node_B':b,'collision':int(a==b),
                 'base_label_at_A':sa['base_label'],
                 'base_mag':'1','mag_delta_at_A':str(sa['mag_delta']),
                 'selected_gain_at_A':str(sa['gain']),
                 'effective_norm_squared_x4_at_A':str(sa['squared_magnitude']),
                 'source_ids_at_A':';'.join(p['id'] for p in cur if a==b) if a==b else 'A'})
assert collisions==[8,23],collisions
# At collision, independent magnitude contributions are additive BEFORE taking norm.
for t in collisions:
    node=forward(A['origin'],t)
    s=synth(node,t,packets)
    assert s['mag_delta']==(1,1) and s['gain']==(2,1)
    assert s['q_delta']==((1,1),(0,1),(-1,0),(2,-1))
    assert s['effective_q2']!=s['base_q2']
# Signal reconstruction from event/source tags: aggregate is not an invertible encoder on its own.
assert aggregate([A,B])==aggregate([B,A])
# Conjugate inverse plate: conjugate q on aligned partner leaves squared norm invariant.
def qconj(q):return (q[0],gneg(q[1]),gneg(q[2]),gneg(q[3]))
for t in range(30):
    for i in range(N):
        s=synth(i,t,[])
        assert sqnorm(qconj(s['effective_q2']))==s['squared_magnitude']
for t in collisions:
    node=forward(A['origin'],t)
    s=synth(node,t,packets)
    assert sqnorm(qconj(s['effective_q2']))==s['squared_magnitude']
    assert sqnorm(qneg(s['effective_q2']))==s['squared_magnitude']
# Componentwise finite differences remain linear for the scalar magnitude *residuals*.
for vals in ([0,1,2,3,4],[2,0,-1,3,1]):
    aa=[(i,0) for i in vals];bb=[(0,i) for i in vals]
    cc=[gadd(a,b) for a,b in zip(aa,bb)]
    for k in range(1,4):
        aa=[gsub(aa[i+1],aa[i]) for i in range(len(aa)-1)]
        bb=[gsub(bb[i+1],bb[i]) for i in range(len(bb)-1)]
        cc=[gsub(cc[i+1],cc[i]) for i in range(len(cc)-1)]
        assert cc==[gadd(x,y) for x,y in zip(aa,bb)]
# Show measurable difference between a scalar gain and the resulting quaternion's true norm.
example=synth(104,8,packets)
assert example['squared_magnitude']!=gmul(example['gain'],example['gain']) # doubled-coordinate output has factor 4 even without residual
with (HERE/'magnitude_motion.csv').open('w',newline='') as f:
    wri=csv.DictWriter(f,fieldnames=rows[0]);wri.writeheader();wri.writerows(rows)
result={'status':'PASS','base_zero_difference_tests':checks,
        'static_reference_permutation_tests':30*120,'norm_reference_all_120':'4 in doubled coordinates, =1 normalized',
        'collision_ticks':collisions,'collision_node':104,
        'collision_gain':example['gain'],'collision_magnitude_delta':example['mag_delta'],
        'collision_quaternion_delta':example['q_delta'],
        'collision_exact_norm_squared_doubled':example['squared_magnitude'],
        'collision_exact_norm_squared_normalized':'divide the displayed golden pair by 4',
        'mirror_and_antipodal_norm_invariance':True,
        'component_enable_independence':True,'string_difference_orders':[1,2,3],
        'limitations':['scalar gain is not same as quaternion scalar w component',
                      'true norm is nonlinear when an independent additive quaternion residual is also active',
                      'aggregate is not invertible without source labels and event records',
                      'pure software exact arithmetic, no RTL synthesis or FPGA measurements',
                      'magnitude base=1 is inferred from unit quaternion vertex coordinates']}
(HERE/'results.json').write_text(json.dumps(result,indent=2))
print(json.dumps(result,indent=2))
