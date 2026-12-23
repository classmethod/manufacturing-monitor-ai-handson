/-!
# アラート検索の仕様

`db/alerts.py` の `find_alerts` が満たすべき仕様を定義し、その性質を証明する。

- センサー値は Python 側で 100 倍した自然数に換算して渡す（`Float` は証明に向かないため）
- 時刻（`ts`）は Python 側で整数（エポック分など）に換算して渡す
-/

namespace AlertSpec

/-- アラートの重さ -/
inductive Level where
  | warning
  | critical
  deriving DecidableEq, Repr

/-- 設備種別・パラメータごとのしきい値 -/
structure Threshold where
  warning : Nat
  critical : Nat
  deriving Repr

/-- 1 件のセンサー計測値 -/
structure Reading where
  ts : Nat
  value : Nat
  deriving DecidableEq, Repr

/-- 検索結果の 1 件 -/
structure Alert where
  ts : Nat
  value : Nat
  level : Level
  deriving DecidableEq, Repr

/-- ページング指定 -/
structure Request where
  start : Nat
  rows : Nat
  deriving Repr

/-- 検索対象のデータ。`readings` は値が入っている計測値だけを時刻の昇順で並べたもの -/
structure Env where
  threshold : Threshold
  readings : List Reading
  deriving Repr

/-- 実装が返した応答 -/
structure Response where
  alerts : List Alert
  numFound : Nat
  deriving Repr

/-- 前提: 計測値は時刻の昇順で、同じ時刻は 2 回出てこない -/
def WellFormed (env : Env) : Prop :=
  env.readings.Pairwise (fun a b => a.ts < b.ts)

/-! ## ここから下に仕様を書く（手順 5〜7）

- `classify` / `hits` / `page` / `Spec`（手順 5）
- 仕様の性質の定理（手順 6）
- `checkSpec` と `checkSpec_iff`（手順 7）
-/

end AlertSpec
