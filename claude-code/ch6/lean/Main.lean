import Lean.Data.Json
import AlertSpec

/-!
# 判定器 alert-check

標準入力から JSON Lines を 1 行ずつ読み、実装の応答が仕様を満たすかを `checkSpec` で判定する。
`checkSpec` は `checkSpec_iff` で仕様と一致することが証明済み。

入力 1 行の形式:
{"threshold": {"warning": 5000, "critical": 6000},
 "readings": [{"ts": 0, "value": 4200}, ...],
 "request": {"start": 0, "rows": 10},
 "response": {"alerts": [{"ts": 1, "value": 5100, "level": "warning"}], "num_found": 1}}
-/

open Lean AlertSpec

instance : FromJson Level where
  fromJson? j := do
    match ← j.getStr? with
    | "warning" => pure .warning
    | "critical" => pure .critical
    | s => throw s!"unknown level: {s}"

instance : ToJson Level where
  toJson
    | .warning => toJson "warning"
    | .critical => toJson "critical"

instance : FromJson Threshold where
  fromJson? j := do
    return { warning := ← j.getObjValAs? Nat "warning", critical := ← j.getObjValAs? Nat "critical" }

instance : FromJson Reading where
  fromJson? j := do
    return { ts := ← j.getObjValAs? Nat "ts", value := ← j.getObjValAs? Nat "value" }

instance : FromJson Alert where
  fromJson? j := do
    return {
      ts := ← j.getObjValAs? Nat "ts"
      value := ← j.getObjValAs? Nat "value"
      level := ← j.getObjValAs? Level "level" }

instance : ToJson Alert where
  toJson a := Json.mkObj [("ts", toJson a.ts), ("value", toJson a.value), ("level", toJson a.level)]

structure Case where
  req : Request
  env : Env
  resp : Response

def parseCase (line : String) : Except String Case := do
  let j ← Json.parse line
  let rq ← j.getObjVal? "request"
  let rs ← j.getObjVal? "response"
  return {
    req := { start := ← rq.getObjValAs? Nat "start", rows := ← rq.getObjValAs? Nat "rows" }
    env := {
      threshold := ← j.getObjValAs? Threshold "threshold"
      readings := ← j.getObjValAs? (List Reading) "readings" }
    resp := {
      alerts := ← rs.getObjValAs? (List Alert) "alerts"
      numFound := ← rs.getObjValAs? Nat "num_found" } }

/-- どの条件で落ちたかを名前で返す（表示用。合否そのものは証明済みの checkSpec で決める） -/
def failedConditions (c : Case) : List String :=
  let t := c.env.threshold
  let expected := page c.req c.env
  let conds : List (String × Bool) := [
    ("num_found", c.resp.numFound == (hits c.env).length),
    ("alerts_count", c.resp.alerts.length == expected.length),
    ("alerts_at_least_warning", c.resp.alerts.all fun a => decide (t.warning ≤ a.value)),
    ("alerts_level", c.resp.alerts.all fun a => (a.level == .critical) == decide (t.critical ≤ a.value)),
    ("alerts_page", c.resp.alerts == expected)]
  conds.filterMap fun (name, ok) => if ok then none else some name

def judge (c : Case) : Bool × Json :=
  if checkSpec c.req c.env c.resp then
    (true, Json.mkObj [("ok", toJson true)])
  else
    (false, Json.mkObj [
      ("ok", toJson false),
      ("failed", toJson (failedConditions c)),
      ("expected", Json.mkObj [
        ("alerts", toJson (page c.req c.env)),
        ("num_found", toJson (hits c.env).length)])])

def main : IO UInt32 := do
  let stdin ← IO.getStdin
  let stdout ← IO.getStdout
  let mut allOk := true
  repeat
    let line ← stdin.getLine
    if line.isEmpty then break
    if line.all Char.isWhitespace then continue
    match parseCase line with
    | .error e =>
      allOk := false
      stdout.putStrLn (Json.mkObj [("ok", toJson false), ("error", toJson e)]).compress
    | .ok c =>
      let (ok, out) := judge c
      if !ok then allOk := false
      stdout.putStrLn out.compress
  return if allOk then 0 else 1
