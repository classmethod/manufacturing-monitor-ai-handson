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

/-- 値を判定する。warning 未満ならアラートではない -/
def classify (t : Threshold) (v : Nat) : Option Level :=
  if v < t.warning then none
  else if t.critical ≤ v then some .critical
  else some .warning

def toAlert (t : Threshold) (r : Reading) : Option Alert :=
  (classify t r.value).map fun l => { ts := r.ts, value := r.value, level := l }

/-- アラートに該当する計測値すべて（時刻順） -/
def hits (env : Env) : List Alert :=
  env.readings.filterMap (toAlert env.threshold)

/-- `start` 件目から `rows` 件 -/
def page (req : Request) (env : Env) : List Alert :=
  ((hits env).drop req.start).take req.rows

/-- 仕様: 応答はこの 2 つを満たさなければならない -/
structure Spec (req : Request) (env : Env) (resp : Response) : Prop where
  alerts : resp.alerts = page req env
  numFound : resp.numFound = (hits env).length

/-! ## 判定の性質 -/

theorem classify_eq_none_iff (t : Threshold) (v : Nat) :
    classify t v = none ↔ v < t.warning := by
  unfold classify
  split <;> (try split) <;> simp_all

theorem classify_eq_critical_iff (t : Threshold) (v : Nat) :
    classify t v = some .critical ↔ t.warning ≤ v ∧ t.critical ≤ v := by
  unfold classify
  split <;> (try split) <;> simp_all <;> omega

theorem classify_eq_warning_iff (t : Threshold) (v : Nat) :
    classify t v = some .warning ↔ t.warning ≤ v ∧ v < t.critical := by
  unfold classify
  split <;> (try split) <;> simp_all <;> omega

theorem mem_hits {env : Env} {a : Alert} :
    a ∈ hits env ↔ ∃ r ∈ env.readings, toAlert env.threshold r = some a := by
  simp [hits]

/-- アラートに含まれるのは warning 以上の値だけで、level は値どおりに付いている -/
theorem hits_correct {env : Env} {a : Alert} (h : a ∈ hits env) :
    env.threshold.warning ≤ a.value ∧
      (a.level = .critical ↔ env.threshold.critical ≤ a.value) := by
  obtain ⟨r, -, hr⟩ := mem_hits.mp h
  simp only [toAlert, Option.map_eq_some_iff] at hr
  obtain ⟨l, hl, rfl⟩ := hr
  cases l with
  | warning =>
    have := (classify_eq_warning_iff _ _).mp hl
    simp
    omega
  | critical =>
    have := (classify_eq_critical_iff _ _).mp hl
    simp
    omega

/-- warning 以上の計測値は必ずアラートに含まれる（取りこぼしがない） -/
theorem mem_hits_of_ge_warning {env : Env} {r : Reading}
    (hr : r ∈ env.readings) (hv : env.threshold.warning ≤ r.value) :
    ∃ a ∈ hits env, a.ts = r.ts ∧ a.value = r.value := by
  have : classify env.threshold r.value ≠ none := by
    rw [ne_eq, classify_eq_none_iff]
    omega
  obtain ⟨l, hl⟩ := Option.ne_none_iff_exists'.mp this
  refine ⟨{ ts := r.ts, value := r.value, level := l }, ?_, rfl, rfl⟩
  exact mem_hits.mpr ⟨r, hr, by simp [toAlert, hl]⟩

/-- 前提を満たすなら、アラートも時刻の昇順で重複しない -/
theorem hits_sorted {env : Env} (h : WellFormed env) :
    (hits env).Pairwise (fun a b => a.ts < b.ts) := by
  unfold hits
  rw [List.pairwise_filterMap]
  refine h.imp ?_
  intro a b hab x hx y hy
  simp only [toAlert, Option.map_eq_some_iff] at hx hy
  obtain ⟨_, _, rfl⟩ := hx
  obtain ⟨_, _, rfl⟩ := hy
  exact hab

/-- warning 未満の計測値をどこに足しても、アラートの件数は変わらない -/
theorem hits_length_ignores_below (t : Threshold) (l₁ l₂ : List Reading) (r : Reading)
    (h : r.value < t.warning) :
    (hits ⟨t, l₁ ++ r :: l₂⟩).length = (hits ⟨t, l₁ ++ l₂⟩).length := by
  have : toAlert t r = none := by
    simp [toAlert, (classify_eq_none_iff t r.value).mpr h]
  simp [hits, List.filterMap_append, this]

/-! ## 仕様を満たす応答の性質 -/

theorem mem_page {req : Request} {env : Env} {a : Alert} (h : a ∈ page req env) :
    a ∈ hits env :=
  List.mem_of_mem_drop (List.mem_of_mem_take h)

/-- 返すのは warning 以上の計測値だけで、level も正しい -/
theorem spec_returns_only_alerts {req env resp} (hs : Spec req env resp)
    {a : Alert} (ha : a ∈ resp.alerts) :
    env.threshold.warning ≤ a.value ∧
      (a.level = .critical ↔ env.threshold.critical ≤ a.value) := by
  rw [hs.alerts] at ha
  exact hits_correct (mem_page ha)

/-- 返す件数は min(rows, ヒット件数 - start) -/
theorem spec_length {req env resp} (hs : Spec req env resp) :
    resp.alerts.length = min req.rows ((hits env).length - req.start) := by
  rw [hs.alerts]
  simp [page, List.length_take, List.length_drop]

/-- 前提を満たすなら、返す結果は時刻の昇順で重複しない -/
theorem spec_sorted {req env resp} (hw : WellFormed env) (hs : Spec req env resp) :
    resp.alerts.Pairwise (fun a b => a.ts < b.ts) := by
  rw [hs.alerts]
  exact ((hits_sorted hw).sublist (List.drop_sublist _ _)).sublist (List.take_sublist _ _)

/-- warning 未満の計測値を足しても、num_found は変わらない -/
theorem spec_numFound_ignores_below {req t l₁ l₂ r resp}
    (h : r.value < t.warning) (hs : Spec req ⟨t, l₁ ++ r :: l₂⟩ resp) :
    resp.numFound = (hits ⟨t, l₁ ++ l₂⟩).length := by
  rw [hs.numFound, hits_length_ignores_below t l₁ l₂ r h]

/-- 仕様は矛盾していない: どの入力にも仕様を満たす応答が存在する -/
theorem spec_satisfiable (req : Request) (env : Env) : ∃ resp, Spec req env resp :=
  ⟨⟨page req env, (hits env).length⟩, ⟨rfl, rfl⟩⟩

/-! ## 判定関数 -/

/-- 実装の応答が仕様を満たすかを判定する -/
def checkSpec (req : Request) (env : Env) (resp : Response) : Bool :=
  resp.alerts == page req env && resp.numFound == (hits env).length

/-- 判定関数は仕様と一致する（true なら仕様を満たし、仕様を満たすなら true） -/
theorem checkSpec_iff (req : Request) (env : Env) (resp : Response) :
    checkSpec req env resp = true ↔ Spec req env resp := by
  simp only [checkSpec, Bool.and_eq_true, beq_iff_eq]
  exact ⟨fun ⟨h₁, h₂⟩ => ⟨h₁, h₂⟩, fun ⟨h₁, h₂⟩ => ⟨h₁, h₂⟩⟩

end AlertSpec
