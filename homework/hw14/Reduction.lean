/-!
# LambdaLean.Reduction

定義無型別 Lambda Calculus 的單步 β-化約與多步化約。
-/

import LambdaLean.Syntax

namespace LambdaLean

open Term

/-- 單步化約：可在應用式的函數、參數，以及 lambda 的主體內進行 β-化約。 -/
inductive Step : Term → Term → Prop where
  | beta (body argument : Term) :
      Step (.app (.lam body) argument) (substTop argument body)
  | appLeft {f f' a : Term} :
      Step f f' → Step (.app f a) (.app f' a)
  | appRight {f a a' : Term} :
      Step a a' → Step (.app f a) (.app f a')
  | underLam {body body' : Term} :
      Step body body' → Step (.lam body) (.lam body')

/-- 零步或多步化約：可由任意有限條單步化約串接而成。 -/
inductive MultiStep : Term → Term → Prop where
  | refl (t : Term) : MultiStep t t
  | tail {a b c : Term} :
      Step a b → MultiStep b c → MultiStep a c

end LambdaLean
