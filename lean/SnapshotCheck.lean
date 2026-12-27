import Runner

/-!
# Recover the five-leg snapshot from a checked interval cursor

Only the time, the current value and the interval tree are read. The preceding
value follows from the recurrence. All five legs query the same tree.
-/
namespace Recaman.Jump

private def freeAt (t : Tree) (v : Int) : Bool :=
  decide (0 < v) && (t.filled v == 0)

private def testGuard (t : Tree) (s : Nat) (h b : Int) (k : Nat) : Bool :=
  (b == h - 9 - 3*(k : Int)) &&
  decide (h + 2*(s : Int) + 2 ≤ 3*(origin : Int)) &&
  !freeAt t (h - 1) &&
  freeAt t (h + 2*(s : Int) + 2) &&
  (List.range (k+1)).all (fun j => freeAt t (h + (s : Int) - 3 - (j : Int))) &&
  (List.range k).all (fun j => !freeAt t (h - 9 - 3*(j : Int))) &&
  freeAt t b

/-- A run that ran out of fuel before the origin cannot pass this check. -/
def accepts (s : Cursor) : Bool :=
  (s.n == origin) && (s.x == 11682) &&
  testGuard s.tree origin 11682 9168 835 &&
  testGuard s.tree 394178473629476 9168 8076 361 &&
  testGuard s.tree 394178473630204 8076 2991 1692 &&
  testGuard s.tree 394178473633594 2991 2520 154 &&
  testGuard s.tree 394178473633908 2520 2406 35

/-- Stop at the common origin. The subsequent landings follow by the cascade theorem. -/
def certificate (fuel : Nat) : Bool := accepts (check fuel origin)

private theorem testGuard_sound {t : Tree}
    (ok : ∀ v, freeAt t v = true ↔ OpenAt canon origin v)
    {s : Nat} {h b : Int} {k : Nat} (test : testGuard t s h b k = true) :
    Guard canon origin s h b k := by
  simp only [testGuard, Bool.and_eq_true, beq_iff_eq, decide_eq_true_iff, List.all_eq_true,
    List.mem_range, Nat.lt_succ_iff, Bool.not_eq_true', Bool.eq_false_iff, ne_eq, ok] at test
  obtain ⟨⟨⟨⟨⟨⟨target, sep⟩, blocked⟩, high⟩, lows⟩, prior⟩, fresh⟩ := test
  exact ⟨target, sep, blocked, high, lows, prior, fresh⟩

theorem accepts_sound (s : Cursor) (hs : Valid s) (h : accepts s = true) : Snapshot canon := by
  simp only [accepts, Bool.and_eq_true, beq_iff_eq] at h
  obtain ⟨⟨⟨⟨⟨⟨time, value⟩, g1⟩, g2⟩, g3⟩, g4⟩, g5⟩ := h
  obtain ⟨wf, position, history⟩ := hs
  rw [time] at position history
  have initial := position.trans value
  have down := canon_isRecaman.small_down (i := origin) (by decide) (by rw [initial]; decide)
  unfold Down at down
  rw [initial] at down
  have prev : canon (origin-1) = 394178473639482 := by
    unfold origin at down ⊢
    omega
  have ok (v : Int) : freeAt s.tree v = true ↔ OpenAt canon origin v := by
    rw [history v]
    simp only [freeAt, Bool.and_eq_true, beq_iff_eq, decide_eq_true_iff, Tree.filled_zero wf]
  exact ⟨initial, prev, testGuard_sound ok g1, testGuard_sound ok g2, testGuard_sound ok g3,
    testGuard_sound ok g4, testGuard_sound ok g5⟩

theorem certificate_sound {fuel : Nat} (h : certificate fuel = true) : Snapshot canon :=
  accepts_sound _ (check_valid fuel origin) h

#print axioms accepts_sound
#print axioms certificate_sound

end Recaman.Jump
