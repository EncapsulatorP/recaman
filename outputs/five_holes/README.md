# Five holes, one frozen history

The first 2,500 terms of Recamán’s sequence reach a maximum of 10,163.
Fix the band of positive integers up to that value. We count a number as
open at step *n* if it has not appeared in a₀ through aₙ, inclusive.

**Exactly five holes remain from step 325,374,625,245 through step
394,178,473,629,475, inclusive.** The first boundary is the arrival of
1,355. The step after the last boundary brings 9,168. Another 4,508 steps
suffice to finish the band.

| Arrival | First step | Pairs since restart | Holes left |
|---:|---:|---:|---:|
| 1,355 | 325,374,625,245 | — | 5 |
| 9,168 | 394,178,473,629,476 | 835 | 4 |
| 8,076 | 394,178,473,630,204 | 361 | 3 |
| 2,991 | 394,178,473,633,594 | 1,692 | 2 |
| 2,520 | 394,178,473,633,908 | 154 | 1 |
| 2,406 | 394,178,473,633,984 | 35 | 0 |

[Check the Lean proofs](../../lean/README.md) · [Browse each interval](intervals.csv) ·
[Open Pirates Grand Prix](https://encapsulatorp.com/interactive/pirates-grand-prix.html)

The five are temporary holes in the small band. The project's
[obstruction catalogue](../../obstructions.txt) concerns a different set of
values. These results leave the universal coverage question open.

## Why they survived

Once the step is large enough, adding it cannot reach a small target *b*.
An addition immediately followed by a subtraction would need to start at
*b* + 1. That neighbor has already been visited in these five cases. At
late times it cannot return by subtraction, which requires a fresh value,
or by addition, whose size alone exceeds it. This leaves two consecutive
subtractions as the way in.

At a lower landing *x* at step *n*, try alternating addition and subtraction.
For pair *j*, counting from zero, the two subtraction candidates are

    Qⱼ = x − n − 1 − 3j
    Pⱼ = x − 1 − j.

A blocked Q and an open P permit one more pair. An earlier open Q pre-empts
the target. A blocked P can stop the run even if the target is on the
correct remainder class. For 9,168, the diagnostic partition counted
11,071,619 starts from the 10¹⁴ cutoff through success. Of those, 5,863,588
had the wrong remainder with Q high enough, 2,700,580 opened a different Q
first, 232,001 stopped at P first and 2,275,449 began too low. One succeeded.

## A single history explains the order

We selected the arrival of 11,682 at step 394,178,473,627,800 retrospectively.
It lies outside the band. Once that history is fixed, no later sequence
values are used to check the five guard conditions. This gives a
retrospective derivation, with no claim of a predictive score on unseen runs.

A qualifying arrival at *h* on step *s* forces three additions and two
subtractions. The next Q starts at *h* − 9. When the earlier checks pass
for *k* complete pairs, the new target *b* and its arrival step *e* satisfy

    b = h − 9 − 3k
    e = s + 6 + 2k
    3e + 2b = 3s + 2h = 1,182,535,420,906,764.

The equality is local to these successful restarts. For the first leg,
11,682 − 9 − 3 × 835 = 9,168 and 6 + 2 × 835 = 1,676 steps elapse.
The other four legs reuse the same frozen history.

The independent record tables [OEIS A064227](https://oeis.org/A064227)
and [A064228](https://oeis.org/A064228) pair first-visit indices with
record-setting values. They include 19, 1,355 and 2,406. The arrival numbers
have historical precedent, including Allan Wilks’s computations.

## What the tables establish

| File | Contents and limits |
|---|---|
| [intervals.csv](intervals.csv) | Direct transcription of the Lean band theorem. Starts are inclusive. A blank end continues indefinitely. |
| [prefix.csv](prefix.csv) | Five leg parameters and occupancy flags. Lean recomputes these guards from zero without reading the flags. |
| [hits.csv](hits.csv) | C++ first visits in this band after step 250,000. The final six rows correspond to the table above. |
| [checkpoints.csv](checkpoints.csv) | C++ checkpoints to 10¹⁵. Counts, maxima and reversal totals are diagnostic measurements. |
| [barriers.csv](barriers.csv) | C++ obstruction counts for the low-start partition. Each start is assigned the first applicable cause. |
| [runs.csv](runs.csv) | Selected near-band attempts after 10¹⁴. A Q index of −1 flags a blocked P before any open Q. |

The last five files are copied byte for byte from the
[original replay package at its fixed revision](https://github.com/EncapsulatorP/EncapsulatorP.github.io/tree/d3ead95f4049fcff6087f41f32ec4fcfdb9fdd7f/proofs/recaman-returns).
That package documents how the two C++ implementations emit and compare
their tables. The diagnostic counts depend on the partition in
[trace.cpp](https://github.com/EncapsulatorP/EncapsulatorP.github.io/blob/d3ead95f4049fcff6087f41f32ec4fcfdb9fdd7f/proofs/recaman-returns/trace.cpp).
The Lean proofs concern the recurrence, the jumps, the visits and the band
boundaries. They do not certify every statistic in the CSVs.

Run `python3 tests/test_five_holes.py` from the repository root for a fast
cross-check of the statements, intervals, diagnostics and a literal orbit
through the first visit to 19. Run `lake build` inside `lean/` to verify the
mathematical results without the tables or the C++ programs.
