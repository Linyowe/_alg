# 我看懂的 Lean 證明：德摩根定律與證明完成的判斷

## 1. 這次我看的是什麼？

我閱讀了 `ccc-lean/lean-minilib` 的 `Minilib/Logic.lean`，並搭配 `lean-minilib-books` 的 `Logic.html` 逐段理解程式。

這次選擇解說的主要例子是 **德摩根定律（合取版）**：

\[
\neg(p \land q) \iff (\neg p \lor \neg q)
\]

白話來說：

> 「不是 p 和 q 同時成立」等價於「p 不成立，或 q 不成立」。

例如：令 p 代表「今天下雨」，q 代表「今天刮大風」。
「今天並非同時下雨又刮大風」等價於「今天沒有下雨，或今天沒有刮大風」。

這裡的 p、q 是任意命題，不是指定的某個數值。Lean 要證明的是：不論 p、q 代表什麼命題，上面的等價關係都成立。

## 2. Lean 程式

以下程式取自 `Minilib/Logic.lean` 中的 `demorgan_and`：

```lean
theorem demorgan_and {p q : Prop} : ¬ (p ∧ q) ↔ ¬ p ∨ ¬ q :=
  ⟨fun h => by
    cases em (¬ p) with
    | inl hnp => exact Or.inl hnp
    | inr hnp =>
      exact Or.inr fun hq =>
        h ⟨dne fun hnpp => hnp fun hp => hnpp hp, hq⟩,
   fun h hpq => by
    cases h with
    | inl hnp => exact hnp hpq.left
    | inr hnq => exact hnq hpq.right⟩
```

這段程式看起來不像一般數學課本的證明，但它其實是在把數學推理的每一步都寫成 Lean 能檢查的形式。

## 3. 先理解 Lean 的符號

要看懂上面的程式，我認為最重要的是先理解「命題、證明、型別」的關係。

| Lean 寫法 | 數學意思 | 在證明中扮演的角色 |
|---|---|---|
| `Prop` | 命題的型別 | 表示 p、q 是可以判斷真假的命題 |
| `p → q` | 若 p 成立，則 q 成立 | 一個把 p 的證明轉成 q 的證明的函數 |
| `¬ p` | p 不成立 | 等同於 `p → False` |
| `p ∧ q` | p 且 q | 必須同時提供 p、q 的證明 |
| `p ∨ q` | p 或 q | 提供其中一邊成立的證明，並標記是哪一邊 |
| `p ↔ q` | p 與 q 等價 | 同時證明 `p → q` 和 `q → p` |
| `False` | 矛盾 | 一旦得到矛盾，就能依邏輯規則推出任何命題 |

我理解到 Lean 有一個重要觀念：**證明一個命題，就像提供一個符合該命題型別的值。** 這常稱為「命題即型別、證明即項」（Propositions as Types）。

例如：

```lean
fun hp => hp
```

這是一個函數。若 `hp : p`，那麼這個函數會把 p 的證明原樣交回去，所以它的型別是 `p → p`。

而 `⟨a, b⟩` 可以把兩個證明組合成一個合取命題 `p ∧ q`；`Or.inl` 和 `Or.inr` 則分別代表析取命題的左邊、右邊成立。

## 4. 這個證明實際上做了什麼？

`↔` 表示雙向等價，因此不能只證明一個方向。Lean 必須完成以下兩個方向：

### 4.1 正向：從 `¬ (p ∧ q)` 推出 `¬ p ∨ ¬ q`

程式中的第一個函數是：

```lean
fun h => by
  cases em (¬ p) with
  | inl hnp => exact Or.inl hnp
  | inr hnp =>
    exact Or.inr fun hq =>
      h ⟨dne fun hnpp => hnp fun hp => hnpp hp, hq⟩
```

這個方向一開始已經有：

- `h : ¬ (p ∧ q)`，也就是只要 p、q 同時成立，就會產生矛盾。
- 目標是證明 `¬ p ∨ ¬ q`。

它先使用：

```lean
cases em (¬ p) with
```

`em` 是排中律（Excluded Middle）：對任何命題 A，都可以得到 `A ∨ ¬ A`。這裡將 A 設為 `¬ p`，所以分成兩種情況：

**情況一：`hnp : ¬ p`**

既然已經知道 p 不成立，就直接使用：

```lean
exact Or.inl hnp
```

這表示 `¬ p ∨ ¬ q` 的左邊成立，第一種情況就完成了。

**情況二：`hnp : ¬ ¬ p`**

這代表「p 不成立」也不可能成立。利用雙重否定消去 `dne`，可以從 `¬ ¬ p` 得到 p。

接著程式要求建立 `¬ q`，也就是假設 `hq : q`，並證明會產生矛盾。

因為現在有 p，也有 q，所以可以把它們組合成：

```lean
⟨dne ..., hq⟩
```

這個值的型別就是 `p ∧ q`。再將它交給：

```lean
h ⟨..., hq⟩
```

但 `h : ¬ (p ∧ q)`，所以這個函數會產生 `False`。因此我們就得到 `¬ q`，也就是析取的右邊成立。

正向的推理可以整理成：

1. 先判斷 `¬ p` 或 `¬¬p`。
2. 如果 `¬ p` 成立，直接得到左邊。
3. 如果 `¬¬p` 成立，就用 `dne` 得到 p。
4. 假設 q 成立，組合出 `p ∧ q`，交給 h 產生矛盾。
5. 因此 q 不成立，得到右邊 `¬ q`。

### 4.2 反向：從 `¬ p ∨ ¬ q` 推出 `¬ (p ∧ q)`

程式中的第二個函數是：

```lean
fun h hpq => by
  cases h with
  | inl hnp => exact hnp hpq.left
  | inr hnq => exact hnq hpq.right
```

這個方向已經有：

- `h : ¬ p ∨ ¬ q`，也就是 p 不成立或 q 不成立。
- `hpq : p ∧ q`，也就是假設 p、q 同時成立。

接著使用 `cases h`，分成兩種情況：

**情況一：`hnp : ¬ p`**

因為 `hpq : p ∧ q`，所以 `hpq.left` 就是 p 的證明。

把 p 的證明交給 `hnp : ¬ p`，就會產生 `False`：

```lean
exact hnp hpq.left
```

**情況二：`hnq : ¬ q`**

同樣地，`hpq.right` 是 q 的證明，把它交給 `hnq`：

```lean
exact hnq hpq.right
```

也會得到 `False`。

因此只要 `p ∧ q` 成立，就一定能導出矛盾，這正是 `¬ (p ∧ q)` 的意思。

### 4.3 為什麼需要排中律？

這個例子還讓我注意到一件事：不是每個看起來很直覺的邏輯定律，都能在不使用額外假設的情況下證明。

`demorgan_and` 的正向證明使用 `em (¬ p)`，也就是排中律。它讓 Lean 可以將 `¬ p` 分成成立或不成立兩種情況；第二種情況再配合雙重否定消去，得到 p。

相對地，`Minilib.Logic.lean` 中的另一條定理 `demorgan_or`：

\[
\neg(p \lor q) \iff (\neg p \land \neg q)
\]

不需要使用排中律。因為只要假設 p 成立，就能代入 `p ∨ q` 造成矛盾；假設 q 成立也一樣，所以可以分別得到 `¬p` 與 `¬q`。

這個比較讓我明白：Lean 不只是檢查最後的答案，也可以追蹤一個定理究竟依賴哪些公理。

## 5. 為什麼 Lean 說這樣就算證明完畢？

我認為最重要的原因是：**Lean 不只檢查程式能不能執行，而是檢查我們交出的證明項，其型別是否完全符合要證明的命題。**

整個過程可以分成四個步驟：

1. **先寫出定理**：`theorem demorgan_and ...`，這會建立一個需要完成的目標，也就是 `¬ (p ∧ q) ↔ ¬ p ∨ ¬ q`。
2. **逐步建構證明**：透過函數、合取的建構子、析取的分支和已有的定理，產生符合目標的證明項。
3. **檢查型別**：Lean 會確認每個部分的型別是否正確。例如 `Or.inl hnp` 必須真的能證明左邊的 `¬p`，而 `h ⟨..., hq⟩` 必須真的能產生 `False`。
4. **核心檢查器（Kernel）驗證**：Lean 最後會檢查產生的證明項是否符合定理要求。若有型別不符、缺少證明或推理錯誤，就無法通過。

所以，當整個定理的證明項都建立完成，而且通過 Kernel 的型別檢查，Lean 就能接受這個定理。

這跟一般程式有些不同。一般程式執行後得到一個數字，不代表它的演算法一定正確；Lean 則是將數學命題當成型別，要求程式碼提供一個符合該型別的證明。核心檢查器只需要檢查這個證明是否符合規則，不必重新猜測整個證明的想法。

### 不是看到沒有紅色錯誤就一定代表有完整證明

還有一個重要細節：Lean 的 `sorry` 可以暫時代替尚未完成的證明。這種寫法可能讓檔案仍然能被處理，但它不代表數學證明真的完成。

因此，確認證明時不應只看編輯器有沒有錯誤，還要檢查是否有 `sorry` 或未經說明的公理依賴。`lean-minilib` 有提供 `scripts/AxiomAudit.lean`，會檢查 `Minilib` 底下的定理、定義、實例和結構，若出現 `sorryAx` 或白名單以外的公理，就會讓稽核失敗。

這份程式庫的 Logic 模組明確列出唯一新增公理 `Minilib.em`（排中律）。而 `demorgan_and` 確實使用了 `em`，所以這個證明是在加入排中律的前提下完成，不是完全不依賴任何假設。可以使用以下指令查看定理的公理依賴：

```lean
#print axioms Minilib.demorgan_and
```

這也提醒我：Lean 證明完成的意思，是「在定理陳述與允許的公理前提下，已經有一份通過核心檢查的證明」，不是不管使用了什麼假設都能宣稱絕對成立。

## 6. 如何在本機檢查？

這個 `lean-minilib` 專案的 `lean-toolchain` 指定 Lean 4.36.0。可以先依照官方安裝手冊安裝 Lean 4、`elan`、`lake` 和 VS Code 的 Lean 4 擴充套件，再下載專案：

```bash
git clone https://github.com/ccc-lean/lean-minilib.git
cd lean-minilib
lake build
```

`lake build` 會建置函式庫與範例。接著可以執行公理稽核：

```bash
lake env lean scripts/AxiomAudit.lean
```

也可以在 Lean 檔案中加入：

```lean
#print Minilib.demorgan_and
#print axioms Minilib.demorgan_and
```

第一個指令可以查看定理內容，第二個指令則可以查看它使用的公理。

## 7. 我的心得

原本看到 Lean 程式時，我會覺得它只是把數學公式換成另一種程式語法。但實際把 `demorgan_and` 拆開後，我發現每一個變數都有型別，每一個函數都必須提供正確的輸入，每一個分支也都必須完成自己的證明。

例如 `p ∧ q` 不是只寫出「p 且 q」就好，而是要真的提供 p 和 q 的證明；`¬p` 也不是單純在 p 前面加一個符號，而是必須提供一個能將 p 導向矛盾的函數。這讓數學推理變成可以逐步檢查的結構。

我也理解到，Lean 的自動化工具可以幫忙找出證明步驟，但最後仍然要由核心檢查器確認證明項的型別正確。這就是為什麼「每個目標都完成、證明項符合定理型別，而且沒有偷用未完成證明」之後，才能說形式化證明已經完成。

對我來說，Lean 最有價值的地方不只是能幫忙證明數學，而是它會迫使我們把原本可能省略的推理細節補齊，讓證明更清楚，也更容易檢查。

## 8. 參考資料

1. [lean-minilib：極小 Lean 4 函式庫](https://github.com/ccc-lean/lean-minilib/)，特別參考 `Minilib/Logic.lean`、`doc/axioms.md`、`scripts/AxiomAudit.lean` 和 `lean-toolchain`。
2. [minilib 書：Logic.lean 互動式逐行註解](https://ccc-lean.github.io/lean-minilib-books/book/html/Logic.html)。
3. [Lean 官方安裝手冊](https://lean-lang.org/install/manual/)。
4. [Theorem Proving in Lean 4：Propositions and Proofs](https://lean-lang.org/theorem_proving_in_lean4/Propositions-and-Proofs/)。
5. [Theorem Proving in Lean 4：Tactics](https://lean-lang.org/theorem_proving_in_lean4/Tactics/)。
6. [Lean Language Reference：Validating Proofs](https://lean-lang.org/doc/reference/latest/ValidatingProofs/)。

## AI 使用聲明

本 README 由 ChatGPT 協助閱讀教材、分析 `Minilib/Logic.lean` 的證明內容與整理說明；程式碼範例依照參考專案內容引用。本文沒有宣稱已在本機重新執行整個 Lean 專案，實際驗證方式請依照上述 `lake build` 與公理稽核指令操作。
