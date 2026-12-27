import Band
import Small

/-! Run with `lake env lean Audit.lean` after the default build. -/
open Recaman Recaman.Jump

-- Lack of fuel fails closed, as does an invented cursor at the right endpoint.
example : certificate 0 = false := by decide +kernel
example : accepts ⟨Tree.empty, origin, 11682⟩ = false := by decide +kernel

-- A check of the inclusive convention at the last arrival.
example : OpenAt canon 394178473633983 2406 := by
  rw [remaining_iff (by decide) (by decide) (by decide)]
  exact .inr (.inr (.inr (.inr ⟨rfl, by decide⟩)))

example : ¬ OpenAt canon 394178473633984 2406 :=
  (complete_iff _).mpr (Nat.le_refl _) 2406 (by decide) (by decide)

#check check_valid
#check certificate_sound
#check snapshot_canon
#check five_hits
#check exactly_five_iff
#check remaining_iff
#check complete_iff

#print axioms check_valid
#print axioms certificate_sound
#print axioms first19
#print axioms snapshot_canon
#print axioms five_hits
#print axioms band_seed
#print axioms exactly_five_iff
#print axioms remaining_iff
#print axioms complete_iff
