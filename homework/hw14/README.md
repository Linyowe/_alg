# 用 Lean 4 重做簡化版 Lambda Calculus（λ 演算）

**AI 使用聲明：本專案的程式架構、Lean 程式碼與本 README 由 ChatGPT 協助撰寫。內容以人工閱讀及修改為目標；提交前應由本人安裝指定 Lean 版本並執行 `lake build`，確認本機環境中的編譯結果。**

## 1. 專案動機

本週習題希望使用 Lean 完成一個小型專案。參考老師提供的 `minimath` 與 `leanai` 後，我選擇實作「簡化版 Lambda Calculus」。λ 演算是函數式計算的重要數學模型，也能讓我練習 Lean 的資料型別、遞迴定義、定理敘述及形式化證明。

本專案的目標不是實作完整的程式語言，而是先把 λ 演算最核心的部分形式化：

1. 定義 Lambda Term 的語法。
2. 使用 De Bruijn 索引表示變數，避免每個變數都需要字串名稱。
3. 定義索引上移、下移及代換，避免代換時發生變數捕捉。
4. 定義單步 β-化約及多步化約。
5. 使用 Lean 定理證明核心代換性質，並用定理範例測試化約規則。

## 2. Lambda Calculus 的基本概念

無型別 λ 演算的項可以分成三種：

| 語法 | 意義 | 本專案表示方式 |
|---|---|---|
| 變數 | 一個變數 | `Term.var n` |
| 函數應用 | 將一個項套用到另一個項 | `Term.app f a` |
| Lambda 抽象 | 建立一個匿名函數 | `Term.lam body` |

例如，數學寫法 `λx.x` 是一個接收參數後，直接回傳該參數的恆等函數。使用 De Bruijn 索引時，最近一層的綁定變數編號為 0，因此可以表示為：

```lean
def identity : Term := .lam (.var 0)
```

另一個例子是 `λx.λy.x`。在內層 lambda 中，`y` 是索引 0，而外層的 `x` 是索引 1，因此表示成：

```lean
def constant : Term := .lam (.lam (.var 1))
```

這種表示法不依賴變數名稱，因而不需要單獨實作 α-轉換（只更改綁定變數名稱但不改變函數意義）。

## 3. 專案架構

```text
lambda_calculus_lean/
├── LambdaLean.lean
├── Main.lean
├── README.md
├── lakefile.toml
├── lean-toolchain
└── LambdaLean/
    ├── Syntax.lean
    ├── Reduction.lean
    └── Examples.lean
```

### `LambdaLean/Syntax.lean`

定義 `Term`、`shiftUp`、`shiftDown`、`subst` 與 `substTop`，並證明索引位移和代換的基本性質。

### `LambdaLean/Reduction.lean`

定義 `Step` 表示單步 β-化約，以及 `MultiStep` 表示零步或多步化約。化約不只可以發生在最外層，也可以發生在應用式的函數、參數或 lambda 主體裡。

### `LambdaLean/Examples.lean`

定義恆等函數 `identity`、常數函數 `constant`，以及 Church numeral 0、1 的語法表示，並提供可由 Lean 編譯器檢查的定理範例。

### `Main.lean`

提供簡單的執行入口，列印幾個 Lambda Term 的結構表示。數學正確性的主要檢查則由 `lake build` 在編譯期完成。

## 4. 為什麼需要 De Bruijn 索引？

如果直接使用 `x`、`y` 這類字串作為變數名稱，代換時可能發生「變數捕捉」。例如，將一個含有自由變數 `y` 的項目代入 `λy. ...` 裡面時，若不小心處理，就可能讓原本自由的 `y` 變成內層 lambda 綁定的變數，造成程式意義改變。

De Bruijn 索引以「距離最近的綁定層數」表示變數：

- `var 0`：最近一層 lambda 綁定的變數。
- `var 1`：往外一層的 lambda 綁定的變數。
- `var 2`：再往外一層的變數。

當項目被移進新的 lambda 作用域時，原本的自由變數索引要上移一格；離開作用域時，再適當下移。因此本專案定義 `shiftUp`、`shiftDown`，並在 `subst` 遞迴進入 `lam` 時，先把代入項目上移。

這不是多餘的計算，而是讓代換保留原本變數綁定關係的必要步驟。

## 5. β-化約如何運作？

λ 演算最重要的計算規則是 β-化約：

```text
(λ.body) argument  →  將 body 中最外層綁定的變數以 argument 代換
```

本專案用 `substTop` 表示這個頂層代換，再用 `Step.beta` 定義 β-化約規則。除了最外層化約以外，`Step.appLeft`、`Step.appRight` 和 `Step.underLam` 允許在子項內繼續化約。

例如恆等函數：

```lean
def identity : Term := .lam (.var 0)

theorem identity_beta (argument : Term) :
    Step (.app identity argument) argument := by
  simpa [identity, substTop_var_zero] using (Step.beta (.var 0) argument)
```

這個定理表示，不論傳入什麼 `argument`，`identity argument` 都可以經過一步 β-化約得到原本的 `argument`。

另一個例子是常數函數：

```lean
def constant : Term := .lam (.lam (.var 1))

theorem constant_first_beta (a b : Term) :
    Step (.app (.app constant a) b) (.app (.lam (shiftUp 1 0 a)) b) := by
  apply Step.appLeft
  simpa [constant, substTop_lam_var_one] using
    (Step.beta (.lam (.var 1)) a)
```

這表示 `constant` 先接收第一個參數 `a` 後，會化約成 `λ.(shiftUp 1 0 a)`。這裡的上移不是改變函數的意思，而是因為 `a` 被放進仍然存在的內層 lambda 作用域，必須把它原本的自由變數索引上移，避免被內層 lambda 錯誤捕捉。如果 `a` 是封閉項（沒有自由變數），上移不會改變它的結構。之後再傳入第二個參數 `b`，函數主體仍然會回傳第一個參數。

## 6. Lean 證明了什麼？為什麼這樣就算完成？

Lean 不只是執行程式並觀察輸出。它會檢查每一個 `theorem` 後面提供的證明，是否真的具有定理所要求的型別。

以 `identity_beta` 為例：

1. 定理宣告先寫出要證明的命題：任何 `argument` 套用到 `identity` 後，都能一步化約成 `argument`。
2. `Step.beta` 提供最基本的 β-化約規則。
3. `substTop_var_zero` 已經證明，當主體是 `var 0` 時，頂層代換的結果就是傳入的參數。
4. `simpa` 將 `identity` 的定義與代換定理展開、整理，使 `Step.beta` 的結果和目標完全一致。
5. Lean 的核心檢查器會確認這個證明項的型別與定理宣告相符；若不相符，就無法通過編譯。

因此，`lake build` 成功代表專案中被編譯的定理都有可被 Lean 接受的證明項。這不代表已經證明了所有 Lambda Calculus 的性質，而是代表本專案目前宣告的那些定理已經被形式化並檢查通過。

本專案沒有使用 `sorry` 或自行新增 `axiom`。目前證明依賴 Lean 核心的歸納型別、自然數運算及邏輯基礎。若要進一步檢查個別定理的公理依賴，可以在 Lean 檔案加入：

```lean
#print axioms LambdaLean.identity_beta
```

## 7. 如何安裝與執行

本專案以 `lean-toolchain` 指定 Lean 4.36.0。這是目前 Lean 官方發布頁列出的穩定版；Lean 4.37.0 在官方發布頁仍標示為 release candidate。

### 安裝

1. 安裝 Git 與 curl。
2. 依照 Lean 官方安裝手冊安裝 `elan`（Lean 版本管理工具）。
3. 安裝 VS Code，並安裝 Lean 4 擴充套件。
4. 將本專案資料夾用 VS Code 開啟。`elan` 會依 `lean-toolchain` 下載並選擇對應版本。

官方安裝說明：<https://lean-lang.org/install/manual/>

### 建置與測試

在專案根目錄開啟終端機：

```bash
lake --version
lean --version
lake build
```

`lake build` 會編譯函式庫與執行檔，並檢查 `Examples.lean` 裡的定理。如果有型別錯誤或證明不成立，就會在編譯時回報錯誤。

執行展示程式：

```bash
lake exe lambda_demo
```

也可以在 VS Code 中打開 `LambdaLean/Syntax.lean` 或 `LambdaLean/Examples.lean`，利用 Lean Infoview 查看每一行的型別、假設和目前目標。

## 8. 本專案目前的範圍與限制

目前完成的是簡化版無型別 λ 演算的語法、索引處理、代換與 β-化約關係。尚未實作：

- 完整的自動化正規化器（normalizer）及終止性證明。
- Church-Rosser 定理（合流性）及其完整證明。
- 型別化 λ 演算（Simply Typed Lambda Calculus）的型別判斷與安全性證明。
- 完整的解析器、pretty printer 或互動式 REPL。

這些可以作為後續擴充方向。專案先選擇小而可理解的範圍，重點是把定義、代換規則和化約性質交給 Lean 檢查，而不是只寫出看起來像數學的註解。

## 9. 參考資料

- 老師建議的 `minimath`：<https://github.com/ccc-lean/minimath>
- 老師建議的 `leanai`：<https://github.com/ccc-lean/leanai>
- `lean-minilib`（Lean 4 小型數學函式庫，可參考其模組分層和證明寫法）：<https://github.com/ccc-lean/lean-minilib>
- Lean 官方安裝手冊：<https://lean-lang.org/install/manual/>
- Lean 4.36.0 官方發布說明：<https://lean-lang.org/doc/reference/latest/releases/v4.36.0/>
- Lean 4 語言參考：<https://lean-lang.org/doc/reference/latest/>

---

**AI 使用聲明：** 本專案程式碼與 README 由 ChatGPT 協助產生。提交前請自行閱讀證明內容，並在已安裝 Lean 4.36.0 的環境中執行 `lake build`，確認實際編譯成功後再提交。
