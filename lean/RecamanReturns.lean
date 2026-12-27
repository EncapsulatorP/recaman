import Std


/-! # Recamán returns from frozen prefixes • standalone Lean 4.19.0

General return iff: any_target. Five-hit consequence: five_from_one_prefix.
This module isolates the Snapshot premise. FiveHits.lean proves it from zero.
-/

/-!
# Recamán's stride-three test from a fixed prefix

The recurrence uses natural-number indices and integer values. All occupancy
conditions in the forecast are tested through a single fixed index.
-/

namespace Recaman

/-- The candidate is positive and has not appeared through index n inclusive. -/
def OpenAt (a : Nat → Int) (n : Nat) (x : Int) : Prop :=
  0 < x ∧ ∀ i : Nat, i ≤ n → a i ≠ x

/-- The literal Recamán recurrence, including the test against all previous terms. -/
structure IsRecaman (a : Nat → Int) : Prop where
  zero : a 0 = 0
  sub : ∀ n : Nat, OpenAt a n (a n - ((n:Int)+1)) → a (n+1) = a n - ((n:Int)+1)
  add : ∀ n : Nat, ¬ OpenAt a n (a n - ((n:Int)+1)) → a (n+1) = a n + ((n:Int)+1)

/-- Candidate at the first step of the j-th pair, counting pairs from zero. -/
def q (a : Nat → Int) (n j : Nat) : Int := a n - (n:Int) - 1 - 3*(j:Int)

/-- Candidate at the second step of the j-th pair, counting pairs from zero. -/
def p (a : Nat → Int) (n j : Nat) : Int := a n - (j:Int) - 1

/-- Test exactly k pairs against the visited set at n, without using later data. -/
def Wait (a : Nat → Int) (n k : Nat) : Prop :=
  ∀ j : Nat, j < k → ¬ OpenAt a n (q a n j) ∧ OpenAt a n (p a n j)

/-- The actual directions in the k pairs after n are (+,−). -/
def Pairs (a : Nat → Int) (n k : Nat) : Prop :=
  ∀ j : Nat, j < k →
    a (n+2*j+1) = a (n+2*j) + (((n+2*j : Nat):Int)+1) ∧
    a (n+2*j+1+1) = a (n+2*j+1) - (((n+2*j : Nat):Int)+2)

/-- A subtraction at step t+1, landing at h. -/
def SubTo (a : Nat → Int) (t : Nat) (h : Int) : Prop :=
  a (t+1) = h ∧ h = a t - ((t:Int)+1)

/-- The prefix-only test for the stride-three candidate h. -/
def Gate (a : Nat → Int) (n k : Nat) (h : Int) : Prop :=
  Wait a n k ∧ q a n k = h ∧ OpenAt a n h

variable {a : Nat → Int} {n k : Nat} {h : Int}

theorem IsRecaman.sub_iff (ha : IsRecaman a) (n : Nat) :
    a (n+1) = a n - ((n:Int)+1) ↔ OpenAt a n (a n - ((n:Int)+1)) := by
  constructor
  · intro he
    by_cases o : OpenAt a n (a n - ((n:Int)+1))
    · exact o
    · have hh := ha.add n o
      omega
  · exact ha.sub n

theorem IsRecaman.add_iff (ha : IsRecaman a) (n : Nat) :
    a (n+1) = a n + ((n:Int)+1) ↔ ¬ OpenAt a n (a n - ((n:Int)+1)) := by
  constructor
  · intro he o
    have hh := ha.sub n o
    omega
  · exact ha.add n

theorem open_succ_iff {m : Nat} (hh : a (m+1) ≠ h) :
    OpenAt a (m+1) h ↔ OpenAt a m h := by
  constructor
  · rintro ⟨pos, fresh⟩
    exact ⟨pos, fun i hi => fresh i (by omega)⟩
  · rintro ⟨pos, fresh⟩
    refine ⟨pos, ?_⟩
    intro i hi
    by_cases le : i ≤ m
    · exact fresh i le
    · have : i = m + 1 := by omega
      exact this.symm ▸ hh

theorem Pairs.take (hp : Pairs a n k) {j : Nat} (hj : j ≤ k) :
    Pairs a n j := fun i hi => hp i (by omega)

/-- The lower landing is exactly one smaller per completed pair. -/
theorem Pairs.low (hp : Pairs a n k) :
    a (n+2*k) = a n - (k:Int) := by
  induction k with
  | zero => simp
  | succ k ih =>
    have hlow := ih (hp.take (Nat.le_succ k))
    obtain ⟨first, second⟩ := hp k (Nat.lt_succ_self k)
    rw [show n+2*(k+1) = n+2*k+1+1 by omega]
    omega

/-- Every point added by those pairs lies above a prospective lower test. -/
theorem Pairs.freeze (hp : Pairs a n k) (lt : h < a n - (k:Int)) :
    OpenAt a (n+2*k) h ↔ OpenAt a n h := by
  induction k with
  | zero => simp
  | succ k ih =>
    have prev := hp.take (Nat.le_succ k)
    obtain ⟨first, second⟩ := hp k (Nat.lt_succ_self k)
    have hlow := prev.low
    have h1 : a (n+2*k+1) ≠ h := by omega
    have h2 : a (n+2*k+1+1) ≠ h := by omega
    rw [show n+2*(k+1) = n+2*k+1+1 by omega,
        open_succ_iff h2, open_succ_iff h1]
    exact ih prev (by omega)

/-- This is where the stride three enters. -/
theorem Pairs.q_eq (hp : Pairs a n k) :
    a (n+2*k) - (((n+2*k : Nat):Int)+1) = q a n k := by
  unfold q
  have hlow := hp.low
  omega

theorem Pairs.open_q (hp : Pairs a n k) :
    OpenAt a (n+2*k) (q a n k) ↔ OpenAt a n (q a n k) := by
  exact hp.freeze (by unfold q; omega)

theorem Pairs.p_eq (hp : Pairs a n k)
    (up : a (n+2*k+1) = a (n+2*k) + (((n+2*k : Nat):Int)+1)) :
    a (n+2*k+1) - (((n+2*k+1 : Nat):Int)+1) = p a n k := by
  unfold p
  have hlow := hp.low
  omega

theorem Pairs.open_p (hp : Pairs a n k)
    (up : a (n+2*k+1) = a (n+2*k) + (((n+2*k : Nat):Int)+1)) :
    OpenAt a (n+2*k+1) (p a n k) ↔ OpenAt a n (p a n k) := by
  have hlow := hp.low
  have ne : a (n+2*k+1) ≠ p a n k := by unfold p; omega
  rw [open_succ_iff ne]
  exact hp.freeze (by unfold p; omega)

/-- Test the next pair assuming just the preceding actual pairs. -/
theorem Pairs.step (ha : IsRecaman a) (hp : Pairs a n k) :
    (a (n+2*k+1) = a (n+2*k) + (((n+2*k : Nat):Int)+1) ∧
     a (n+2*k+1+1) = a (n+2*k+1) - (((n+2*k : Nat):Int)+2)) ↔
    (¬ OpenAt a n (q a n k) ∧ OpenAt a n (p a n k)) := by
  have plus := ha.add_iff (n+2*k)
  rw [hp.q_eq, hp.open_q] at plus
  have minus := ha.sub_iff (n+2*k+1)
  constructor
  · rintro ⟨up, down⟩
    refine ⟨plus.mp up, ?_⟩
    rw [← hp.open_p up, ← hp.p_eq up]
    apply minus.mp
    omega
  · rintro ⟨blocked, fresh⟩
    have up := plus.mpr blocked
    rw [← hp.open_p up, ← hp.p_eq up] at fresh
    have down := minus.mpr fresh
    exact ⟨up, by omega⟩

theorem wait_iff (ha : IsRecaman a) :
    Wait a n k ↔ Pairs a n k := by
  constructor
  · intro hw
    induction k with
    | zero => intro j hj; omega
    | succ k ih =>
      have prev := ih (fun i hi => hw i (by omega))
      intro j hj
      by_cases lt : j < k
      · exact prev j lt
      · have eq : j = k := by omega
        subst j
        exact (prev.step ha).mpr (hw k (Nat.lt_succ_self k))
  · intro hp j hj
    exact ((hp.take (Nat.le_of_lt hj)).step ha).mp (hp j hj)

/-- Exact return test. The waiting and target tests use no visits after n.
If the move into n was a subtraction, the final move is necessarily a −− reversal. -/
theorem gate_iff (ha : IsRecaman a) :
    Gate a n k h ↔ Pairs a n k ∧ SubTo a (n+2*k) h := by
  constructor
  · rintro ⟨hw, eq, fresh⟩
    have hp := (wait_iff ha).mp hw
    subst h
    have now := hp.open_q.mpr fresh
    have he := hp.q_eq
    rw [← he] at now
    exact ⟨hp, (ha.sub _ now).trans he, he.symm⟩
  · rintro ⟨hp, land, eq⟩
    have now := (ha.sub_iff (n+2*k)).mp (land.trans eq)
    have he := hp.q_eq
    rw [he, hp.open_q] at now
    exact ⟨(wait_iff ha).mpr hp, he.symm.trans eq.symm, eq.symm ▸ (he.symm ▸ now)⟩


/-- First (low) test in pair j if the first expected sign is −. -/
def highP (a : Nat → Int) (n j : Nat) : Int :=
  a n - (n:Int) - 1 - (j:Int)

/-- Second (stride-three) test in pair j if the first expected sign is −. -/
def highQ (a : Nat → Int) (n j : Nat) : Int :=
  a n - 2*(n:Int) - 3 - 3*(j:Int)

/-- After an addition at n, k pairs of (−,+) precede a final (−,−). -/
def HighGate (a : Nat → Int) (n k : Nat) (h : Int) : Prop :=
  (∀ j : Nat, j ≤ k → OpenAt a n (highP a n j)) ∧
  (∀ j : Nat, j < k → ¬ OpenAt a n (highQ a n j)) ∧
  highQ a n k = h ∧ OpenAt a n h

/-- Removing the first successful subtraction shifts the origin to a low state.
The newly visited value is strictly above every remaining candidate. -/
theorem high_shift_iff (ha : IsRecaman a) :
    HighGate a n k h ↔
    (a (n+1) = a n - ((n:Int)+1)) ∧ Gate a (n+1) k h := by
  have fst : a (n+1) = a n - ((n:Int)+1) ↔ OpenAt a n (highP a n 0) := by
    rw [ha.sub_iff]
    have e : a n - ((n:Int)+1) = highP a n 0 := by unfold highP; omega
    rw [e]
  have aux (down : a (n+1) = a n - ((n:Int)+1)) :
      Gate a (n+1) k h ↔
      (∀ j : Nat, j < k → ¬ OpenAt a n (highQ a n j) ∧ OpenAt a n (highP a n (j+1))) ∧
      highQ a n k = h ∧ OpenAt a n h := by
    have eqQ (j : Nat) : q a (n+1) j = highQ a n j := by
      unfold q highQ
      omega
    have auxQ (j : Nat) : OpenAt a (n+1) (q a (n+1) j) ↔ OpenAt a n (highQ a n j) := by
      rw [eqQ, open_succ_iff (by unfold highQ; omega)]
    have auxP (j : Nat) : OpenAt a (n+1) (p a (n+1) j) ↔
        OpenAt a n (highP a n (j+1)) := by
      have pe : p a (n+1) j = highP a n (j+1) := by unfold p highP; omega
      rw [pe, open_succ_iff (by unfold highP; omega)]
    constructor
    · rintro ⟨hw, he, ho⟩
      have hh : highQ a n k = h := (eqQ k).symm.trans he
      refine ⟨?_, hh, (open_succ_iff (by unfold highQ at hh; omega)).mp ho⟩
      intro j hj
      exact ⟨fun oth => (hw j hj).1 ((auxQ j).mpr oth), (auxP j).mp (hw j hj).2⟩
    · rintro ⟨hw, he, ho⟩
      refine ⟨?_, (eqQ k).trans he, (open_succ_iff (by unfold highQ at he; omega)).mpr ho⟩
      intro j hj
      exact ⟨fun oth => (hw j hj).1 ((auxQ j).mp oth), (auxP j).mpr (hw j hj).2⟩
  constructor
  · rintro ⟨lo, hi, tgt, fresh⟩
    have down := fst.mpr (lo 0 (by omega))
    exact ⟨down, (aux down).mpr ⟨fun j hj => ⟨hi j hj,lo (j+1) (by omega)⟩, tgt, fresh⟩⟩
  · rintro ⟨down, gate⟩
    obtain ⟨hw, tgt, fresh⟩ := (aux down).mp gate
    refine ⟨?_, fun j hj => (hw j hj).1, tgt, fresh⟩
    intro j hj
    cases j with
    | zero => exact fst.mp down
    | succ i => exact (hw i (by omega)).2

/-- High-start version of the exact criterion. -/
theorem high_gate_iff (ha : IsRecaman a) :
    HighGate a n k h ↔
    (a (n+1) = a n - ((n:Int)+1)) ∧ Pairs a (n+1) k ∧ SubTo a (n+1+2*k) h := by
  rw [high_shift_iff ha, gate_iff ha]

/-- A fixed hole gives a single candidate pair, selected by division by 3.
Negative or nondivisible offsets are excluded before the occupancy test. -/
def Opportunity (a : Nat → Int) (n : Nat) (h : Int) : Prop :=
  let Δ := a n - (n:Int) - 1 - h
  0 ≤ Δ ∧ Δ % 3 = 0 ∧ Wait a n (Δ / 3).toNat ∧ OpenAt a n h

theorem opportunity_iff_gate :
    Opportunity a n h ↔ ∃ k, Gate a n k h := by
  unfold Opportunity
  dsimp only
  constructor
  · rintro ⟨pos, rem, hw, ho⟩
    exact ⟨_, hw, by unfold q; omega, ho⟩
  · rintro ⟨j, hw, he, ho⟩
    unfold q at he
    refine ⟨by omega, by omega, ?_, ho⟩
    have eq : ((a n - (n:Int) - 1 - h) / 3).toNat = j := by omega
    rw [eq]
    exact hw

theorem opportunity_iff (ha : IsRecaman a) :
    Opportunity a n h ↔ ∃ k, Pairs a n k ∧ SubTo a (n+2*k) h := by
  rw [opportunity_iff_gate]
  exact exists_congr (fun _ => gate_iff ha)

/-- A blocked stride-three test cannot at the same time be the required open
candidate. In particular the two paths cannot yield conflicting return times. -/
theorem gate_unique {i j : Nat} {x y : Int}
    (gx : Gate a n i x) (gy : Gate a n j y) : i = j ∧ x = y := by
  obtain ⟨wx, ex, ox⟩ := gx
  obtain ⟨wy, ey, oy⟩ := gy
  have h1 : ¬ i < j := fun lt => (wy i lt).1 (ex.symm ▸ ox)
  have h2 : ¬ j < i := fun lt => (wx j lt).1 (ey.symm ▸ oy)
  have eq : i = j := by omega
  subst i
  exact ⟨rfl, ex.symm.trans ey⟩

#print axioms wait_iff
#print axioms gate_iff
#print axioms high_gate_iff
#print axioms opportunity_iff
#print axioms gate_unique

end Recaman

/-!
# Existence and uniqueness of the standard Recamán sequence

A computable prefix stores the last position and a reverse list of all
positions reached so far. Membership tests include the starting position.
-/

namespace Recaman

private def prefixState : Nat → Int × List Int
  | 0 => (0, [0])
  | n+1 =>
    let st := prefixState n
    let step := (n : Int)+1
    let x := st.1-step
    let y := if 0 < x ∧ x ∉ st.2 then x else st.1+step
    (y, y :: st.2)

/-- The standard sequence, indexed from zero. -/
def canon (n : Nat) : Int := (prefixState n).1

private theorem step_eq (n : Nat) :
    canon (n+1) =
      if 0 < canon n - ((n:Int)+1) ∧ canon n - ((n:Int)+1) ∉ (prefixState n).2
      then canon n - ((n:Int)+1) else canon n + ((n:Int)+1) := by
  rfl

private theorem mem_prefix (x : Int) (n : Nat) :
    x ∈ (prefixState n).2 ↔ ∃ i, i ≤ n ∧ canon i = x := by
  induction n with
  | zero =>
    change x ∈ ([0] : List Int) ↔ _
    simp [canon, prefixState, eq_comm]
  | succ n ih =>
    change x ∈ canon (n+1) :: (prefixState n).2 ↔ _
    rw [List.mem_cons, ih]
    constructor
    · rintro (eq | ⟨i, le, eq⟩)
      · exact ⟨n+1, Nat.le_refl _, eq.symm⟩
      · exact ⟨i, Nat.le_succ_of_le le, eq⟩
    · rintro ⟨i, le, eq⟩
      by_cases hi : i ≤ n
      · exact .inr ⟨i, hi, eq⟩
      · have : i = n+1 := by omega
        subst i
        exact .inl eq.symm

/-- Whenever the earlier terms agree, the prefix is a complete occupancy test. -/
private theorem open_prefix {a : Nat → Int} {n : Nat}
    (agree : ∀ i, i ≤ n → a i = canon i) (x : Int) :
    OpenAt a n x ↔ 0 < x ∧ x ∉ (prefixState n).2 := by
  constructor
  · rintro ⟨pos, fresh⟩
    refine ⟨pos, ?_⟩
    intro hx
    obtain ⟨i, hi, eq⟩ := (mem_prefix x n).mp hx
    exact fresh i hi ((agree i hi).trans eq)
  · rintro ⟨pos, fresh⟩
    refine ⟨pos, ?_⟩
    intro i hi eq
    exact fresh ((mem_prefix x n).mpr ⟨i, hi, (agree i hi).symm.trans eq⟩)

theorem canon_isRecaman : IsRecaman canon where
  zero := rfl
  sub n op := by
    rw [step_eq, if_pos ((open_prefix (fun _ _ => rfl) _).mp op)]
  add n blocked := by
    rw [step_eq, if_neg (fun op => blocked ((open_prefix (fun _ _ => rfl) _).mpr op))]

theorem eq_canon {a : Nat → Int} (ha : IsRecaman a) : a = canon := by
  funext n
  induction n using Nat.strongRecOn with
  | ind n ih =>
    cases n with
    | zero => exact ha.zero
    | succ n =>
      have agree : ∀ i, i ≤ n → a i = canon i := fun i hi => ih i (by omega)
      have test := open_prefix agree (a n - ((n:Int)+1))
      have hn := agree n (Nat.le_refl _)
      rw [hn] at test
      rw [step_eq]
      split
      · next op =>
        have he := ha.sub n (by rw [hn]; exact test.mpr op)
        exact he.trans (by rw [hn])
      · next blocked =>
        have he := ha.add n (by rw [hn]; exact fun op => blocked (test.mp op))
        exact he.trans (by rw [hn])

theorem unique {a b : Nat → Int} (ha : IsRecaman a) (hb : IsRecaman b) :
    a = b := (eq_canon ha).trans (eq_canon hb).symm

#print axioms canon_isRecaman
#print axioms eq_canon
#print axioms unique

end Recaman

/-!
# Late return criterion for an isolated Recamán hole

A positive hole h whose upper neighbor was visited sufficiently long ago
can next be entered only by two consecutive subtractions. We decompose
the path after a cutoff into maximal alternating runs. A prefix-only
stride-three test, used only at those run starts, is necessary and
sufficient for the hole to be hit.
-/

namespace Recaman

/-- Direction of a move into index i. Used only for i ≥ 1. -/
def Down (a : Nat → Int) (i : Nat) : Prop :=
  a i = a (i-1) - (i:Int)

def Up (a : Nat → Int) (i : Nat) : Prop :=
  a i = a (i-1) + (i:Int)

/-- Repetition of a direction at steps i−1 and i reverses the alternating phase. -/
def Flip (a : Nat → Int) (i : Nat) : Prop :=
  2 ≤ i ∧ ((Down a (i-1) ∧ Down a i) ∨ (Up a (i-1) ∧ Up a i))

/-- The segment starting at the cutoff is permitted even if the run began earlier. -/
def Start (a : Nat → Int) (cut n : Nat) : Prop :=
  cut ≤ n ∧ (n = cut ∨ Flip a n)

/-- A prefix witness for a landing at r. Low and high origins have different
parities. The equality fixing r does not query the sequence at r. -/
def Window (a : Nat → Int) (cut r : Nat) (h : Int) : Prop :=
  ∃ n k : Nat, Start a cut n ∧
    ((Down a n ∧ Gate a n k h ∧ r = n+2*k+1) ∨
     (Up a n ∧ HighGate a n k h ∧ r = n+1+2*k+1))

/-- The hypotheses concern only the cutoff prefix. The two-step separation
prevents a pending ordinary descent from entering h across the cutoff. -/
def Isolated (a : Nat → Int) (cut : Nat) (h : Int) : Prop :=
  OpenAt a cut h ∧ h+3 ≤ (cut:Int) ∧ ∃ i : Nat, i+2 ≤ cut ∧ a i = h+1

variable {a : Nat → Int} {h : Int} {cut n k m r : Nat}

theorem down_succ_iff :
    Down a (n+1) ↔ a (n+1) = a n - ((n:Int)+1) := by
  simp [Down]

theorem up_succ_iff :
    Up a (n+1) ↔ a (n+1) = a n + ((n:Int)+1) := by
  simp [Up]

theorem IsRecaman.direction (ha : IsRecaman a) {i : Nat} (hi : 0 < i) :
    Down a i ∨ Up a i := by
  cases i with
  | zero => omega
  | succ i =>
    rw [down_succ_iff, up_succ_iff, ha.sub_iff, ha.add_iff]
    exact Classical.em _

theorem IsRecaman.nonneg (ha : IsRecaman a) (i : Nat) : 0 ≤ a i := by
  induction i with
  | zero => rw [ha.zero]; omega
  | succ i ih =>
    rcases ha.direction (show 0 < i+1 by omega) with down | up
    · have hd := down_succ_iff.mp down
      have pos := ((ha.sub_iff i).mp hd).1
      omega
    · have hu := up_succ_iff.mp up
      omega

theorem IsRecaman.small_down (ha : IsRecaman a) {i : Nat}
    (hi : 0 < i) (small : a i < (i:Int)) : Down a i := by
  rcases ha.direction hi with down | up
  · exact down
  · have nn := ha.nonneg (i-1)
    unfold Up at up
    omega

/-- Any subtraction lands on a value never seen before that step. -/
theorem IsRecaman.fresh (ha : IsRecaman a) {i : Nat}
    (hi : 0 < i) (down : Down a i) : OpenAt a (i-1) (a i) := by
  cases i with
  | zero => omega
  | succ i =>
    have hd := down_succ_iff.mp down
    rw [Nat.add_sub_cancel, hd]
    exact (ha.sub_iff i).mp hd

/-- If the landing was preceded by an addition, h+1 would have been
visited two steps earlier. That is too late for an addition to reach h+1,
and its earlier visit rules out a subtraction. -/
theorem isolated_down (ha : IsRecaman a) (iso : Isolated a cut h)
    (late : cut ≤ m) (hit : a (m+1) = h) :
    Down a m ∧ SubTo a m h := by
  obtain ⟨⟨pos, _⟩, bound, i, hi, old⟩ := iso
  have hd := ha.small_down (show 0 < m+1 by omega) (by omega)
  have ds := down_succ_iff.mp hd
  refine ⟨?_, hit, hit.symm.trans ds⟩
  rcases ha.direction (show 0 < m by omega) with down | up
  · exact down
  · unfold Up at up
    have prev : a (m-1) = h+1 := by omega
    have down := ha.small_down (show 0 < m-1 by omega) (by omega)
    have fresh := ha.fresh (by omega) down
    exact False.elim (fresh.2 i (by omega) (old.trans prev.symm))

/-- Append one further alternating pair to an existing run. -/
theorem Pairs.append (hp : Pairs a n k)
    (up : Up a (n+2*k+1)) (down : Down a (n+2*k+1+1)) :
    Pairs a n (k+1) := by
  intro i hi
  by_cases lt : i < k
  · exact hp i lt
  · have eq : i = k := by omega
    subst i
    have hd := down_succ_iff.mp down
    exact ⟨up_succ_iff.mp up, by omega⟩

/-- A low endpoint of an alternating run can always be traced back to a
genuine phase reversal or the chosen cutoff. -/
def LowEnd (a : Nat → Int) (cut m : Nat) : Prop :=
  ∃ n k : Nat, Start a cut n ∧
    ((Down a n ∧ Pairs a n k ∧ m = n+2*k) ∨
     (Up a n ∧ Down a (n+1) ∧ Pairs a (n+1) k ∧ m = n+1+2*k))

theorem LowEnd.append (prev : LowEnd a cut m) (up : Up a (m+1)) (down : Down a (m+1+1)) :
    LowEnd a cut (m+1+1) := by
  obtain ⟨n, k, start, left | right⟩ := prev
  · obtain ⟨ds, hp, eq⟩ := left
    subst m
    exact ⟨n, k+1, start, Or.inl ⟨ds, hp.append up down, by omega⟩⟩
  · obtain ⟨us, ds, hp, eq⟩ := right
    subst m
    exact ⟨n, k+1, start, Or.inr ⟨us, ds, hp.append up down, by omega⟩⟩

theorem anchor (ha : IsRecaman a) (positive : 1 ≤ cut)
    (late : cut ≤ m) (down : Down a m) : LowEnd a cut m := by
  induction m using Nat.strongRecOn with
  | ind m ih =>
    have atLow (start : Start a cut m) : LowEnd a cut m :=
      ⟨m, 0, start, Or.inl ⟨down, by intro i hi; omega, by omega⟩⟩
    by_cases edge : m = cut
    · exact atLow ⟨late, Or.inl edge⟩
    rcases ha.direction (show 0 < m-1 by omega) with dm | um
    · exact atLow ⟨late, Or.inr ⟨by omega, Or.inl ⟨dm,down⟩⟩⟩
    have atHigh (start : Start a cut (m-1)) : LowEnd a cut m := by
      have ds : Down a (m-1+1) := by rwa [show m-1+1 = m by omega]
      exact ⟨m-1, 0, start, Or.inr ⟨um, ds, by intro i hi; omega, by omega⟩⟩
    by_cases edge2 : m-1 = cut
    · exact atHigh ⟨by omega, Or.inl edge2⟩
    rcases ha.direction (show 0 < m-1-1 by omega) with dm2 | um2
    · have prev := ih (m-1-1) (by omega) (by omega) dm2
      have up : Up a (m-1-1+1) := by rwa [show m-1-1+1 = m-1 by omega]
      have ds : Down a (m-1-1+1+1) := by rwa [show m-1-1+1+1 = m by omega]
      have now := prev.append up ds
      rwa [show m-1-1+1+1 = m by omega] at now
    · exact atHigh ⟨by omega, Or.inr ⟨by omega, Or.inr ⟨um2, um⟩⟩⟩


/-- A window suffices to certify an exact hit with no assumption of isolation. -/
theorem Window.hit (ha : IsRecaman a) (w : Window a cut r h) :
    cut < r ∧ a r = h := by
  obtain ⟨n,k,⟨late,_⟩,left | right⟩ := w
  · obtain ⟨_, gate, eq⟩ := left
    exact ⟨by omega, eq.symm ▸ ((gate_iff ha).mp gate).2.1⟩
  · obtain ⟨_, gate, eq⟩ := right
    exact ⟨by omega, eq.symm ▸ ((high_gate_iff ha).mp gate).2.2.1⟩

/-- At late times, the stride-three windows exhaust all possible first visits
to an isolated hole. No hypothesis of eventual coverage is used. -/
theorem isolated_hit_iff (ha : IsRecaman a) (iso : Isolated a cut h) :
    (cut < r ∧ a r = h) ↔ Window a cut r h := by
  refine ⟨?_, Window.hit ha⟩
  rintro ⟨late, hit⟩
  cases r with
  | zero => omega
  | succ m =>
    have bound := iso.2.1
    have pos := iso.1.1
    obtain ⟨down, fin⟩ := isolated_down ha iso (show cut ≤ m by omega) hit
    obtain ⟨n,k,start,left | right⟩ := anchor ha (by omega) (show cut ≤ m by omega) down
    · obtain ⟨ds,hp,eq⟩ := left
      subst m
      exact ⟨n,k,start, Or.inl ⟨ds,(gate_iff ha).mpr ⟨hp,fin⟩,rfl⟩⟩
    · obtain ⟨us,ds,hp,eq⟩ := right
      subst m
      exact ⟨n,k,start, Or.inr ⟨us,(high_gate_iff ha).mpr
        ⟨down_succ_iff.mp ds,hp,fin⟩,rfl⟩⟩

/-- General eventual return criterion. Each right-side test uses only the
visited prefix at n. The origin is either the specified cutoff or a genuine
phase reversal. Existence of such an opportunity remains a separate question. -/
theorem isolated_return_iff (ha : IsRecaman a) (iso : Isolated a cut h) :
    (∃ r : Nat, cut < r ∧ a r = h) ↔
    ∃ n : Nat, Start a cut n ∧
      ((Down a n ∧ Opportunity a n h) ∨
       (Up a n ∧ ∃ k, HighGate a n k h)) := by
  constructor
  · rintro ⟨r, result⟩
    obtain ⟨n,k,start,left | right⟩ := (isolated_hit_iff ha iso).mp result
    · exact ⟨n,start,Or.inl ⟨left.1,opportunity_iff_gate.mpr ⟨k,left.2.1⟩⟩⟩
    · exact ⟨n,start,Or.inr ⟨right.1,k,right.2.1⟩⟩
  · rintro ⟨n,start,left | right⟩
    · obtain ⟨k,gate⟩ := opportunity_iff_gate.mp left.2
      exact ⟨n+2*k+1,Window.hit ha ⟨n,k,start,Or.inl ⟨left.1,gate,rfl⟩⟩⟩
    · obtain ⟨k,gate⟩ := right.2
      exact ⟨n+1+2*k+1,Window.hit ha ⟨n,k,start,Or.inr ⟨right.1,gate,rfl⟩⟩⟩

/-- The time certified by a successful window is unique, even across runs. -/
theorem window_time_unique (ha : IsRecaman a) {i j : Nat}
    (w1 : Window a cut i h) (w2 : Window a cut j h) : i = j := by
  have first {r : Nat} (w : Window a cut r h) : OpenAt a (r-1) h := by
    obtain ⟨n,k,_,left | right⟩ := w
    · obtain ⟨_,gate,eq⟩ := left
      subst r
      obtain ⟨hp,land,eq⟩ := (gate_iff ha).mp gate
      have d := down_succ_iff.mpr (land.trans eq)
      have fresh := ha.fresh (by omega) d
      rwa [land] at fresh
    · obtain ⟨_,gate,eq⟩ := right
      subst r
      obtain ⟨_,hp,land,eq⟩ := (high_gate_iff ha).mp gate
      have d := down_succ_iff.mpr (land.trans eq)
      have fresh := ha.fresh (by omega) d
      rwa [land] at fresh
  by_cases lt : i < j
  · exact False.elim ((first w2).2 i (by omega) (w1.hit ha).2)
  by_cases gt : j < i
  · exact False.elim ((first w1).2 j (by omega) (w2.hit ha).2)
  omega

#print axioms isolated_down
#print axioms anchor
#print axioms isolated_hit_iff
#print axioms isolated_return_iff
#print axioms window_time_unique

end Recaman

/-!
# Every late target, with or without a visited upper neighbour

The ordinary landing test supplements the stride-three test for targets
that may be reached on the descending rail. For a positive integer h,
every arrival after a cutoff ≥ h must come from one of these two tests.
-/

namespace Recaman

variable {a : Nat → Int} {h : Int} {n k m cut r : Nat}

/-- At a high origin, test the first subtraction and then k more pairs.
All occupancy queries are made at the same origin n. -/
def HighWait (a : Nat → Int) (n k : Nat) : Prop :=
  (∀ j : Nat, j ≤ k → OpenAt a n (highP a n j)) ∧
  (∀ j : Nat, j < k → ¬ OpenAt a n (highQ a n j))

/-- The stride-one landing is the last subtraction of one or more complete
(+,-) pairs at a low origin, or the first subtraction followed by k such
pairs at a high origin. Its time is read directly from the pair index. -/
def Ordinary (a : Nat → Int) (cut r : Nat) (h : Int) : Prop :=
  ∃ n k : Nat, Start a cut n ∧
    ((Down a n ∧ Wait a n (k+1) ∧ p a n k = h ∧ r = n+2*(k+1)) ∨
     (Up a n ∧ HighWait a n k ∧ highP a n k = h ∧ r = n+1+2*k))

theorem high_wait_iff (ha : IsRecaman a) :
    HighWait a n k ↔ Down a (n+1) ∧ Pairs a (n+1) k := by
  have first : Down a (n+1) ↔ OpenAt a n (highP a n 0) := by
    rw [down_succ_iff, ha.sub_iff]
    have e : a n - ((n:Int)+1) = highP a n 0 := by unfold highP; omega
    rw [e]
  have later (down : Down a (n+1)) (j : Nat) :
      (¬ OpenAt a (n+1) (q a (n+1) j) ∧ OpenAt a (n+1) (p a (n+1) j)) ↔
      (¬ OpenAt a n (highQ a n j) ∧ OpenAt a n (highP a n (j+1))) := by
    have d := down_succ_iff.mp down
    have eqQ : q a (n+1) j = highQ a n j := by unfold q highQ; omega
    have eqP : p a (n+1) j = highP a n (j+1) := by unfold p highP; omega
    rw [eqQ, eqP, open_succ_iff (h := highQ a n j) (by unfold highQ; omega),
        open_succ_iff (h := highP a n (j+1)) (by unfold highP; omega)]
  rw [← wait_iff ha]
  constructor
  · rintro ⟨lo,hi⟩
    have down := first.mpr (lo 0 (by omega))
    exact ⟨down, fun j hj => (later down j).mpr ⟨hi j hj, lo (j+1) (by omega)⟩⟩
  · rintro ⟨down,hw⟩
    refine ⟨?_, fun j hj => ((later down j).mp (hw j hj)).1⟩
    intro j hj
    cases j with
    | zero => exact first.mp down
    | succ i => exact ((later down i).mp (hw i (by omega))).2

/-- Any ordinary window predicts a real landing strictly after the cutoff. -/
theorem Ordinary.hit (ha : IsRecaman a) (w : Ordinary a cut r h) :
    cut < r ∧ a r = h := by
  obtain ⟨n,k,⟨late,_⟩,left | right⟩ := w
  · obtain ⟨_,hw,eq,time⟩ := left
    refine ⟨by omega, ?_⟩
    rw [time, ((wait_iff ha).mp hw).low]
    unfold p at eq
    omega
  · obtain ⟨_,hw,eq,time⟩ := right
    obtain ⟨ds,hp⟩ := (high_wait_iff ha).mp hw
    have d := down_succ_iff.mp ds
    refine ⟨by omega, ?_⟩
    rw [time,hp.low]
    unfold highP at eq
    omega

/-- A double subtraction determines a stride-three witness in the
preceding run. This includes consecutive reversals. -/
theorem window_of_double (ha : IsRecaman a) (pos : 1 ≤ cut)
    (late : cut ≤ m) (dm : Down a m) (landing : SubTo a m h) :
    Window a cut (m+1) h := by
  obtain ⟨n,k,start,left | right⟩ := anchor ha pos late dm
  · obtain ⟨ds,hp,eq⟩ := left
    subst m
    exact ⟨n,k,start, Or.inl ⟨ds,(gate_iff ha).mpr ⟨hp,landing⟩,rfl⟩⟩
  · obtain ⟨us,ds,hp,eq⟩ := right
    subst m
    exact ⟨n,k,start, Or.inr ⟨us,(high_gate_iff ha).mpr
      ⟨down_succ_iff.mp ds,hp,landing⟩,rfl⟩⟩

/-- Backtrack the final subtraction. If it is itself the start of the
next run, the previous move was also downward, so use the preceding run.
Otherwise it lies on the descending stride-one rail. -/
theorem classify_down (ha : IsRecaman a) (pos : 1 ≤ cut) (late : cut < r)
    (down : Down a r) (hit : a r = h) :
    Window a cut r h ∨ Ordinary a cut r h := by
  obtain ⟨n,k,start,left | right⟩ := anchor ha pos (Nat.le_of_lt late) down
  · obtain ⟨ds,hp,time⟩ := left
    cases k with
    | zero =>
      have eq : n = r := by omega
      subst n
      rcases start.2 with edge | ⟨_,both | both⟩
      · omega
      · cases r with
        | zero => omega
        | succ m =>
          have prev : Down a m := by simpa using both.1
          exact Or.inl (window_of_double ha pos (by omega) prev
            ⟨hit, hit.symm.trans (down_succ_iff.mp down)⟩)
      · have ur := both.2
        unfold Up at ur
        unfold Down at down
        omega
    | succ j =>
      refine Or.inr ⟨n,j,start,Or.inl ⟨ds,(wait_iff ha).mpr hp,?_,time⟩⟩
      rw [time,hp.low] at hit
      unfold p
      omega
  · obtain ⟨us,ds,hp,time⟩ := right
    refine Or.inr ⟨n,k,start,Or.inr ⟨us,(high_wait_iff ha).mpr ⟨ds,hp⟩,?_,time⟩⟩
    have d := down_succ_iff.mp ds
    rw [time,hp.low] at hit
    unfold highP
    omega

/-- Exact necessary and sufficient criterion for a hit of any positive h
at a specified time r after cut ≥ h. A prior visit is automatically excluded
by the two prefix-only tests on the right. -/
theorem general_return_iff (ha : IsRecaman a) (positive : 0 < h)
    (bound : h ≤ (cut:Int)) :
    (cut < r ∧ a r = h) ↔ Window a cut r h ∨ Ordinary a cut r h := by
  constructor
  · rintro ⟨late,hit⟩
    have down := ha.small_down (show 0 < r by omega) (by omega)
    exact classify_down ha (by omega) late down hit
  · rintro (stride | ordinary)
    · exact stride.hit ha
    · exact ordinary.hit ha

/-- Existence of a future hit is equivalent to existence of a successful
prefix test at the cutoff or a later reversal. -/
theorem general_eventual_iff (ha : IsRecaman a) (positive : 0 < h)
    (bound : h ≤ (cut:Int)) :
    (∃ r : Nat, cut < r ∧ a r = h) ↔
    ∃ r : Nat, Window a cut r h ∨ Ordinary a cut r h :=
  exists_congr (fun _ => general_return_iff ha positive bound)

/-- A successful witness certifies first arrival. -/
theorem general_first_hit (ha : IsRecaman a) (positive : 0 < h)
    (bound : h ≤ (cut:Int)) (w : Window a cut r h ∨ Ordinary a cut r h) :
    OpenAt a (r-1) h ∧ a r = h := by
  obtain ⟨late, hit⟩ := (general_return_iff ha positive bound).mpr w
  have down := ha.small_down (show 0 < r by omega) (by omega)
  have fresh := ha.fresh (by omega) down
  rw [hit] at fresh
  exact ⟨fresh,hit⟩

theorem general_time_unique (ha : IsRecaman a) (positive : 0 < h)
    (bound : h ≤ (cut:Int)) {i j : Nat}
    (w1 : Window a cut i h ∨ Ordinary a cut i h)
    (w2 : Window a cut j h ∨ Ordinary a cut j h) : i = j := by
  obtain ⟨o1,e1⟩ := general_first_hit ha positive bound w1
  obtain ⟨o2,e2⟩ := general_first_hit ha positive bound w2
  by_cases lt : i < j
  · exact False.elim (o2.2 i (by omega) e1)
  by_cases gt : j < i
  · exact False.elim (o1.2 j (by omega) e2)
  omega

#print axioms high_wait_iff
#print axioms classify_down
#print axioms general_return_iff
#print axioms general_eventual_iff
#print axioms general_first_hit
#print axioms general_time_unique

end Recaman

/-!
# Five moves following an isolated low hit

The hypotheses concern only the prefix ending at the hit.  These five moves
restore the stride-three search, preserving all earlier low occupancy tests.
-/

namespace Recaman

variable {a : Nat → Int} {s : Nat} {h : Int}

/-- The wall, the occupied left neighbour and the pre-hit position force
three additions.  Two holes in the frozen prefix then force two subtractions. -/
theorem restart (ha : IsRecaman a) (hs : 5 ≤ s) (hp : 0 < h) (hh : h ≤ (s:Int))
    (hx : a s = h) (hm : a (s-1) = h+(s:Int)) (hb : ¬ OpenAt a s (h-1))
    (ho : OpenAt a s (h+2*(s:Int)+2)) (hz : OpenAt a s (h+(s:Int)-3)) :
    a (s+1) = h+(s:Int)+1 ∧ a (s+2) = h+2*(s:Int)+3 ∧
    a (s+3) = h+3*(s:Int)+6 ∧ a (s+4) = h+2*(s:Int)+2 ∧
    a (s+5) = h+(s:Int)-3 := by
  have one : a (s+1) = h+(s:Int)+1 := by
    have e := ha.add s (by
      intro op
      have pos := op.1
      omega)
    omega
  have two : a (s+2) = h+2*(s:Int)+3 := by
    have e := ha.add (s+1) (by
      intro op
      apply hb
      rw [show a (s+1) - (((s+1 : Nat):Int)+1) = h-1 by omega] at op
      exact ⟨op.1, fun i hi => op.2 i (by omega)⟩)
    change a (s+2) = _ at e
    omega
  have three : a (s+3) = h+3*(s:Int)+6 := by
    have e := ha.add (s+2) (by
      intro op
      apply op.2 (s-1) (by omega)
      omega)
    change a (s+3) = _ at e
    omega
  have four : a (s+4) = h+2*(s:Int)+2 := by
    have e := ha.sub (s+3) (by
      rw [show a (s+3) - (((s+3 : Nat):Int)+1) = h+2*(s:Int)+2 by omega]
      apply (open_succ_iff (m := s+2) (by change a (s+3) ≠ _; omega)).mpr
      apply (open_succ_iff (m := s+1) (by change a (s+2) ≠ _; omega)).mpr
      apply (open_succ_iff (m := s) (by omega)).mpr
      exact ho)
    change a (s+4) = _ at e
    omega
  have five : a (s+5) = h+(s:Int)-3 := by
    have e := ha.sub (s+4) (by
      rw [show a (s+4) - (((s+4 : Nat):Int)+1) = h+(s:Int)-3 by omega]
      apply (open_succ_iff (m := s+3) (by change a (s+4) ≠ _; omega)).mpr
      apply (open_succ_iff (m := s+2) (by change a (s+3) ≠ _; omega)).mpr
      apply (open_succ_iff (m := s+1) (by change a (s+2) ≠ _; omega)).mpr
      apply (open_succ_iff (m := s) (by omega)).mpr
      exact ⟨by omega, hz.2⟩)
    change a (s+5) = _ at e
    omega
  exact ⟨one, two, three, four, five⟩

private theorem skipFive {v : Int}
    (n₁ : a (s+1) ≠ v) (n₂ : a (s+2) ≠ v) (n₃ : a (s+3) ≠ v)
    (n₄ : a (s+4) ≠ v) (n₅ : a (s+5) ≠ v) :
    OpenAt a (s+5) v ↔ OpenAt a s v := by
  exact (open_succ_iff (a := a) (m := s+4) (h := v) n₅).trans
    ((open_succ_iff (m := s+3) n₄).trans
    ((open_succ_iff (m := s+2) n₃).trans
    ((open_succ_iff (m := s+1) n₂).trans
    (open_succ_iff (m := s) n₁))))

/-- No position below the fifth landing changes occupancy during the restart. -/
theorem restart_open (ha : IsRecaman a) (hs : 5 ≤ s) (hp : 0 < h) (hh : h ≤ (s:Int))
    (hx : a s = h) (hm : a (s-1) = h+(s:Int)) (hb : ¬ OpenAt a s (h-1))
    (ho : OpenAt a s (h+2*(s:Int)+2)) (hz : OpenAt a s (h+(s:Int)-3))
    {v : Int} (hv : v < h+(s:Int)-3) :
    OpenAt a (s+5) v ↔ OpenAt a s v := by
  obtain ⟨one, two, three, four, five⟩ := restart ha hs hp hh hx hm hb ho hz
  apply skipFive <;> omega

/-- No position strictly between the second and third landings changes occupancy during the restart. -/
theorem restart_high_open (ha : IsRecaman a) (hs : 5 ≤ s) (hp : 0 < h) (hh : h ≤ (s:Int))
    (hx : a s = h) (hm : a (s-1) = h+(s:Int)) (hb : ¬ OpenAt a s (h-1))
    (ho : OpenAt a s (h+2*(s:Int)+2)) (hz : OpenAt a s (h+(s:Int)-3))
    {v : Int} (hv1 : h+2*(s:Int)+3 < v) (hv2 : v < h+3*(s:Int)+6) :
    OpenAt a (s+5) v ↔ OpenAt a s v := by
  obtain ⟨one, two, three, four, five⟩ := restart ha hs hp hh hx hm hb ho hz
  apply skipFive <;> omega

#print axioms restart_high_open
#print axioms restart
#print axioms restart_open

end Recaman

/-!
# Restart and first return

A descending hit at s can predict another hit using only the prefix at r ≤ s.
The time invariant is conditional on the occupancy tests. No hypothesis
specifies a future term of the sequence.
-/

namespace Recaman
variable {a : Nat → Int} {s r k : Nat} {h b v : Int}

def FirstHit (a : Nat → Int) (n : Nat) (b : Int) : Prop :=
  a n = b ∧ ∀ i, i < n → a i ≠ b

/-- A region in which the current prefix and reference prefix agree. -/
def Zone (r s : Nat) (h v : Int) : Prop :=
  v < h ∨ ((s:Int) ≤ v ∧ v ≤ h+(s:Int)-3) ∨
  (h+2*(s:Int)+2 ≤ v ∧ v ≤ 3*(r:Int))

/-- At the first leg r=s. Subsequent states carry just the needed occupancy
agreement. The previous position is part of the history at s. -/
structure State (a : Nat → Int) (r s : Nat) (h : Int) : Prop where
  after : r ≤ s
  atLeast : 5 ≤ s
  pos : 0 < h
  small : h ≤ (s:Int)
  value : a s = h
  previous : a (s-1) = h+(s:Int)
  same : ∀ v, Zone r s h v → (OpenAt a s v ↔ OpenAt a r v)

/-- Every OpenAt below refers to r. The numerical separation condition keeps
the highest landing clear of future tests. -/
structure Guard (a : Nat → Int) (r s : Nat) (h b : Int) (k : Nat) : Prop where
  target : b = h-9-3*(k:Int)
  sep : h+2*(s:Int)+2 ≤ 3*(r:Int)
  blocked : ¬ OpenAt a r (h-1)
  high : OpenAt a r (h+2*(s:Int)+2)
  lows : ∀ j : Nat, j ≤ k → OpenAt a r (h+(s:Int)-3-(j:Int))
  prior : ∀ j : Nat, j < k → ¬ OpenAt a r (h-9-3*(j:Int))
  fresh : OpenAt a r b

theorem Pairs.above (hp : Pairs a s k)
    (hv : a s + (s:Int) + (k:Int) < v) :
    OpenAt a (s+2*k) v ↔ OpenAt a s v := by
  induction k with
  | zero => simp
  | succ k ih =>
    have prev := hp.take (Nat.le_succ k)
    obtain ⟨up,down⟩ := hp k (Nat.lt_succ_self k)
    have hl := prev.low
    have h1 : a (s+2*k+1) ≠ v := by omega
    have h2 : a (s+2*k+1+1) ≠ v := by omega
    rw [show s+2*(k+1) = s+2*k+1+1 by omega,
        open_succ_iff h2, open_succ_iff h1]
    exact ih prev (by omega)

theorem time_law (g : Guard a r s h b k) :
    3*((s+6+2*k : Nat):Int) + 2*b = 3*(s:Int) + 2*h := by
  have := g.target
  omega

/-- Check the exact next first visit and propagate occupancy information to
enable a second forecast at the *same* frozen prefix. -/
theorem cascade (ha : IsRecaman a) (st : State a r s h) (g : Guard a r s h b k) :
    FirstHit a (s+6+2*k) b ∧ State a r (s+6+2*k) b := by
  have hp := g.fresh.1
  have ht := g.target
  have hs := st.atLeast
  have hr := st.after
  have hh := st.small
  have hpos := st.pos
  have hy := g.sep
  have hb : ¬ OpenAt a s (h-1) :=
    fun o => g.blocked ((st.same _ (Or.inl (by omega))).mp o)
  have ho := (st.same _ (Or.inr (Or.inr ⟨Int.le_refl _,hy⟩))).mpr g.high
  have lows : ∀ j : Nat, j ≤ k → OpenAt a s (h+(s:Int)-3-(j:Int)) := by
    intro j hj
    exact (st.same _ (Or.inr (Or.inl ⟨by omega,by omega⟩))).mpr (g.lows j hj)
  have hz : OpenAt a s (h+(s:Int)-3) := by simpa using lows 0 (Nat.zero_le _)
  have hf := (restart ha hs hpos hh st.value st.previous hb ho hz).2.2.2.2
  have loweq := @restart_open a s h ha hs hpos hh st.value st.previous hb ho hz
  have heq := @restart_high_open a s h ha hs hpos hh st.value st.previous hb ho hz
  have gate : Gate a (s+5) k b := by
    refine ⟨?_,by unfold q; omega,?_⟩
    · intro j hj
      have eq1 : q a (s+5) j = h-9-3*(j:Int) := by unfold q; omega
      have eq2 : p a (s+5) j = h+(s:Int)-3-((j+1 : Nat):Int) := by unfold p; omega
      rw [eq1,eq2,@loweq (h-9-3*(j:Int)) (by omega),@loweq (h+(s:Int)-3-((j+1 : Nat):Int)) (by omega)]
      exact ⟨fun o => g.prior j hj ((st.same _ (Or.inl (by omega))).mp o), lows _ hj⟩
    · exact (@loweq b (by omega)).mpr ((st.same b (Or.inl (by omega))).mpr g.fresh)
  obtain ⟨pairs, land, sub⟩ := (gate_iff ha).mp gate
  have free := (ha.sub_iff (s+5+2*k)).mp (land.trans sub)
  rw [← sub] at free
  have last : s+6+2*k = s+5+2*k+1 := by omega
  rw [last]
  refine ⟨⟨land,fun i hi => free.2 i (by omega)⟩,?_,?_,hp,?_,land,?_,?_⟩
  · omega
  · omega
  · omega
  · rw [Nat.add_sub_cancel]
    omega
  · intro v hv
    unfold Zone at hv
    rw [open_succ_iff (show a (s+5+2*k+1) ≠ v by omega)]
    rcases hv with h1 | ⟨h1,h2⟩ | ⟨h1,h2⟩
    · exact (pairs.freeze (by omega)).trans ((@loweq v (by omega)).trans
        (st.same _ (Or.inl (by omega))))
    · exact (pairs.freeze (by omega)).trans ((@loweq v (by omega)).trans
        (st.same _ (Or.inr (Or.inl ⟨by omega,by omega⟩))))
    · exact (pairs.above (by omega)).trans ((@heq v (by omega) (by omega)).trans
        (st.same _ (Or.inr (Or.inr ⟨by omega,by omega⟩))))

#print axioms time_law
#print axioms cascade
end Recaman

/-!
# The five recorded first hits from a single prefix
The first theorem for the canonical orbit needs only the local isolation
hypotheses. The second requires the arithmetic and occupancy facts in Snapshot.
The compiled check in FiveHits.lean establishes them via certificate_sound.
-/
namespace Recaman

theorem any_target {cut r : Nat} {h : Int} (positive : 0 < h) (bound : h ≤ (cut:Int)) :
    (cut < r ∧ canon r = h) ↔ Window canon cut r h ∨ Ordinary canon cut r h :=
  general_return_iff canon_isRecaman positive bound

#print axioms any_target

theorem canonical_return {cut : Nat} {h : Int} (iso : Isolated canon cut h) :
    (∃ n, cut < n ∧ canon n = h) ↔
    ∃ s, Start canon cut s ∧ ((Down canon s ∧ Opportunity canon s h) ∨
      (Up canon s ∧ ∃ k, HighGate canon s k h)) :=
  isolated_return_iff canon_isRecaman iso

abbrev origin : Nat := 394178473627800

/-- All history queries are for the *same* origin, including the later legs. -/
structure Snapshot (a : Nat → Int) : Prop where
  initial : a origin = 11682
  previous : a (origin-1) = 394178473639482
  g1 : Guard a origin origin 11682 9168 835
  g2 : Guard a origin 394178473629476 9168 8076 361
  g3 : Guard a origin 394178473630204 8076 2991 1692
  g4 : Guard a origin 394178473633594 2991 2520 154
  g5 : Guard a origin 394178473633908 2520 2406 35

theorem five_from_one_prefix (pre : Snapshot canon) :
    FirstHit canon 394178473629476 9168 ∧
    FirstHit canon 394178473630204 8076 ∧
    FirstHit canon 394178473633594 2991 ∧
    FirstHit canon 394178473633908 2520 ∧
    FirstHit canon 394178473633984 2406 := by
  have start : State canon origin origin 11682 :=
    ⟨Nat.le_refl _, by decide, by decide, by decide, pre.initial, pre.previous, fun _ _ => Iff.rfl⟩
  obtain ⟨a,st1⟩ := cascade canon_isRecaman start pre.g1
  obtain ⟨b,st2⟩ := cascade canon_isRecaman st1 pre.g2
  obtain ⟨c,st3⟩ := cascade canon_isRecaman st2 pre.g3
  obtain ⟨d,st4⟩ := cascade canon_isRecaman st3 pre.g4
  obtain ⟨e,_⟩ := cascade canon_isRecaman st4 pre.g5
  exact ⟨a,b,c,d,e⟩

example : canon 23 = 18 := by decide +kernel
#print axioms canonical_return
#print axioms five_from_one_prefix
end Recaman
