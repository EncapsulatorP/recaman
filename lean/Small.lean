import Runner

/-!
# The hole at 19 and its first visit, checked by Lean kernel reduction

This is an unconditional test of the interval engine from the empty tree.
The 2,500 terms include a₀, so the final index is 2,499.
-/
namespace Recaman.Jump

private def smallTest (s : Cursor) : Bool :=
  (s.n == 2499) && (s.x == 7864) && (s.tree.filled 19 == 0) &&
  (List.range 18).all (fun i => !(s.tree.filled ((i:Int)+1) == 0))

private theorem smallChecked : smallTest (check 300 2499) = true := by
  decide +kernel

private theorem smallSound {s : Cursor} (hs : Valid s) (h : smallTest s = true) :
    canon 2499 = 7864 ∧ OpenAt canon 2499 19 ∧
    ∀ z : Int, 0 < z → z < 19 → ¬ OpenAt canon 2499 z := by
  simp only [smallTest, Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range,
    Bool.not_eq_true', Bool.eq_false_iff, ne_eq] at h
  obtain ⟨⟨⟨index, value⟩, free⟩, lower⟩ := h
  obtain ⟨wf, pos, hist⟩ := hs
  rw [index] at pos hist
  refine ⟨pos.trans value, (hist 19).mpr ⟨by decide, (Tree.filled_zero wf _).mp free⟩, ?_⟩
  intro z hz lt available
  have occ := lower (z-1).toNat (by omega)
  rw [show ((z-1).toNat:Int)+1 = z by omega] at occ
  exact occ ((Tree.filled_zero wf z).mpr ((hist z).mp available).2)

/-- After 2,500 terms the smallest missing positive integer is 19. -/
theorem smallestHole19 :
    canon 2499 = 7864 ∧ OpenAt canon 2499 19 ∧
    ∀ z : Int, 0 < z → z < 19 → ¬ OpenAt canon 2499 z :=
  smallSound (check_valid _ _) smallChecked

#print axioms smallChecked
#print axioms smallestHole19


/-- At step 99,715 the first stride-three candidate is 46. The first nine
tests are blocked while the nine ordinary descent targets remain free. -/
private def gateTest (s : Cursor) : Bool :=
  (s.n == 99715) && (s.x == 99762) && (s.tree.filled 19 == 0) &&
  decide (9 ≤ s.tree.gap s.x) &&
  (scan s.tree 46 9 9 (chunk s.tree 46 99734) == 9)

private theorem gateSound {s : Cursor} (hs : Valid s) (h : gateTest s = true) :
    Gate canon 99715 9 19 := by
  simp only [gateTest, Bool.and_eq_true, beq_iff_eq, decide_eq_true_iff] at h
  obtain ⟨⟨⟨⟨index, value⟩, free⟩, gap⟩, scanned⟩ := h
  have hp := scan_pairs hs 99734 9 gap
  rw [index, value, show (99762 : Int) - (((99715:Nat):Int)+1) = 46 by decide, scanned] at hp
  obtain ⟨wf, pos, hist⟩ := hs
  rw [index] at pos hist
  refine ⟨(wait_iff canon_isRecaman).mpr hp, ?_, ?_⟩
  · unfold q
    rw [pos, value]
    decide
  · exact (hist 19).mpr ⟨by decide, (Tree.filled_zero wf _).mp free⟩

private theorem first19_of_gate (hg : Gate canon 99715 9 19) :
    FirstHit canon 99734 19 := by
  obtain ⟨pairs, land, _⟩ := (gate_iff canon_isRecaman).mp hg
  have op := pairs.open_q
  rw [hg.2.1] at op
  exact ⟨land, fun i hi => (op.mpr hg.2.2).2 i (by omega)⟩

set_option maxHeartbeats 10000000 in
private theorem gateChecked : gateTest (check 3500 99715) = true := by
  decide +kernel

/-- The 19 at the end of this stride-three run is a first visit. -/
theorem first19 : FirstHit canon 99734 19 :=
  first19_of_gate (gateSound (check_valid _ _) gateChecked)

#print axioms gateChecked
#print axioms first19

end Recaman.Jump
