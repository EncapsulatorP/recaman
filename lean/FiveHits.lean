import SnapshotCheck

/-!
# The five first hits, starting at zero

Only the closed Boolean check uses compiled evaluation. The imported proofs
show that a true result entails every field of the canonical snapshot.
-/
namespace Recaman.Jump

/-- The executable starts with no positive visits. No checkpoint is supplied. -/
theorem prefix_checked : certificate 150000000 = true := by native_decide

theorem snapshot_canon : Snapshot canon := certificate_sound prefix_checked

theorem five_hits :
    FirstHit canon 394178473629476 9168 ∧
    FirstHit canon 394178473630204 8076 ∧
    FirstHit canon 394178473633594 2991 ∧
    FirstHit canon 394178473633908 2520 ∧
    FirstHit canon 394178473633984 2406 :=
  five_from_one_prefix snapshot_canon

#print axioms prefix_checked
#print axioms snapshot_canon
#print axioms five_hits

end Recaman.Jump
