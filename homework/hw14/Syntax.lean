/-!
# LambdaLean.Syntax

用 De Bruijn 索引表示無型別 Lambda Calculus 的語法，並定義索引位移與代換。
本檔只使用 Lean core，不依賴 Mathlib。
-/

namespace LambdaLean

/-- 無型別 Lambda Calculus 的項（term）。

* `var n`：第 n 層的變數；`var 0` 表示最近一層的綁定變數。
* `app f a`：函數應用（f a）。
* `lam body`：λ 抽象（λ.body）。

使用 De Bruijn 索引，因此不需要另外處理變數名稱與 α-轉換。
-/
inductive Term where
  | var : Nat → Term
  | app : Term → Term → Term
  | lam : Term → Term
  deriving Repr, DecidableEq

open Term

/-- 將自由變數索引向上移動 amount。cutoff 以下的索引屬於內層綁定，不移動。 -/
def shiftUp (amount cutoff : Nat) : Term → Term
  | .var k =>
      if cutoff ≤ k then .var (k + amount) else .var k
  | .app f a => .app (shiftUp amount cutoff f) (shiftUp amount cutoff a)
  | .lam body => .lam (shiftUp amount (cutoff + 1) body)

/-- 移除一層外部綁定時，將 cutoff 以上（含 cutoff）的索引向下移一格。 -/
def shiftDown (cutoff : Nat) : Term → Term
  | .var k =>
      if cutoff ≤ k then .var (k - 1) else .var k
  | .app f a => .app (shiftDown cutoff f) (shiftDown cutoff a)
  | .lam body => .lam (shiftDown (cutoff + 1) body)

/-- 將第 index 個自由變數以 replacement 取代。

進入 lambda 的作用域時，replacement 必須先上移一格，避免其中的自由變數
被新加入的 lambda 錯誤捕捉。
-/
def subst (index : Nat) (replacement : Term) : Term → Term
  | .var k => if k = index then replacement else .var k
  | .app f a => .app (subst index replacement f) (subst index replacement a)
  | .lam body => .lam (subst (index + 1) (shiftUp 1 0 replacement) body)

/-- β-化約時使用的頂層代換：先上移參數、代換最外層變數，再移除最外層綁定。 -/
def substTop (replacement body : Term) : Term :=
  shiftDown 0 (subst 0 (shiftUp 1 0 replacement) body)

/-! ## 基本定理：索引位移的性質 -/

/-- 上移零格不改變任何項。 -/
theorem shiftUp_zero (cutoff : Nat) (t : Term) :
    shiftUp 0 cutoff t = t := by
  induction t generalizing cutoff with
  | var k =>
      simp [shiftUp]
  | app f a ihf iha =>
      simp [shiftUp, ihf, iha]
  | lam body ih =>
      simp [shiftUp, ih]

/-- 在相同 cutoff 下，先上移一格再下移一格會回到原項。 -/
theorem shiftDown_shiftUp_same (cutoff : Nat) (t : Term) :
    shiftDown cutoff (shiftUp 1 cutoff t) = t := by
  induction t generalizing cutoff with
  | var k =>
      by_cases h : cutoff ≤ k
      · have h' : cutoff ≤ k + 1 := Nat.le_trans h (Nat.le_succ k)
        simp [shiftUp, shiftDown, h, h']
      · simp [shiftUp, shiftDown, h]
  | app f a ihf iha =>
      simp [shiftUp, shiftDown, ihf, iha]
  | lam body ih =>
      simp [shiftUp, shiftDown, ih]

/-- 把項移入一層 lambda 作用域後，再從外部移除該層，索引也會恢復。 -/
theorem shiftDown_shiftUp_underBinder (cutoff : Nat) (t : Term) :
    shiftDown (cutoff + 1) (shiftUp 1 cutoff t) = t := by
  induction t generalizing cutoff with
  | var k =>
      by_cases h : cutoff ≤ k
      · have h' : cutoff + 1 ≤ k + 1 := Nat.succ_le_succ h
        simp [shiftUp, shiftDown, h, h']
      · have h' : ¬ cutoff + 1 ≤ k := by
          intro hle
          exact h (Nat.le_trans (Nat.le_succ cutoff) hle)
        simp [shiftUp, shiftDown, h, h']
  | app f a ihf iha =>
      simp [shiftUp, shiftDown, ihf, iha]
  | lam body ih =>
      simp [shiftUp, shiftDown, ih]

/-! ## 基本定理：代換的性質 -/

/-- 對應索引的變數會被 replacement 取代。 -/
theorem subst_var_same (index : Nat) (replacement : Term) :
    subst index replacement (.var index) = replacement := by
  simp [subst]

/-- 不同索引的變數不會被這次代換改變。 -/
theorem subst_var_other (index k : Nat) (replacement : Term) (h : k ≠ index) :
    subst index replacement (.var k) = .var k := by
  simp [subst, h]

/-- 對最外層變數 0 做頂層代換，結果就是代入的項。 -/
theorem substTop_var_zero (replacement : Term) :
    substTop replacement (.var 0) = replacement := by
  unfold substTop
  change shiftDown 0 (subst 0 (shiftUp 1 0 replacement) (.var 0)) = replacement
  simp [subst]
  exact shiftDown_shiftUp_same 0 replacement

/-- 在最外層 lambda 內，索引 1 代表外層變數。

代換後仍保留內層 lambda，而且 replacement 的自由變數索引會上移一格，
以免被留下來的內層 lambda 捕捉。
-/
theorem substTop_lam_var_one (replacement : Term) :
    substTop replacement (.lam (.var 1)) = .lam (shiftUp 1 0 replacement) := by
  unfold substTop
  change shiftDown 0 (subst 0 (shiftUp 1 0 replacement) (.lam (.var 1))) =
    .lam (shiftUp 1 0 replacement)
  simp [subst]
  change .lam (shiftDown 1 (shiftUp 1 0 (shiftUp 1 0 replacement))) =
    .lam (shiftUp 1 0 replacement)
  rw [shiftDown_shiftUp_underBinder]

end LambdaLean
