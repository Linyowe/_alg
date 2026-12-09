import LambdaLean

open LambdaLean

/-- 簡單的專案展示程式；主要驗證工作由 Lean 編譯期定理完成。 -/
def main : IO Unit := do
  IO.println "Lambda Calculus in Lean 4"
  IO.println "Identity combinator I:"
  IO.println (reprStr identity)
  IO.println "Constant combinator K:"
  IO.println (reprStr constant)
  IO.println "Church numeral 0:"
  IO.println (reprStr churchZero)
  IO.println "Church numeral 1:"
  IO.println (reprStr churchOne)
  IO.println "Build the project with `lake build` to check all proofs."
