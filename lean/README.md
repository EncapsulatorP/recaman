# Certifying Recamán’s interval jumps in Lean

[Results and data](../outputs/five_holes/README.md) · [The five visits](FiveHits.lean) · [Exact band boundaries](Band.lean)

The proof starts at a₀ = 0. No visited set, asserted first visit, CSV file,
C++ result or external checkpoint enters as a hypothesis. The historical
snapshot is now a theorem named `Recaman.Jump.snapshot_canon`.

## Run locally

Use the official Lean 4.19.0 toolchain with Lake. The version is pinned in
[lean-toolchain](lean-toolchain). This project uses Std and has no package
dependencies. From the repository root on a fresh checkout run

```sh
cd lean
lake build
lake env lean Audit.lean
```

The build checks all results. The audit displays the statements and axiom
reports, checks the two sides of the last boundary and rejects both a zero
jump budget and a fabricated empty history at the right time and value.
A warm build may reuse compiled files. To force recomputation use a fresh
checkout or run `lake clean` in this directory before the build. Use trusted
sources and the official toolchain when running compiled Lean code.

The full calculation takes several minutes on a CPU. For lower peak memory
run `lake build Small` and then `lake build Band` sequentially. The latter
includes the five-hit theorem. The reference checks used Linux x86-64.
The Python test at the repository root does not run Lean.

| Command in this directory | What it checks | Evaluation for the concrete cases |
|---|---|---|
| `lake build Jump` | Canonical recurrence, interval tree, sound jumps, guard implication | Standard Lean proofs |
| `lake build Small` | Smallest hole at index 2,499 and first arrival of 19 at 99,734 | Kernel reduction |
| `lake build FiveHits` | All five first visits, starting from zero | One compiled Boolean check |
| `lake build Band` | Exactly when the five holes remain and when the band is complete | Adds one shorter compiled check |

## Why a jump is safe

1. [RecamanReturns.lean](RecamanReturns.lean) defines the canonical orbit
   and proves uniqueness. `wait_iff` equates a sequence of legal alternating
   pairs with two families of tests against the history at the start.
2. [Tree.lean](Tree.lean) represents visited positive integers by ordered,
   disjoint closed intervals. `mark_has` proves that inserting an interval
   adds exactly its points. The query proofs bound the open stretch below
   *x* and the occupied stretch down from a candidate. No performance
   assumption about tree height is needed.
3. [Runner.lean](Runner.lean) proves `jump_valid`. A run of *k* pairs from
   value *x* at step *n* visits precisely the two intervals
   [*x* − *k*, *x* − 1] and [*x* + *n* + 1, *x* + *n* + *k*].
   The new value is *x* − *k* at *n* + 2*k*. If the stride-three candidate
   lies atop *d* consecutive occupied points, at least ⌈*d*/3⌉ successive
   candidates are blocked. The scan caps the jump at the open low track.
   When it cannot certify a pair it takes one legal step.
4. `check_valid` carries that invariant from zero through any number of
   jumps. The final index is checked separately. Stopping short cannot
   validate a supplied target time.
5. [SnapshotCheck.lean](SnapshotCheck.lean) verifies the origin time,
   value and all five restart guards against one tree. The previous term
   follows from the recurrence. `certificate_sound` proves the implication
   for **every** jump budget.
6. [FiveHits.lean](FiveHits.lean) evaluates the closed test with a cap of
   150,000,000 jumps. The cap is a safety bound, not a measured jump count.
   The run stops at step 394,178,473,627,800. The cascade theorem deduces
   the next five arrivals across 6,184 steps without executing them.
7. [BandSeed.lean](BandSeed.lean) checks the earlier arrival of 1,355 and six
   occupied intervals at step 325,374,625,245. [Band.lean](Band.lean)
   combines this with first visits to characterize all remaining holes in
   the band for every later cutoff. The first visit to 1,355 also rules out
   an earlier starting date for this exact five-element set.

## Proof boundary

The general proofs, including `check_valid`, `certificate_sound` and
`five_from_one_prefix`, use only standard logical axioms.
[Small.lean](Small.lean) uses `decide +kernel` for both finite tests. These
two tests report no axiom dependencies. The resulting `first19` theorem
uses the standard logical axioms.

There are two uses of `native_decide`, in [FiveHits.lean](FiveHits.lean) and
[BandSeed.lean](BandSeed.lean). Under the pinned Lean version these add
`Lean.ofReduceBool` to the axiom reports for their conclusions. This trusts
the compiler and runtime for those evaluations. The large computation has
not been verified by kernel reduction alone. See Lean’s
[guide to validating proofs](https://lean-lang.org/doc/reference/latest/ValidatingProofs/).

The check still follows the orbit's history in compressed form. It avoids
a term-by-term replay and needs no run to 10¹⁵. The five first visits and
the 1…10,163 band are finite results. The proof gives no bound for the
first visit of an arbitrary positive integer.
