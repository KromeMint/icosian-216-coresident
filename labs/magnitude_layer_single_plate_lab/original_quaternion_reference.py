import json,csv,sys
from collections import Counter,defaultdict
from pathlib import Path
from clean_plate_lab import C,R6,L5,I,power,orbit_table
R=Path(__file__).resolve().parent
encoded=''.join('''ACCCCCCCDCBBCDBCCDCBBCBDCCDCBDBCCBCDCBDBCCDCDCBCCBCDBDCBCCBCBDDCBCCDCDBDCBCCDCBDDCBBDCCBCD
CBBDCCDCDCBDCDBCCDCBDCBDCCDBCCBCCDBDBCCBCCBDDBCBCBCBCDBCBCBCDCDBCBCDCBCDBCBCDCDCDBCDBCBCCD
BCDBCDCCDBCCCDBCBDBCCCDBCDDBCCCBDCBDBCCCBDCDDBCBDCBCCDBCBDCDCCDBCDCBCBCDBCDCBCDCDBCDCDCBCD
BCDCDCDCDBCCDCCDBDBCCDCCBDDDBCBBCCCDDBCBDCCCDDBBCCCCBDDBBCCCCDDDBCCCBBCDDBCCCBDCDDBCCCDBCD
DBCCCDDCDDBDCCCCBDDBDCCCCDDDBCDBCCCDDBCDDCCCDCCACCCCCDCCCBDBBCDCCCBDBDCDCCCBBDBCDCCCBBDDCD
CCBCCBDBDCCBCCBBDDCCBCCDDBDCCBCCDBDDCCDBBCCBDCCDBBCCDDCCDBDCCBDCCDBDCCDDCCCCACCCDCCCCCCACD
CCCCCCECDCCCCECCCDCCBDBCCBDCCBDBCCDDCCBDDCCBDCCBDDCCDDCCDCCBDBDCCDCCBBDDCCDCCDDBDCCDCCDBDD
CCCDDBBCDCCCDDBDCDCCCDBDBCDCCCDBDDCDCCECCCCCDBDCBBCCCDBDCBDCCCDBDBCCCCBDBDBCCCCDDBDCCCBBCD
BDCCCBDCDBDCCCDBCDBDCCCDDCDBDDCCCCBDBDDCCCCDDBDCDBCCCDBDCDDCCCDDCCBCCDBDDCCBCCBDDDCBCBCBCD
DCBCBCDCDDCBCDCBCDDCBCDCDCDDCDBCBCCDDCDBCDCCDDCCCDBCBDDCCCDBCDDDCCCBDCBDDCCCBDCDDDCBDCBCCD
DCBDCDCCDDCDCBCBCDDCDCBCDCDDCDCDCBCDDCDCDCDCDDCCDCCDBDDCCDCCBDDCDBCDBCCDCDBCBDCCDCDDBCCBCD
CDDBCCDCDCDCCBCDBDCDCCBCBDDCDCCDCDBDCDCCDCBDDCDBDCCBCDCDBDCCDCDCDDCDBCCDCDDCBDCCDECCCCCCCD'''.split())
assert len(encoded)==1080,len(encoded)
w=[ord(x)-67 for x in encoded]
Q=[tuple((w[i*9+2*c],w[i*9+2*c+1]) for c in range(4)) for i in I]
zero=(0,0)
def gadd(x,y):return(x[0]+y[0],x[1]+y[1])
def gneg(x):return(-x[0],-x[1])
def gmul(x,y):return (x[0]*y[0]+x[1]*y[1],x[0]*y[1]+x[1]*y[0]+x[1]*y[1])
def qadd(x,y):return tuple(gadd(a,b) for a,b in zip(x,y))
def qneg(x):return tuple(gneg(a) for a in x)
def qscale(x,k):return tuple((a*k,b*k) for a,b in x)
def qconj(x):return (x[0],*map(gneg,x[1:]))
def qmul(p,q):
 w,x,y,z=p; a,b,c,d=q
 return (gadd(gadd(gmul(w,a),gneg(gmul(x,b))),gadd(gneg(gmul(y,c)),gneg(gmul(z,d)))),
  gadd(gadd(gmul(w,b),gmul(x,a)),gadd(gmul(y,d),gneg(gmul(z,c)))),
  gadd(gadd(gmul(w,c),gneg(gmul(x,d))),gadd(gmul(y,a),gmul(z,b))),
  gadd(gadd(gmul(w,d),gmul(x,c)),gadd(gneg(gmul(y,b)),gmul(z,a))))
def qdiff(seq):return [qadd(seq[i+1],qneg(seq[i])) for i in range(len(seq)-1)]
def qnorm4(q):return qmul(qconj(q),q)
def kq(q):return tuple(v for coord in q for v in coord)
assert len(set(map(kq,Q)))==120
norms=Counter(map(kq,map(qnorm4,Q)))
print('NORM DIGEST',norms)
assert norms=={(4,0,0,0,0,0,0,0):120}
# Relative product is /4 in normalised unit coordinates, keep integer numerator
rel=lambda i,j:qmul(qconj(Q[i]),Q[j])
assert all(rel(i,i)==((4,0),zero,zero,zero) for i in I)
N=power(C,15)
assert all(Q[N[i]]==qneg(Q[i]) for i in I)
# Test H3 triadic sum, finite diff recurrence, relative group structure
T=power(R6,2)
triad=sum(qadd(qadd(Q[i],Q[T[i]]),Q[T[T[i]]])==((0,0),)*4 for i in I)
print('TRIAD ZERO',triad)
# difference equation delta² +3delta +3q ==0
rec=0
for i in I:
 seq=[Q[i],Q[T[i]],Q[T[T[i]]]]
 d1=qdiff(seq);d2=qdiff(d1)
 if qadd(qadd(d2[0],qscale(d1[0],3)),qscale(seq[0],3))==((0,0),)*4:rec+=1
print('DIFF IDENTITY',rec)
assert triad==rec==120
# compare all node pairs: classify by orbit IDs, native phase difference and H3-only cosets.
orbits=orbit_table(C);A={i:(oid,p) for oid,o in enumerate(orbits) for p,i in enumerate(o)}
relative_by_key=defaultdict(set);rel_by_ternary=defaultdict(set);relative_by_full=defaultdict(set)
for i in I:
 for j in I:
  oi,pi=A[i];oj,pj=A[j]; key=kq(rel(i,j))
  relative_by_key[(oi,oj,(pj-pi)%30)].add(key)
  rel_by_ternary[((pj//10-pi//10)%3)].add(key)
  relative_by_full[(oi,oj,pi,pj)].add(key)
print('relative group counts by phase difference distribution',Counter(map(len,relative_by_key.values())))
print('relative ternary possible', {k:len(v) for k,v in rel_by_ternary.items()})
# Is relative quaternion preserved if tick both endpoints? Quaternion C action conjugates relative result by fixed right g6, so generally NO.
sameC=sum(rel(C[i],C[j])==rel(i,j) for i in I for j in I)
sameH3=sum(rel(T[i],T[j])==rel(i,j) for i in I for j in I)
print('same tick invariant',sameC,'same H3 invariant',sameH3)
# Compare conjugate-class invariants norm/traces of rel, pair angle via scalar component
traceC=sum(rel(C[i],C[j])[0]==rel(i,j)[0] for i in I for j in I)
traceH3=sum(rel(T[i],T[j])[0]==rel(i,j)[0] for i in I for j in I)
print('scalar component invariant under common tick',traceC,traceH3)
# Test native C sequence finite differences, expected never constant/terminating through 30
finite_counts={}
for k in (1,2,3,4,5,6,10,15,20,29,30):
 cnt=0
 for i in I:
  seq=[Q[power(C,j)[i]] for j in range(k+1)]
  for _ in range(k):seq=qdiff(seq)
  cnt+=seq[0]==((0,0),)*4
 finite_counts[k]=cnt
print('zero kth differences for native C',finite_counts)
# sample H3 triad cross-relative identity for a fixed reference i and any starting j
relative_triads=sum(qadd(qadd(rel(i,j),rel(i,T[j])),rel(i,T[T[j]]))==((0,0),)*4 for i in I for j in I)
print('relative triple sum',relative_triads)
# Compare relative quaternion targets given only address phase difference and orbit pair + optional start phase
mult_counter=Counter(len(s) for s in relative_by_key.values())
# time series of relative quaternion for both endpoints advancing H3; trace remains fixed, coordinate rotates
res={'vertices':120,'norms_integer_doubled':dict((str(k),v) for k,v in norms.items()),'triad_sum_zero':triad,'H3_discrete_polynomial_delta2_plus3delta_plus3':rec,'relative_triads_zero':relative_triads,'pair_count':14400,'relative_unchanged_under_simultaneous_C':sameC,'relative_unchanged_under_simultaneous_H3':sameH3,'relative_scalar_unchanged_under_C':traceC,'relative_scalar_unchanged_under_H3':traceH3,'distinct_relative_by_ternary_phase':{str(k):len(v) for k,v in rel_by_ternary.items()},'relative_ambiguity_given_orbit_pair_phase_difference':dict(mult_counter),'finite_difference_zero_counts':finite_counts}
(R/'results.json').write_text(json.dumps(res,indent=2))
with (R/'relative_examples.csv').open('w',newline='') as f:
 ww=csv.writer(f);ww.writerow(['node_i','node_j','orbit_i','orbit_j','phase_i','phase_j','h3_phase_difference','relative_product_coefficients_numerator_divide_by_four'])
 for i in [0,1,13]:
  for j in I:
   oi,pi=A[i];oj,pj=A[j]
   ww.writerow([i,j,oi,oj,pi,pj,((pj//10)-(pi//10))%3,str(kq(rel(i,j)))])
print(json.dumps(res,indent=2))
