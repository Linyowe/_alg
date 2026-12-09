/-!
# LambdaLean.Examples

本檔把語法和化約規則組合起來，提供可由 Lean 編譯器檢查的測試定理。
-/

import LambdaLean.Reduction

namespace LambdaLean

open Term

/-- I = λ.0，恆等函數。 -/
def identity : Term := .lam (.var 0)

/-- K = λ.λ.1，取第一個參數的常數函數。 -/
def constant : Term := .lam (.lam (.var 1))

/-- Church numeral 0 = λf.λx.x。 -/
def churchZero : Term := .lam (.lam (.var 0))

/-- Church numeral 1 = λf.λx.f x。 -/
def churchOne : Term := .lam (.lam (.app (.var 1) (.var 0)))

/-! ## 可由 Lean 核心檢查的定理 -/

/-- 恆等函數套用任何項，都能一步 β-化約成該項。 -/
theorem identity_beta (argument : Term) :
    Step (.app identity argument) argument := by
  simpa [identity, substTop_var_zero] using (Step.beta (.var 0) argument)

/-- K 套用第一個參數後，會化約成一個等待第二個參數的 lambda。 -/
theorem constant_first_beta (a b : Term) :
    Step (.app (.app constant a) b) (.app (.lam (shiftUp 1 0 a)) b) := by
  apply Step.appLeft
  simpa [constant, substTop_lam_var_one] using
    (Step.beta (.lam (.var 1)) a)

/-- 內層的恆等函數也可以先化約，證明化約規則能進入應用式的參數。 -/
theorem identity_inside_argument (argument : Term) :
    Step (.app identity (.app identity argument)) (.app identity argument) := by
  simpa [identity, substTop_var_zero] using
    (Step.appRight (Step.beta (.var 0) argument))

/-- 連續兩次使用恆等函數，經過兩步化約後得到原始參數。 -/
theorem identity_twice (argument : Term) :
    MultiStep (.app identity (.app identity argument)) argument := by
  apply MultiStep.tail (identity_inside_argument argument)
  exact MultiStep.tail (identity_beta argument) (MultiStep.refl argument)

/-! ## 編譯期測試

這些 example 沒有提供 `sorry`；每個證明都必須由 Lean 核心檢查通過。
-/

example (t : Term) : shiftUp 0 0 t = t := shiftUp_zero 0 t
example (t : Term) : substTop t (.var 0) = t := substTop_var_zero t
example (t : Term) : Step (.app identity t) t := identity_beta t
example (t : Term) : MultiStep (.app identity (.app identity t)) t := identity_twice t

end LambdaLean
