# 製造設備モニタリングダッシュボード - Claude Code 版

Claude Code（CLI）で進めるハンズオン教材です。Kiro IDE 版を選んだ場合は [`../kiro/`](../kiro/README.md) を参照してください。

## セットアップ

必要なツールとインストール手順は[セットアップガイド](./SETUP.md)を参照してください。

## チャプター構成

各チャプターは独立した uv プロジェクトです。チャプターディレクトリを直接開いて演習します。各チャプターの完成形が次のチャプターの開始状態になるプログレッシブ構成です。

| チャプター | 内容                                          | 所要時間 |
| ---------- | --------------------------------------------- | -------- |
| ch1        | Spec駆動開発                                  | 約1時間  |
| ch2        | Plan then Execute                             | 約1時間  |
| ch3        | Agent Skills（playwright-cli）                | 約30分   |
| ch4        | Agent Skills（skill-creator, 安全系）         | 約50分   |
| ch5        | ruffによる静的解析改善                        | 約15分   |
| ch6        | プロパティベーステストと Lean4 による形式検証 | 約1時間  |

> [!NOTE]
> ch3 はブラウザ自動操作を学ぶ章ですが、企業のセキュリティポリシーでブラウザ自動操作が許可されない場合があります。その場合は ch3 を飛ばして ch4 に進んでください。ch3 はコードを変更しないため、飛ばしても ch4 の開始状態は変わりません。

> [!NOTE]
> ch6 の後半では Lean（elan）を使います。Lean をインストールできない場合でも、ch6 の第 1 部（手順 3 のプロパティベーステスト）までは進められます。

全体像はこちら

![全体像](../assets/root/all-claude-code.png)

<!--
Image generation prompt for the overview diagram (assets/root/all-claude-code.png) / gpt-image-2 (codex-image-gen)
Create a wide flat infographic / technical architecture diagram, 3072x1536 px landscape.
Instructions are in English; the in-image labels stay mixed Japanese + English (render the exact text below).
CALM, LOW-SATURATION palette, easy on the eyes: off-white background, neutral light-gray cards with thin
slate-gray borders and soft subtle shadows, dark slate-gray text, and ONE muted accent (desaturated teal /
blue-gray) used sparingly for headings and small chapter badges. Avoid bright/vivid colors and rainbow-colored
cards; keep everything monochrome-leaning with the single accent — EXCEPT keep recognizable real service/tool
icons (Microsoft Excel, Python, SQLite, Streamlit, Plotly, Playwright) in their familiar shape and colors so
they are easy to identify; just don't oversaturate the surrounding card backgrounds. Do NOT invent a "Ruff"
logo or a "Lean" logo; for code quality use a plain generic icon (a magnifying glass over code with a small
checkmark), and for formal verification use a plain generic icon (a "∀" symbol inside a shield with a small checkmark).

GOAL: make it obvious WHICH CHAPTER builds WHICH PART, but WITHOUT any connector lines or arrows between the
chapter cards and the diagram (those look cluttered — do NOT draw them). Convey the mapping in two quiet ways
only: (a) tag each architecture component with a small round chapter badge (e.g. "Ch1"); (b) give each bottom
chapter card a short scope note ("→ builds ..."). The only arrows allowed are (i) the vertical layer-flow
arrows between the three architecture layers and (ii) the horizontal data-pipeline arrows inside the Data Layer
(Excel → seed.py → SQLite). Do NOT add any other connector lines. Cross-cutting chapters are noted as spanning the whole app.

== TOP: 3-layer architecture ==
On the left, stack each layer's label (icon + English name + Japanese name) vertically, connected top-to-bottom with arrows.

1) Frontend Layer / フロントエンド層 (Streamlit / browser icon)
   - One app-screenshot-style card:
     * "Equipment Dashboard / 設備ダッシュボード" [badge Ch2]: dashboard with line charts, bar charts, KPI metrics
2) Application Layer / アプリケーション層 (Python / gear icon)
   - Two code-file boxes:
     * db/connection.py (DB接続・設定) [badge Ch2]
     * db/alerts.py (アラート検索 find_alerts・仕様は Lean で証明) [badge Ch6]
3) Data Layer / データ層 — show a LEFT-TO-RIGHT data pipeline with small horizontal arrows between the three
   stages (this is the Chapter 1 build flow):
   sample_data.xlsx (green Microsoft Excel icon) [Ch1]  →  seed.py (blue/yellow Python icon, generation script) [Ch1]
   →  SQLite database (SQLite cylinder/logo icon) holding 3 tables:
      equipment(設備マスタ 8レコード)[Ch1] / sensor_readings(センサー計測値 1,152レコード)[Ch1]
      / status_logs(ステータス変更 5レコード)[Ch1]

== BOTTOM: chapter roadmap, 6 UNIFORM neutral cards in a single horizontal row (left-to-right progression) ==
All cards share the same light-gray style and the same width; differentiate only by a numbered badge (1–6) +
the single muted accent, plus a small recognizable tool icon per card: Ch1 spec/document, Ch2 Streamlit+Plotly,
Ch3 Playwright, Ch4 skill/gear, Ch5 generic code-quality icon (magnifying glass over code with a checkmark — NOT
a Ruff logo), Ch6 generic formal-verification icon ("∀" in a shield with a checkmark — NOT a Lean logo).
Each card: heading "Chapter N — method (EN) / method (JP)" + subtitle (EN/JP) + 3 lines (構成: / AI手法: / 所要:).
Keep the card text compact so all 6 cards fit in one row without overlapping.
No connector lines between cards and the diagram; the scope note inside each card carries the mapping.

1) Chapter 1 — Spec駆動開発 / DB Foundation・DB基礎構築   → builds the Data Layer
   構成: schema.sql, seed.py, test_seed.py
   AI手法: 構造化された設計書 → コード自動生成
   所要: 約1時間
2) Chapter 2 — Plan then Execute / Dashboard UI・ダッシュボードUI   → builds Equipment Dashboard + db/connection.py
   構成: Streamlit app, Plotly charts, equipment selector
   AI手法: 軽量な計画 → 短いイテレーション
   所要: 約1時間
3) Chapter 3 — Agent Skills / UI Testing・UI動作確認   → verifies the Equipment Dashboard
   構成: playwright-cli, スクリーンショット, ビデオ録画
   AI手法: AIエージェントにスキルを追加
   所要: 約30分
4) Chapter 4 — Agent Skills / Skill Development・スキル開発   → builds an agent skill over the data
   構成: skills CLI, skill-creator, 日報スキル(daily-operations-report)
   AI手法: 対話でスキルを自作・Progressive Disclosure で改善
   所要: 約50分
5) Chapter 5 — Static Analysis / Code Quality・コード品質   → cross-cutting: whole-app code quality
   構成: Ruff linter, 型チェック, フォーマット
   AI手法: ツール出力 → AI自動修正
   所要: 約15分
6) Chapter 6 — Property-Based Testing & Formal Verification / PBTと形式検証 (Lean 4)   → cross-cutting: checks app logic against a proven spec
   構成: Hypothesis(PBT), Lean 4, 仕様・定理, 証明付きテストオラクル
   AI手法: 証明器のエラーを返してAIが証明を修正
   所要: 約1時間

Note (small print under the cards): Chapters progress left to right. Chapter 3 can be skipped where browser
automation is not permitted. Chapters 5 and 6 apply across the whole app.
Output size: 3072x1536.
-->

> [!NOTE]
> 本ハンズオン全体で約100クレジットを使用します。

> [!WARNING]
> 各チャプターは続きから行うことを推奨します。これは LLM が非決定的な出力をした結果として進行が詰まる可能性があるためです。

### ch1: Spec駆動開発 - プロジェクト基盤 & DB（所要時間: 約1時間）

**AI手法**: Spec駆動開発（[spec-kit](https://github.com/github/spec-kit)）

DB スキーマとシードデータ生成の基盤を作成します。Spec ファイルに要件を記述し、AI にコードを生成させます。

- [ch1 README](./ch1/README.md)

**開始状態**: `pyproject.toml` + 仕様書のみ（コードなし）
**完成形**: → ch2 の開始状態

```bash
cd ch1
# Claude Code で開いて演習を実施
```

### ch2: Plan then Execute - ダッシュボード & 設備詳細ページ（所要時間: 約1時間）

**AI手法**: Plan then Execute（Claude Code のネイティブ プランモード）

- [ch2 README](./ch2/README.md)

KPI 指標、設備一覧テーブル、ステータス分布チャート、設備詳細ページを含むダッシュボードを作成します。

**開始状態**: ch1完成コード（DB基盤）
**完成形**: → ch3 の開始状態

```bash
cd ch2 && uv sync
uv run python db/seed.py
uv run streamlit run app.py
```

### ch3: Agent Skills - playwright-cliによるUI動作確認（所要時間: 約30分）

**AI手法**: Agent Skills（playwright-cli スキル）

- [ch3 README](./ch3/README.md)

Agent Skills で playwright-cli スキルを導入し、ブラウザ自動操作によるUI動作確認を体験します。ブラウザ自動操作が許可されない環境では、この章を飛ばして ch4 に進んでください。

**開始状態**: ch2完成コード（DB + UI）
**完成形**: → ch4 の開始状態

```bash
cd ch3 && uv sync
uv run python db/seed.py
uv run streamlit run app.py
```

### ch4: Agent Skills - skill-creator によるスキル開発（所要時間: 約50分）

**AI手法**: Agent Skills（`vercel-labs/skills` CLI + Anthropic 公式 `skill-creator` + `claude-code-guide` / `AskUserQuestion`）

- [ch4 README](./ch4/README.md)

pnpm + `minimum-release-age=30240`（21日）で `skills` CLI をセキュアに固定導入。`anthropics/skills` から `skill-creator` を取り込み、設備稼働日報スキル `daily-operations-report` を対話で作成・Progressive Disclosure で改善します。さらに **組み込みサブエージェント `claude-code-guide` での仕様調査** と **`AskUserQuestion` でのスキル対話化** も重ね、Agent Skills の実運用感覚を一通り体験できる構成です。

**開始状態**: ch3完成コード（DB + UI。ch3 はコードを変更しないため ch2 完成コードと同じ）
**完成形**: → ch5 の開始状態

```bash
cd ch4 && uv sync
uv run python db/seed.py
uv run streamlit run app.py

# 別ターミナル
cd ch4 && pnpm install
pnpm exec -- skills add anthropics/skills --skill skill-creator -a claude-code -y
```

### ch5: ruffによる静的解析改善（所要時間: 約15分）

**AI手法**: 任意（プロンプトのみ）

- [ch5 README](./ch5/README.md)

ruff を使い、既存コードの品質を静的解析で改善します。

**開始状態**: ch4完成コード（DB + UI）
**完成形**: → ch6 の開始状態

```bash
cd ch5 && uv sync
uv run ruff check .
```

### ch6: プロパティベーステストと Lean4 による形式検証（所要時間: 約1時間）

**AI手法**: 検証器付きのループ（Hypothesis によるプロパティベーステスト + Lean の証明検査）

- [ch6 README](./ch6/README.md)

アラート検索 `find_alerts` を題材に、Hypothesis で性質テストを書いてバグを見つけます。続けて、仕様を Lean で書いて性質を証明し、仕様と一致することを証明した判定器でテストの合否を判定します。性質テストでは見逃すバグを、判定器が見つける流れを体験します。

**開始状態**: ch5完成コード（DB + UI + テスト + ruff適用済み）+ 本章用のファイル（`db/alerts.py`、`tests/test_alerts_spec.py`、`lean/`）
**完成形**: → [ch6_fin](./ch6_fin/README.md)

```bash
cd ch6 && uv sync
uv run python db/seed.py
cd lean && lake build AlertSpec && cd ..
```
