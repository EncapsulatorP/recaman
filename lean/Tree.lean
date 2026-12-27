import Std
/-!
# Finite sets of integers as trees of closed intervals
The cached height and rotations are only for performance. Correctness needs
disjoint, ordered intervals but no hypothesis on height or balance.
-/
namespace Recaman.Jump
inductive Tree where
  | empty
  | node (h : Nat) (l : Tree) (a b : Int) (r : Tree)

namespace Tree
@[inline] def height : Tree → Nat
  | .empty => 0
  | .node h _ _ _ _ => h

@[inline] def mk (l : Tree) (a b : Int) (r : Tree) : Tree :=
  .node (max l.height r.height + 1) l a b r

def balance (l : Tree) (a b : Int) (r : Tree) : Tree :=
  if l.height > r.height + 1 then
    match l with
    | .empty => mk l a b r
    | .node _ u c d v =>
      if v.height > u.height then
        match v with
        | .empty => mk l a b r
        | .node _ x e f y => mk (mk u c d x) e f (mk y a b r)
      else mk u c d (mk v a b r)
  else if r.height > l.height + 1 then
    match r with
    | .empty => mk l a b r
    | .node _ v c d u =>
      if v.height > u.height then
        match v with
        | .empty => mk l a b r
        | .node _ x e f y => mk (mk l a b x) e f (mk y c d u)
      else mk (mk l a b v) c d u
  else mk l a b r

/-- Absorb the part at or above z, possibly extending the cut down. -/
def cutL (t : Tree) (z : Int) : Tree × Int :=
  match t with
  | .empty => (.empty, z)
  | .node _ l a b r =>
    if z ≤ a then cutL l z
    else if z ≤ b+1 then (l, a)
    else
      let p := cutL r z
      (balance l a b p.1, p.2)

def cutR (t : Tree) (z : Int) : Tree × Int :=
  match t with
  | .empty => (.empty, z)
  | .node _ l a b r =>
    if b ≤ z then cutR r z
    else if a-1 ≤ z then (r, b)
    else
      let p := cutR l z
      (balance p.1 a b r, p.2)

/-- Insert a whole closed interval, coalescing any spans it covers. -/
def mark (t : Tree) (lo hi : Int) : Tree :=
  match t with
  | .empty => mk .empty lo hi .empty
  | .node _ l a b r =>
    if hi+1 < a then balance (mark l lo hi) a b r
    else if b+1 < lo then balance l a b (mark r lo hi)
    else
      let u := if lo < a then cutL l lo else (l,a)
      let v := if b < hi then cutR r hi else (r,b)
      balance u.1 u.2 v.2 v.1

/-- Predecessor strictly below x with zero as a floor for the gap test. -/
def pred (t : Tree) (x : Int) : Int :=
  match t with
  | .empty => 0
  | .node _ l a b r =>
    if x ≤ a then pred l x
    else if x ≤ b then x-1
    else max b (pred r x)

@[inline] def gap (t : Tree) (x : Int) : Nat := (x - 1 - max 0 (pred t x)).toNat

/-- Number of known occupied positions down from x in the span containing x. -/
def filled (t : Tree) (x : Int) : Nat :=
  match t with
  | .empty => 0
  | .node _ l a b r =>
    if x < a then filled l x
    else if b < x then filled r x
    else (x-a+1).toNat

def Has : Tree → Int → Prop
  | .empty, _ => False
  | .node _ l a b r, v => l.Has v ∨ (a ≤ v ∧ v ≤ b) ∨ r.Has v

def WF : Tree → Prop
  | .empty => True
  | .node _ l a b r => l.WF ∧ r.WF ∧ a ≤ b ∧
      (∀ v, l.Has v → v < a) ∧ (∀ v, r.Has v → b < v)

theorem empty_wf : empty.WF := trivial
theorem empty_has (x : Int) : ¬ empty.Has x := by simp [Has]


/-- Rotations preserve the represented set, regardless of the cached heights. -/
theorem balance_has (l : Tree) (a b : Int) (r : Tree) (v : Int) :
    (balance l a b r).Has v ↔ l.Has v ∨ (a ≤ v ∧ v ≤ b) ∨ r.Has v := by
  unfold balance
  repeat' split
  all_goals simp only [mk, Has, or_assoc]

/-- One rotation preserves the ordered partition of the underlying integers. -/
private theorem rotate_wf {l m r : Tree} {a b c d : Int} :
    (mk (mk l a b m) c d r).WF ↔ (mk l a b (mk m c d r)).WF := by
  simp only [mk, WF, Has, or_imp, forall_and]
  constructor
  · rintro ⟨⟨wl, wm, ab, la, bm⟩, wr, cd, ⟨_, mid, mc⟩, dr⟩
    have bc := mid b ⟨ab, Int.le_refl _⟩
    refine ⟨wl, ⟨wm, wr, cd, mc, dr⟩, ab, la, bm, ?_, ?_⟩
    · intro v hv; omega
    · intro v hv; have := dr v hv; omega
  · rintro ⟨wl, ⟨wm, wr, cd, mc, dr⟩, ab, la, bm, mid, _⟩
    have bc := mid c ⟨Int.le_refl _, cd⟩
    refine ⟨⟨wl, wm, ab, la, bm⟩, wr, cd, ⟨?_, ?_, mc⟩, dr⟩
    · intro v hv; have := la v hv; omega
    · intro v hv; omega

theorem balance_wf {l r : Tree} {a b : Int} (hw : (mk l a b r).WF) :
    (balance l a b r).WF := by
  unfold balance
  repeat' first | exact hw | split
  · apply rotate_wf.mp
    rw [mk, WF, rotate_wf]
    simpa only [mk, WF, Has, or_assoc] using hw
  · apply rotate_wf.mp
    simpa only [mk, WF, Has] using hw
  · apply rotate_wf.mpr
    rw [mk, WF, ← rotate_wf]
    simpa only [mk, WF, Has, or_assoc] using hw
  · apply rotate_wf.mpr
    simpa only [mk, WF, Has] using hw


/-- Cutting at z on the left retains the lower part of the union. The
discarded portion is accounted for exactly by the ray from the new cut. -/
private def LeftCut (t : Tree) (z : Int) (p : Tree × Int) : Prop :=
  p.1.WF ∧ p.2 ≤ z ∧ (∀ v, p.1.Has v → v < p.2) ∧
    (∀ v, (p.1.Has v ∨ p.2 ≤ v) ↔ (t.Has v ∨ z ≤ v))

private theorem cutL_spec {t : Tree} (hw : t.WF) (z : Int) :
    LeftCut t z (cutL t z) := by
  induction t with
  | empty => exact ⟨empty_wf, Int.le_refl _, fun _ h => False.elim h, fun _ => Iff.rfl⟩
  | node h l a b r il ir =>
    obtain ⟨wl, wr, ab, left, right⟩ := hw
    rw [cutL]
    split
    · obtain ⟨wf, le, bd, eq⟩ := il wl
      refine ⟨wf, le, bd, ?_⟩
      intro v
      rw [eq v, Has]
      constructor
      · rintro (hl | hz)
        · exact .inl (.inl hl)
        · exact .inr hz
      · rintro ((hl | inside | hr) | hz)
        · exact .inl hl
        · exact .inr (by omega)
        · have := right v hr
          exact .inr (by omega)
        · exact .inr hz
    · split
      · refine ⟨wl, by simp; omega, left, ?_⟩
        intro v
        simp only [Has]
        constructor
        · rintro (hl | ha)
          · exact .inl (.inl hl)
          · by_cases hv : b < v
            · exact .inr (by omega)
            · exact .inl (.inr (.inl ⟨ha, by omega⟩))
        · rintro ((hl | inside | hr) | hz)
          · exact .inl hl
          · exact .inr inside.1
          · have := right v hr
            exact .inr (by omega)
          · exact .inr (by omega)
      · obtain ⟨wf, le, bd, eq⟩ := ir wr
        have mid : b < (cutL r z).2 := by
          apply Classical.byContradiction
          intro hb
          rcases (eq b).mp (.inr (by omega)) with hr | hz
          · have := right b hr
            omega
          · omega
        have w : (mk l a b (cutL r z).1).WF := by
          refine ⟨wl, wf, ab, left, ?_⟩
          intro v hv
          have := bd v hv
          rcases (eq v).mp (.inl hv) with hr | hz
          · exact right v hr
          · omega
        refine ⟨balance_wf w, le, ?_, ?_⟩
        · intro v hv
          simp only [balance_has] at hv
          rcases hv with hl | inside | hr
          · have := left v hl
            simp only
            omega
          · simp only
            omega
          · exact bd v hr
        · intro v
          simp only [balance_has, Has, or_assoc, eq v]

private def RightCut (t : Tree) (z : Int) (p : Tree × Int) : Prop :=
  p.1.WF ∧ z ≤ p.2 ∧ (∀ v, p.1.Has v → p.2 < v) ∧
    (∀ v, (p.1.Has v ∨ v ≤ p.2) ↔ (t.Has v ∨ v ≤ z))

private theorem cutR_spec {t : Tree} (hw : t.WF) (z : Int) :
    RightCut t z (cutR t z) := by
  induction t with
  | empty => exact ⟨empty_wf, Int.le_refl _, fun _ h => False.elim h, fun _ => Iff.rfl⟩
  | node h l a b r il ir =>
    obtain ⟨wl, wr, ab, left, right⟩ := hw
    rw [cutR]
    split
    · obtain ⟨wf, le, bd, eq⟩ := ir wr
      refine ⟨wf, le, bd, ?_⟩
      intro v
      rw [eq v, Has]
      constructor
      · rintro (hr | hz)
        · exact .inl (.inr (.inr hr))
        · exact .inr hz
      · rintro ((hl | inside | hr) | hz)
        · have := left v hl
          exact .inr (by omega)
        · exact .inr (by omega)
        · exact .inl hr
        · exact .inr hz
    · split
      · refine ⟨wr, by simp; omega, right, ?_⟩
        intro v
        simp only [Has]
        constructor
        · rintro (hr | hb)
          · exact .inl (.inr (.inr hr))
          · by_cases hv : v < a
            · exact .inr (by omega)
            · exact .inl (.inr (.inl ⟨by omega, hb⟩))
        · rintro ((hl | inside | hr) | hz)
          · have := left v hl
            exact .inr (by omega)
          · exact .inr inside.2
          · exact .inl hr
          · exact .inr (by omega)
      · obtain ⟨wf, le, bd, eq⟩ := il wl
        have mid : (cutR l z).2 < a := by
          apply Classical.byContradiction
          intro hb
          rcases (eq a).mp (.inr (by omega)) with hl | hz
          · have := left a hl
            omega
          · omega
        have w : (mk (cutR l z).1 a b r).WF := by
          refine ⟨wf, wr, ab, ?_, right⟩
          intro v hv
          have := bd v hv
          rcases (eq v).mp (.inl hv) with hl | hz
          · exact left v hl
          · omega
        refine ⟨balance_wf w, le, ?_, ?_⟩
        · intro v hv
          simp only [balance_has] at hv
          rcases hv with hl | inside | hr
          · exact bd v hl
          · simp only
            omega
          · have := right v hr
            simp only
            omega
        · intro v
          simp only [balance_has, Has]
          specialize eq v
          exact (or_right_comm.trans ((or_congr eq Iff.rfl).trans or_right_comm))

/-- Exactly two cuts are needed when the new span touches or overlaps the root. -/
private theorem merge_spec {l r : Tree} {a b lo hi : Int} {u v : Tree × Int}
    (left : ∀ v, l.Has v → v < a) (right : ∀ v, r.Has v → b < v)
    (ab : a ≤ b) (after : a ≤ hi+1) (before : lo ≤ b+1)
    (ll : LeftCut l (min lo a) u) (rr : RightCut r (max hi b) v) :
    (balance u.1 u.2 v.2 v.1).WF ∧
    ∀ i, (balance u.1 u.2 v.2 v.1).Has i ↔
      (l.Has i ∨ (a ≤ i ∧ i ≤ b) ∨ r.Has i) ∨ (lo ≤ i ∧ i ≤ hi) := by
  obtain ⟨ul, cl, lb, lq⟩ := ll
  obtain ⟨vr, dr, rb, rq⟩ := rr
  refine ⟨balance_wf ⟨ul, vr, by omega, lb, rb⟩, ?_⟩
  intro i
  rw [balance_has]
  have eq₁ := lq i
  have eq₂ := rq i
  by_cases lhs : u.1.Has i
  · have := lb i lhs
    rcases eq₁.mp (.inl lhs) with hl | hi'
    · simp [lhs, hl]
    · omega
  by_cases rhs : v.1.Has i
  · have := rb i rhs
    rcases eq₂.mp (.inl rhs) with hr | hi'
    · simp [rhs, hr]
    · omega
  simp only [lhs, rhs, false_or, or_false] at eq₁ eq₂ ⊢
  rw [eq₁, eq₂]
  constructor
  · rintro ⟨hl | lt, hr | gt⟩
    · exact .inl (.inl hl)
    · exact .inl (.inl hl)
    · exact .inl (.inr (.inr hr))
    · by_cases inside : a ≤ i ∧ i ≤ b
      · exact .inl (.inr (.inl inside))
      · exact .inr (by omega)
  · rintro ((hl | inside | hr) | hw)
    · have := left i hl
      exact ⟨.inl hl, .inr (by omega)⟩
    · exact ⟨.inr (by omega), .inr (by omega)⟩
    · have := right i hr
      exact ⟨.inr (by omega), .inl hr⟩
    · exact ⟨.inr (by omega), .inr (by omega)⟩

private theorem mark_spec {t : Tree} (hw : t.WF) {lo hi : Int} (bounds : lo ≤ hi) :
    (t.mark lo hi).WF ∧ ∀ v, (t.mark lo hi).Has v ↔ t.Has v ∨ (lo ≤ v ∧ v ≤ hi) := by
  induction t with
  | empty =>
    simp only [mark, mk, WF, Has, bounds, implies_true, false_implies, forall_const,
      false_or, or_false, and_self]
  | node h l a b r il ir =>
    obtain ⟨wl, wr, ab, left, right⟩ := hw
    rw [mark]
    split
    · obtain ⟨w, eq⟩ := il wl
      refine ⟨balance_wf ⟨w, wr, ab, ?_, right⟩, ?_⟩
      · intro i he
        rcases (eq i).mp he with hl | inside
        · exact left i hl
        · omega
      · intro i
        rw [balance_has, eq i, Has]
        exact or_right_comm
    · split
      · obtain ⟨w, eq⟩ := ir wr
        refine ⟨balance_wf ⟨wl, w, ab, left, ?_⟩, ?_⟩
        · intro i he
          rcases (eq i).mp he with hr | inside
          · exact right i hr
          · omega
        · intro i
          simp only [balance_has, eq i, Has, or_assoc]
      · have ll : LeftCut l (min lo a) (if lo < a then cutL l lo else (l,a)) := by
          split
          · rw [show min lo a = lo by omega]
            exact cutL_spec wl lo
          · rw [show min lo a = a by omega]
            exact ⟨wl, Int.le_refl _, left, fun _ => Iff.rfl⟩
        have rr : RightCut r (max hi b) (if b < hi then cutR r hi else (r,b)) := by
          split
          · rw [show max hi b = hi by omega]
            exact cutR_spec wr hi
          · rw [show max hi b = b by omega]
            exact ⟨wr, Int.le_refl _, right, fun _ => Iff.rfl⟩
        simpa only [Has] using merge_spec left right ab (by omega) (by omega) ll rr

theorem mark_wf {t : Tree} (hw : t.WF) {l r : Int} (hlr : l ≤ r) :
    (t.mark l r).WF := (mark_spec hw hlr).1

theorem mark_has {t : Tree} (hw : t.WF) {l r : Int} (hlr : l ≤ r) (v : Int) :
    (t.mark l r).Has v ↔ t.Has v ∨ (l ≤ v ∧ v ≤ r) := (mark_spec hw hlr).2 v

/-- Every occupied candidate below x lies at or below the computed predecessor. -/
private theorem le_pred {t : Tree} (hw : t.WF) {x v : Int}
    (hv : t.Has v) (lt : v < x) : v ≤ t.pred x := by
  induction t with
  | empty => exact (empty_has _ hv).elim
  | node h l a b r il ir =>
    obtain ⟨wl, wr, ab, left, right⟩ := hw
    rw [Has] at hv
    rw [pred]
    split
    · rcases hv with inL | inside | inR
      · exact il wl inL
      · omega
      · have := right v inR
        omega
    · split
      · omega
      · rcases hv with inL | inside | inR
        · have := left v inL
          omega
        · omega
        · have := ir wr inR
          omega

theorem gap_spec {t : Tree} (hw : t.WF) (x : Int) (j : Nat) (hj : j < t.gap x) :
    0 < x - 1 - (j:Int) ∧ ¬ t.Has (x - 1 - (j:Int)) := by
  unfold gap at hj
  refine ⟨by omega, ?_⟩
  intro hv
  have := le_pred hw (x := x) hv (by omega)
  omega

theorem filled_spec {t : Tree} (hw : t.WF) (x v : Int)
    (h1 : x - (t.filled x : Int) < v) (h2 : v ≤ x) : t.Has v := by
  induction t with
  | empty => rw [filled] at h1; omega
  | node h l a b r il ir =>
    obtain ⟨wl, wr, _⟩ := hw
    rw [Has]
    rw [filled] at h1
    split at h1
    · exact Or.inl (il wl h1)
    · split at h1
      · exact Or.inr (Or.inr (ir wr h1))
      · exact Or.inr (Or.inl (by omega))

theorem filled_zero {t : Tree} (hw : t.WF) (x : Int) : t.filled x = 0 ↔ ¬ t.Has x := by
  constructor
  · induction t with
    | empty => exact fun _ => empty_has x
    | node h l a b r il ir =>
      obtain ⟨wl, wr, ab, left, right⟩ := hw
      rw [Has, filled]
      intro zero has
      split at zero
      · rcases has with inL | inside | inR
        · exact il wl zero inL
        · omega
        · have := right x inR
          omega
      · split at zero
        · rcases has with inL | inside | inR
          · have := left x inL
            omega
          · omega
          · exact ir wr zero inR
        · omega
  · intro miss
    by_cases nz : t.filled x = 0
    · exact nz
    · exact (miss (filled_spec hw x x (by omega) (Int.le_refl x))).elim

#print axioms mark_has
#print axioms mark_wf
#print axioms gap_spec
#print axioms filled_spec
#print axioms filled_zero

end Tree
end Recaman.Jump
