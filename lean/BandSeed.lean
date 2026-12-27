import Runner

/-!
# The beginning of the five-hole plateau

A shorter jump calculation suffices for the occupied part of the band. Six
closed intervals cover [1,10163] except for the five targets. The first-hit
theorems will supply the complementary non-visit statements.
-/
namespace Recaman.Jump

abbrev plateau : Nat := 325374625245

/-- Six lower bounds on the lengths of occupied spans, read at their right ends. -/
private def spanTest (s : Cursor) : Bool :=
  (s.n == plateau) && (s.x == 1355) &&
  decide (2405 ≤ s.tree.filled 2405) &&
  decide (113 ≤ s.tree.filled 2519) &&
  decide (470 ≤ s.tree.filled 2990) &&
  decide (5084 ≤ s.tree.filled 8075) &&
  decide (1091 ≤ s.tree.filled 9167) &&
  decide (995 ≤ s.tree.filled 10163)

def Target (z : Int) : Prop :=
  z = 9168 ∨ z = 8076 ∨ z = 2991 ∨ z = 2520 ∨ z = 2406

private theorem spans_sound {s : Cursor} (hs : Valid s) (ok : spanTest s = true) :
    FirstHit canon plateau 1355 ∧
    ∀ z : Int, 0 < z → z ≤ 10163 → OpenAt canon plateau z → Target z := by
  simp only [spanTest, Bool.and_eq_true, beq_iff_eq, decide_eq_true_iff] at ok
  obtain ⟨⟨⟨⟨⟨⟨⟨time, value⟩, h1⟩, h2⟩, h3⟩, h4⟩, h5⟩, h6⟩ := ok
  obtain ⟨wf, pos, hist⟩ := hs
  rw [time, value] at pos
  rw [time] at hist
  constructor
  · have down := canon_isRecaman.small_down (i := plateau) (by decide) (by rw [pos]; decide)
    have fresh := canon_isRecaman.fresh (by decide) down
    rw [pos] at fresh
    exact ⟨pos, fun i hi => fresh.2 i (by omega)⟩
  · intro z hz bound miss
    have no := ((hist z).mp miss).2
    have excl (v : Int) (le : z ≤ v) : z ≤ v - (s.tree.filled v : Int) := by
      apply Int.le_of_not_gt
      exact fun h => no (Tree.filled_spec wf v z h le)
    have e1 := excl 2405
    have e2 := excl 2519
    have e3 := excl 2990
    have e4 := excl 8075
    have e5 := excl 9167
    have e6 := excl 10163 bound
    unfold Target
    omega

private theorem spans_checked : spanTest (check 8000000 plateau) = true := by native_decide

theorem band_seed : FirstHit canon plateau 1355 ∧
    ∀ z : Int, 0 < z → z ≤ 10163 → OpenAt canon plateau z → Target z :=
  spans_sound (check_valid _ _) spans_checked

#print axioms spans_sound
#print axioms band_seed

end Recaman.Jump
