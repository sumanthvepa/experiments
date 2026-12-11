import Lean

namespace ConsultingContract

def fixedFee : Nat := 5000
def curePeriod : Nat := 15

-- Clause 3, original. Both inputs are aggregate amounts in whole pounds.
def liabilityOriginal (ordinaryDamages reimbursement : Nat) : Nat :=
  min ordinaryDamages fixedFee + reimbursement

-- Clause 3, proposed replacement. The cap applies to the combined amount.
def liabilityRevised (ordinaryDamages reimbursement : Nat) : Nat :=
  min (ordinaryDamages + reimbursement) fixedFee

theorem originalExample : liabilityOriginal 4000 2000 = 6000 := by
  decide

theorem originalDoesNotGuaranteeCap :
    ¬ (∀ ordinaryDamages reimbursement,
      liabilityOriginal ordinaryDamages reimbursement ≤ fixedFee) := by
  intro cap
  have aboveCap : fixedFee < liabilityOriginal 4000 2000 := by decide
  exact Nat.not_lt_of_ge (cap 4000 2000) aboveCap

theorem revisedGuaranteesCap (ordinaryDamages reimbursement : Nat) :
    liabilityRevised ordinaryDamages reimbursement ≤ fixedFee := by
  exact Nat.min_le_right (ordinaryDamages + reimbursement) fixedFee

theorem revisedPaysInFullWithinCap (ordinaryDamages reimbursement : Nat)
    (withinCap : ordinaryDamages + reimbursement ≤ fixedFee) :
    liabilityRevised ordinaryDamages reimbursement = ordinaryDamages + reimbursement := by
  exact Nat.min_eq_left withinCap

-- Clause 2. The notice date belongs to the party seeking to terminate.
def MayTerminate (noticeDay today : Nat) (breachCured : Bool) : Prop :=
  noticeDay + curePeriod ≤ today ∧ breachCured = false

theorem cannotTerminateEarly (noticeDay today : Nat) (breachCured : Bool)
    (stillInCurePeriod : today < noticeDay + curePeriod) :
    ¬ MayTerminate noticeDay today breachCured := by
  intro permission
  exact Nat.not_lt_of_ge permission.1 stillInCurePeriod

theorem mayTerminateOnFirstEligibleDay (noticeDay : Nat) :
    MayTerminate noticeDay (noticeDay + curePeriod) false := by
  exact ⟨Nat.le_refl _, rfl⟩

theorem cannotTerminateAfterCure (noticeDay today : Nat) :
    ¬ MayTerminate noticeDay today true := by
  simp [MayTerminate]

example : ¬ MayTerminate 10 24 false := by
  exact cannotTerminateEarly 10 24 false (by decide)

example : MayTerminate 10 25 false :=
  mayTerminateOnFirstEligibleDay 10

#print axioms originalDoesNotGuaranteeCap
#print axioms revisedGuaranteesCap
#print axioms revisedPaysInFullWithinCap
#print axioms cannotTerminateEarly
#print axioms mayTerminateOnFirstEligibleDay
#print axioms cannotTerminateAfterCure

end ConsultingContract
