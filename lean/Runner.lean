import RecamanReturns
import Tree

/-! Interval jumps on the canonical Recamán orbit. A cursor carries the complete
occupied set as a union of closed intervals. Every jump is proved to preserve its
meaning, even if a query returns a shorter run than the maximal one. -/

namespace Recaman.Jump

structure Cursor where
  tree : Tree
  n : Nat
  x : Int

def Valid (s : Cursor) : Prop :=
  s.tree.WF ∧ canon s.n = s.x ∧ ∀ z : Int, OpenAt canon s.n z ↔ 0 < z ∧ ¬ s.tree.Has z

/-- Number of consecutive blocked stride-three tests certified by a single
interval lookup. For a nonpositive candidate all later tests are blocked. -/
@[inline] def chunk (t : Tree) (v : Int) (limit : Nat) : Nat :=
  if v ≤ 0 then limit + 1 else (t.filled v + 2) / 3

/-- The first j tests are already known to be blocked. Extend this run in
whole chunks, stopping at the first opening or the cap on the low track. -/
def scan (t : Tree) (q₀ : Int) (limit : Nat) : Nat → Nat → Nat
  | 0, j => min limit j
  | fuel+1, j =>
    if limit ≤ j then limit
    else
      let d := chunk t (q₀ - 3*(j:Int)) limit
      if d = 0 then j else scan t q₀ limit fuel (j + d)

@[inline] def land (s : Cursor) (v : Int) : Cursor :=
  ⟨s.tree.mark v v, s.n+1, v⟩

/-- Mark exactly two tracks at once. The high track may include revisits. -/
@[inline] def tracks (s : Cursor) (k : Nat) : Cursor :=
  let low := s.x - (k:Int)
  let high := s.x + (s.n:Int)
  let t := s.tree.mark low (s.x-1)
  ⟨t.mark (high+1) (high+(k:Int)), s.n+2*k, low⟩

/-- Take a single subtraction if available. Otherwise take a run of (+,−)
pairs or one addition when there is no room for a pair. -/
def jump (s : Cursor) (goal : Nat) : Cursor :=
  let q₀ := s.x - ((s.n:Int)+1)
  let start := chunk s.tree q₀ goal
  if start = 0 then land s q₀
  else
    let limit := min (s.tree.gap s.x) ((goal-s.n)/2)
    let k := scan s.tree q₀ limit limit start
    if k = 0 then land s (s.x + ((s.n:Int)+1))
    else tracks s k

/-- Fuel counts jumps, not individual terms. The caller checks the final
index, so running out of fuel cannot certify an unvisited prefix. -/
def run (goal : Nat) : Nat → Cursor → Cursor
  | 0, s => s
  | fuel+1, s => if s.n < goal then run goal fuel (jump s goal) else s

def check (fuel goal : Nat) : Cursor :=
  run goal fuel ⟨Tree.empty, 0, 0⟩

/-! ### Certification of the query layer -/

variable {t : Tree} {s : Cursor}

theorem chunk_zero (hw : t.WF) (v : Int) (limit : Nat) :
    chunk t v limit = 0 ↔ 0 < v ∧ ¬ t.Has v := by
  rw [← Tree.filled_zero hw]
  unfold chunk
  split <;> omega

theorem chunk_blocked (hw : t.WF) (v : Int) (limit i : Nat) (h : i < chunk t v limit) :
    ¬ (0 < v - 3*(i:Int) ∧ ¬ t.Has (v - 3*(i:Int))) := by
  rintro ⟨hp, ho⟩
  apply ho
  apply Tree.filled_spec hw v _ _ (by omega)
  unfold chunk at h
  split at h <;> omega

theorem scan_spec (hw : t.WF) (q₀ : Int) (limit fuel j : Nat) :
    scan t q₀ limit fuel j ≤ limit ∧
    ∀ i : Nat, j ≤ i → i < scan t q₀ limit fuel j →
      ¬ (0 < q₀ - 3*(i:Int) ∧ ¬ t.Has (q₀ - 3*(i:Int))) := by
  induction fuel generalizing j with
  | zero =>
    rw [scan]
    exact ⟨by omega, fun i hlo hhi => by omega⟩
  | succ fuel ih =>
    rw [scan]
    split
    · exact ⟨by omega, fun i hlo hhi => by omega⟩
    · dsimp only
      split
      · exact ⟨by omega, fun i hlo hhi => by omega⟩
      · let d := chunk t (q₀ - 3*(j:Int)) limit
        obtain ⟨hb, hr⟩ := ih (j+d)
        refine ⟨hb, ?_⟩
        intro i hlo hhi
        by_cases h : j+d ≤ i
        · exact hr i h hhi
        · have he : q₀ - 3*(i:Int) = q₀ - 3*(j:Int) - 3*((i-j:Nat):Int) := by omega
          rw [he]
          apply chunk_blocked hw _ limit
          change i-j < d
          omega

/-- Comparing both tracks against the same frozen tree certifies every pair,
including all skipped internal steps. -/
theorem scan_pairs (hs : Valid s) (goal limit : Nat) (hl : limit ≤ s.tree.gap s.x) :
    Pairs canon s.n
      (scan s.tree (s.x - ((s.n:Int)+1)) limit limit
        (chunk s.tree (s.x - ((s.n:Int)+1)) goal)) := by
  let v := s.x - ((s.n:Int)+1)
  let start := chunk s.tree v goal
  obtain ⟨hw, hx, visited⟩ := hs
  obtain ⟨bound, skipped⟩ := scan_spec hw v limit limit start
  apply (wait_iff canon_isRecaman).mp
  intro j hj
  constructor
  · rw [visited, show q canon s.n j = v - 3*(j:Int) by unfold q v; omega]
    by_cases early : j < start
    · exact chunk_blocked hw v goal j early
    · exact skipped j (by omega) hj
  · rw [visited, show p canon s.n j = s.x - 1 - (j:Int) by unfold p; omega]
    exact Tree.gap_spec hw _ j (Nat.lt_of_lt_of_le hj (Nat.le_trans bound hl))

/-! ### Certification of the interval updates -/

theorem open_next (n : Nat) (z : Int) :
    OpenAt canon (n+1) z ↔ OpenAt canon n z ∧ canon (n+1) ≠ z := by
  constructor
  · intro h
    have ne := h.2 (n+1) (Nat.le_refl _)
    exact ⟨(open_succ_iff ne).mp h, ne⟩
  · rintro ⟨h, ne⟩
    exact (open_succ_iff ne).mpr h

theorem land_valid (hs : Valid s) (v : Int) (hv : canon (s.n+1) = v) :
    Valid (land s v) := by
  obtain ⟨hw, _, visited⟩ := hs
  have vv := Int.le_refl v
  refine ⟨Tree.mark_wf hw vv, hv, ?_⟩
  intro z
  dsimp only [land]
  rw [open_next, visited, hv, Tree.mark_has hw vv]
  simp only [not_or, and_assoc]
  have h : (v ≠ z) ↔ ¬ (v ≤ z ∧ z ≤ v) := by omega
  rw [h]

/-- Two closed intervals account for every visit in the alternating block. -/
theorem open_tracks {n k : Nat} (hp : Pairs canon n k) (z : Int) :
    OpenAt canon (n+2*k) z ↔ OpenAt canon n z ∧
      ¬ (canon n - (k:Int) ≤ z ∧ z ≤ canon n - 1) ∧
      ¬ (canon n + (n:Int) + 1 ≤ z ∧ z ≤ canon n + (n:Int) + (k:Int)) := by
  induction k with
  | zero =>
    rw [Nat.mul_zero, Nat.add_zero]
    exact ⟨fun h => ⟨h, by omega, by omega⟩, fun h => h.1⟩
  | succ k ih =>
    have prev := hp.take (Nat.le_succ k)
    have hl := prev.low
    obtain ⟨hu, hd⟩ := hp k (Nat.lt_succ_self k)
    rw [show n+2*(k+1) = n+2*k+1+1 by omega, open_next, open_next, ih prev]
    constructor
    · rintro ⟨⟨⟨ho, a, b⟩, c⟩, d⟩
      exact ⟨ho, by omega, by omega⟩
    · rintro ⟨ho, a, b⟩
      exact ⟨⟨⟨ho, by omega, by omega⟩, by omega⟩, by omega⟩

theorem tracks_valid (hs : Valid s) {k : Nat} (hk : 0 < k) (hp : Pairs canon s.n k) :
    Valid (tracks s k) := by
  obtain ⟨hw, hx, visited⟩ := hs
  have hl : s.x - (k:Int) ≤ s.x - 1 := by omega
  have hh : s.x + (s.n:Int) + 1 ≤ s.x + (s.n:Int) + (k:Int) := by omega
  have hlow := Tree.mark_wf hw hl
  refine ⟨Tree.mark_wf hlow hh, ?_, ?_⟩
  · dsimp only [tracks]
    rw [hp.low, hx]
  · intro z
    dsimp only [tracks]
    rw [open_tracks hp, visited, hx, Tree.mark_has hlow hh, Tree.mark_has hw hl]
    simp only [not_or, and_assoc]

/-! ### Refinement of the canonical recurrence -/

theorem jump_valid (hs : Valid s) (goal : Nat) : Valid (jump s goal) := by
  have hq : OpenAt canon s.n (canon s.n - ((s.n:Int)+1)) ↔
      chunk s.tree (s.x - ((s.n:Int)+1)) goal = 0 := by
    rw [hs.2.1, hs.2.2, chunk_zero hs.1]
  unfold jump
  dsimp only
  split
  · rename_i hz
    apply land_valid hs
    rw [canon_isRecaman.sub _ (hq.mpr hz), hs.2.1]
  · rename_i hn
    split
    · apply land_valid hs
      rw [canon_isRecaman.add _ (fun h => hn (hq.mp h)), hs.2.1]
    · apply tracks_valid hs (by omega)
      apply scan_pairs hs
      exact Nat.min_le_left _ _

theorem run_valid (goal fuel : Nat) (hs : Valid s) : Valid (run goal fuel s) := by
  induction fuel generalizing s with
  | zero => exact hs
  | succ fuel ih =>
    rw [run]
    split
    · exact ih (jump_valid hs goal)
    · exact hs

theorem check_valid (fuel goal : Nat) : Valid (check fuel goal) := by
  apply run_valid
  refine ⟨Tree.empty_wf, canon_isRecaman.zero, ?_⟩
  intro z
  dsimp only
  constructor
  · intro h
    exact ⟨h.1, Tree.empty_has z⟩
  · rintro ⟨hz, _⟩
    refine ⟨hz, ?_⟩
    intro i hi
    rw [show i = 0 by omega, canon_isRecaman.zero]
    omega

#print axioms scan_pairs
#print axioms open_tracks
#print axioms jump_valid
#print axioms check_valid

end Recaman.Jump
