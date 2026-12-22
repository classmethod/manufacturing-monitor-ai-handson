---
name: sync-chapters
description: 各章（ch1〜ch6_fin）の共有ファイルが正しく同期されているか検証し、不整合があれば修正する
allowed-tools: Bash, Read, Edit, Glob, Grep
---

各章間の共有ファイルの同期を検証し、不整合があれば修正してください。本スキルの対象は `claude-code/` 配下の各章のみで、`kiro/` 配下は対象外。

## 章の進行と各ディレクトリの役割

- 各 `claude-code/chN/` ディレクトリは章Nの演習の**開始時点**のファイルを含む
- 章Nの演習で作成されるファイルは `claude-code/ch(N+1)/` の開始時点に含まれる
- ch3（playwright-cli）はコードを変更しないため、ch4 の開始時点は ch3 の開始時点と同じ
- `claude-code/ch6_fin/` はch6の**完成形**（演習の出力結果の一例）で、ハンズオン全体の完成形
- ch1 は spec-kit ベースのチュートリアルとして再構成されており、`db/schema.sql` / `db/seed.py` / `db/connection.py` の **ソースオブトゥルース** となる。下流章 (ch2〜ch6_fin) はこのスキーマ・実装を起点に増分する

## 共有ファイルの同期ルール

以下の各ペアで、記載されたファイルは完全に同一でなければならない。

| 比較                 | 同一であるべきファイル                                                                                                                                        |
| -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ch1 → ch2            | `db/__init__.py`, `db/schema.sql`, `db/seed.py`, `db/connection.py` (最小実装), `sample_data.xlsx`                                                            |
| ch2 → ch3 / ch4      | `db/__init__.py`, `db/schema.sql`, `db/seed.py`, `sample_data.xlsx`, `tests/__init__.py`, `tests/test_seed.py` (`db/connection.py` は ch3 以降で拡張版に切替) |
| ch3 ↔ ch4 (Python側) | `app.py`, `db/connection.py`, `pages/01_equipment_dashboard.py`, `tests/__init__.py`, `tests/test_seed.py`, `db/schema.sql`, `db/seed.py`                     |
| ch3 / ch4 → ch5      | 上記 + `app.py`, `db/connection.py`, `pages/01_equipment_dashboard.py`                                                                                        |
| ch5 → ch6            | `sample_data.xlsx`, `db/__init__.py`, `db/schema.sql`, `tests/__init__.py` は同一。その他のPythonファイルはruff適用済みで差分あり                             |
| ch6 → ch6_fin        | ch6 の全ファイル（`README.md`, `pyproject.toml`, `uv.lock` を除く）。ただし `lean/AlertSpec.lean` は除く                                                      |

注: ch1 の `db/connection.py` は **最小実装** (connect / apply_schema / DB_PATH のみ)、ch3 以降の `db/connection.py` はそれを **拡張** したもの (THRESHOLDS / PARAM_LABELS / get_connection / query_df を追加) で、両者は同一にはならない。ch1 → ch2 の `db/connection.py` は同期対象だが、ch2 → ch3 で拡張版に切り替わる。

## ch5 → ch6 の期待差分（ruff適用と ch6 用ファイルの追加）

ch5の演習（ruff check --fix + ruff format）により、ch6では以下のファイルにフォーマット・lint修正が適用されている。

- `app.py` — ruff format適用
- `db/connection.py` — import順序修正 (I001)
- `db/seed.py` — 行長修正 (E501)
- `pages/01_equipment_dashboard.py` — import順序修正、`zip()` に `strict=True` 追加
- `tests/test_seed.py` — `zip()` に `strict=True` 追加
- `tests/test_app.py` — ruff format適用
- `tests/test_connection.py` — ruff format適用（変更なしの場合もある）

加えて、ch6 の演習の題材として以下のファイルが開始時点で追加されている。

- `db/alerts.py` — アラート検索の実装 `find_alerts`
- `tests/test_alerts_spec.py` — 判定器 `alert-check` を呼ぶプロパティベーステスト
- `lean/` — Lean のプロジェクト（`lakefile.toml`, `lean-toolchain`, `lake-manifest.json`, `Main.lean`, `.gitignore`, 仕様の雛形 `AlertSpec.lean`）
- `images/` — README の図
- `.gitignore` — `.hypothesis/` を追加

## ch6_fin固有の差分（期待される差分）

ch6とch6_finで以下のファイルは差分があって正しい（ch6の演習の成果物）。

- `lean/AlertSpec.lean` — 仕様・定理・`checkSpec` / `checkSpec_iff` を証明済み（ch6 は型定義だけの雛形）
- `tests/test_alerts_property.py` — 新規（手順 2 のプロパティベーステストの一例）

ch6_fin に `images/` はない（ch6_fin の README は図を使わない）。

## 各章に存在すべきファイル

| ディレクトリ | 含むべきファイル（README.md, pyproject.toml, uv.lock, data/factory.db 以外）                                                                                                                                                                             |
| ------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ch1          | `db/__init__.py`, `db/schema.sql`, `db/seed.py`, `db/connection.py`, `sample_data.xlsx`, `CLAUDE.md`, `.gitignore`, `.claude/settings.json`, `.specify/` 一式, `specs/001-monitoring-data-foundation/` 一式                                              |
| ch2          | `dashboard.png`, `db/__init__.py`, `db/schema.sql`, `db/seed.py`, `db/connection.py` (ch1 と同一の最小実装), `sample_data.xlsx`, `tests/__init__.py`, `tests/test_seed.py`, `CLAUDE.md`, `.gitignore`, `.claude/settings.json`                           |
| ch3 / ch4    | ch2のファイル（`dashboard.png`, `CLAUDE.md`, `.claude/` 除く） + `app.py`, `pages/01_equipment_dashboard.py`。`db/connection.py` は ch1/ch2 の最小実装 + dashboard helper (THRESHOLDS / PARAM_LABELS / query_df) の **拡張版**。ch4 には加えて `images/` |
| ch5          | ch4のファイル（`images/`除く） + `tests/test_app.py`, `tests/test_connection.py`                                                                                                                                                                         |
| ch6          | ch5と同じファイル構成（ソースはruff適用済み） + `db/alerts.py`, `tests/test_alerts_spec.py`, `lean/` 一式, `images/`                                                                                                                                     |
| ch6_fin      | ch6のファイル（`images/`除く） + `tests/test_alerts_property.py`（`lean/AlertSpec.lean` は証明済み版）                                                                                                                                                   |

## pyproject.toml の同期ルール

各チャプターの `pyproject.toml` は `name` と `description` 以外、以下の期待差分に従う。

### 期待される依存構成

| ライブラリ | ch1 | ch2 | ch3 | ch4 | ch5 | ch6 / ch6_fin |
| ---------- | --- | --- | --- | --- | --- | ------------- |
| streamlit  | ✓   | ✓   | ✓   | ✓   | ✓   | ✓             |
| pandas     | ✓   | ✓   | ✓   | ✓   | ✓   | ✓             |
| plotly     | ✓   | ✓   | ✓   | ✓   | ✓   | ✓             |
| openpyxl   | ✓   | ✓   | ✓   | ✓   | ✓   | ✓             |
| pytest     | dev | dev | dev | dev | dev | dev           |
| ruff       |     |     |     |     | dev | dev           |
| hypothesis |     |     |     |     |     | dev           |

`✓` = `[project] dependencies`、`dev` = `[dependency-groups] dev`

### 期待される設定セクション

| セクション                  | ch1 | ch2 | ch3 | ch4 | ch5 | ch6 / ch6_fin |
| --------------------------- | --- | --- | --- | --- | --- | ------------- |
| `[tool.pytest.ini_options]` | ✓   | ✓   | ✓   | ✓   | ✓   | ✓             |
| `[tool.ruff]`               |     |     |     |     | ✓   | ✓             |
| `[tool.ruff.lint]`          |     |     |     |     | ✓   | ✓             |

### 検証ルール

1. 上記マトリクスと各 `pyproject.toml` の内容が一致すること
2. 後続チャプターで依存が意図せず消えていないこと（共通ライブラリ4つは全チャプターに必須）
3. ch6 と ch6_fin は `name`, `description` 以外の依存・設定が同一であること

## チェック手順

1. 各章ペア間で共有ファイルを `diff` で比較する
2. 各章の `pyproject.toml` を上記マトリクスと照合する
3. 各章に存在すべきでないファイル（例: ch3にtests/test_app.pyが入っている）がないか確認する
4. 不整合があれば一覧で報告する
5. 修正方針: ch1 を **schema/seed/connection の最小実装のソースオブトゥルース** とし、上流から下流に伝播する。下流章のソース実装（app.py / pages / dashboard helper / tests）は ch3 以降に固有の進化があるため、`db/schema.sql` / `db/seed.py` の **スキーマ整合性** を ch1 ベースに揃えた上で、各章のアプリ層は当該章の状態を維持する。ch6_fin 固有の差分は除く
6. ch5 → ch6 間はruff適用による差分が期待されるため、diffの内容がruff関連の変更のみかを確認する

## 除外対象

比較時に以下は無視する。

- `.venv/`, `__pycache__/`, `.pytest_cache/`, `.playwright-cli/`, `.hypothesis/`, `.ruff_cache/`, `lean/.lake/`
- `*.lock`, `*.db`, `.DS_Store`
- `README.md`
