import BandSeed
import FiveHits

/-!
# All remaining holes in the original band

For every cutoff from the first visit to 1,355 onward, membership in the
unvisited part of [1,10163] reduces to five exact deadline comparisons.
-/
namespace Recaman.Jump

/-- A positive value stays open exactly until its first visit. -/
private theorem open_before {n r : Nat} {z : Int} (hit : FirstHit canon r z)
    (pos : 0 < z) : OpenAt canon n z ↔ n < r := by
  constructor
  · intro miss
    exact Nat.lt_of_not_ge (fun le => miss.2 r le hit.1)
  · exact fun lt => ⟨pos, fun i le => hit.2 i (Nat.lt_of_le_of_lt le lt)⟩

def Remaining (n : Nat) (z : Int) : Prop :=
  (z = 9168 ∧ n < 394178473629476) ∨
  (z = 8076 ∧ n < 394178473630204) ∨
  (z = 2991 ∧ n < 394178473633594) ∨
  (z = 2520 ∧ n < 394178473633908) ∨
  (z = 2406 ∧ n < 394178473633984)

/-- This equivalence includes every intermediate cutoff and every later cutoff. -/
theorem remaining_iff {n : Nat} {z : Int} (start : plateau ≤ n)
    (pos : 0 < z) (bound : z ≤ 10163) :
    OpenAt canon n z ↔ Remaining n z := by
  obtain ⟨a,b,c,d,e⟩ := five_hits
  constructor
  · intro miss
    have earlier : OpenAt canon plateau z :=
      ⟨pos, fun i le => miss.2 i (Nat.le_trans le start)⟩
    rcases band_seed.2 z pos bound earlier with rfl | rfl | rfl | rfl | rfl
    · exact .inl ⟨rfl, (open_before a pos).mp miss⟩
    · exact .inr (.inl ⟨rfl, (open_before b pos).mp miss⟩)
    · exact .inr (.inr (.inl ⟨rfl, (open_before c pos).mp miss⟩))
    · exact .inr (.inr (.inr (.inl ⟨rfl, (open_before d pos).mp miss⟩)))
    · exact .inr (.inr (.inr (.inr ⟨rfl, (open_before e pos).mp miss⟩)))
  · rintro (⟨rfl, lt⟩ | ⟨rfl, lt⟩ | ⟨rfl, lt⟩ | ⟨rfl, lt⟩ | ⟨rfl, lt⟩)
    · exact (open_before a pos).mpr lt
    · exact (open_before b pos).mpr lt
    · exact (open_before c pos).mpr lt
    · exact (open_before d pos).mpr lt
    · exact (open_before e pos).mpr lt

/-- The plateau has both an exact beginning and an exact end. -/
theorem exactly_five_iff (n : Nat) :
    (∀ z : Int, 0 < z → z ≤ 10163 → (OpenAt canon n z ↔ Target z)) ↔
      plateau ≤ n ∧ n < 394178473629476 := by
  constructor
  · intro eq
    have last := (open_before (n := n) band_seed.1 (by decide))
    have gone : ¬ OpenAt canon n 1355 := by
      rw [eq 1355 (by decide) (by decide)]
      unfold Target
      omega
    have next := (eq 9168 (by decide) (by decide)).mpr (.inl rfl)
    exact ⟨Nat.le_of_not_gt (fun h => gone (last.mpr h)),
      (open_before five_hits.1 (by decide)).mp next⟩
  · rintro ⟨start, stop⟩ z pos bound
    rw [remaining_iff start pos bound]
    unfold Target Remaining
    omega

theorem holes_at_cutoff {z : Int} (pos : 0 < z) (bound : z ≤ 10163) :
    OpenAt canon 100000000000000 z ↔ Target z :=
  (exactly_five_iff _).mpr ⟨by decide, by decide⟩ z pos bound

/-- The first cutoff at which every value in [1,10163] has occurred. -/
theorem complete_iff (n : Nat) :
    (∀ z : Int, 0 < z → z ≤ 10163 → ¬ OpenAt canon n z) ↔
      394178473633984 ≤ n := by
  constructor
  · intro complete
    have last := five_hits.2.2.2.2
    exact Nat.le_of_not_gt (fun lt => complete 2406 (by decide) (by decide)
      ((open_before last (by decide)).mpr lt))
  · intro done' z pos bound
    have start : plateau ≤ n := Nat.le_trans (by decide) done'
    rw [remaining_iff start pos bound]
    unfold Remaining
    omega

#print axioms remaining_iff
#print axioms exactly_five_iff
#print axioms holes_at_cutoff
#print axioms complete_iff

end Recaman.Jump
