# Clean single-plate magnitude layer — exact golden arithmetic

This lab extends the native 120-node permutation and the two logical injection routes with a **separately selectable scalar gain/magnitude channel**. It uses the original `machine_init.hex` coefficients (snapshot in `original_quaternion_reference.py`), the original native permutation `C` and exact pairs `(a,b)` representing `a + bφ`, with `φ²=φ+1`.

## State definition

For physical destination node `i` at tick `t`:
- immutable reference label `C^-t(i)` and immutable quaternion `Q_base(i,t)` determined by the original unit-icosian vertex table;
- original reference magnitude `M_base=1`, established by exhaustive `Q·conj(Q)=1` for all 120 normalized vertices (source table stores doubled quaternions);
- optional scalar (gain) residual for each injection source `j`: `e_mag,j ΔM_j` in `Z[φ]`;
- quaternion component selectors and residual `ΔQ_j`, separately for `w,x,y,z` (each has two golden coefficients; future design could use eight finer selectors);
- output `Q_out=(1+Σ e_mag,j ΔM_j) Q_base + Σ ΔQ_j`;
- observable squared quaternion magnitude `||Q_out||²`, computed exactly in `Z[φ]`.

`M_manip` is a **scalar amplitude/gain control**, not the measured quaternion norm if independent component residuals are also enabled. If a physical nonnegative magnitude is required, bound the gain to nonnegative values or instead use the exact squared norm observable. The `w` quaternion component is also not synonymous with scalar norm.

`Δ=0` and all selectors disabled recovers the exact native reference. Never modify the immutable base state.

## Key tests

- 120 original unit quaternions verified exactly (squared norm 1; stored doubled norms 4).
- 129,600 zero-residual comparisons = all 120 sites × all 1,080 global clock labels.
- 3,600 native tick transitions retain prescribed original node values.
- independent per-source magnitude and quaternion-component selector checks.
- two packet paths meet at original `motion.csv` node 104 on tick 8 and 23.
- magnitude contributions 1 and φ combine to gain `2+φ` exactly.
- the example output quaternion squared norm is `(25-φ)/4`, **not** `gain²`, because quaternion-component differences are simultaneously present.
- exact quaternion norm is invariant under conjugation and antipodal negation.
- scalar residual finite differences commute with addition for orders 1,2,3.
- all of these are exact mathematical tests, **not** RTL area/timing measurements.

## Integration proposal (not implemented as RTL here)

- Static `perm_static` reference: fixed native wiring and unit magnitude 1.
- Manip injector fields: ID, event tick, route (forward/inverse), target, 4-bit quaternion component mask, 1-bit magnitude-enable, signed golden coefficient pair for scalar-gain delta, 8 coefficient values for quaternion delta.
- At each physical node, accumulate enabled scalar-gain residuals and quaternion-component residuals from all sources selected at that tick. Preserve source IDs and events if independent recovery is required.
- Readouts: immutable base label/quaternion, base magnitude 1, aggregate scalar-gain delta, effective quaternion, exact squared norm, and optionally per-source journal.
- A pair of bounded signed W-bit golden coefficients for the magnitude residual needs **2W stored bits per live injection record**, plus an enable; this is a design width, not a measured area cost. No register is required *per node* for the static base magnitude. A per-node dynamic magnitude field is an alternative if we decide it is needed later.
- `perm_static` is a bijection; combined incoming contributions require an explicit accumulation layer, not just the fixed permutation wiring.

## Run

`python3 magnitude_test.py`

Outputs `results.json` and `magnitude_motion.csv`; the latter is the requested motion-table extension with a magnitude channel.
