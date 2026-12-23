# ch6 完成形: プロパティベーステストと Lean4 による形式検証

ch6 の演習完了後の状態です。ch5 までの全機能に加え、アラート検索 `find_alerts` のプロパティベーステストと、Lean で証明した仕様・判定器が入っています。

## 起動方法

以下の順番で実行してください。Lean のビルドには elan が必要です（[セットアップガイド](../SETUP.md)を参照）。

```bash
cd ch6_fin

# 1. 依存パッケージのインストール（初回 or pyproject.toml変更時）
uv sync

# 2. シードデータの生成（SQLiteにデータ投入）
uv run python db/seed.py

# 3. 証明と判定器のビルド（初回は Lean 本体のダウンロードに数分かかります）
cd lean && lake build && cd ..

# 4. テストの実行
uv run pytest -v

# 5. アプリの起動
uv run streamlit run app.py
```

テストの実行（4）は、判定器のビルド（3）のあとに行ってください。判定器が未ビルドの場合、`tests/test_alerts_spec.py` は失敗します。

## ch6 で追加したファイル

| ファイル                        | 内容                                                                                               |
| ------------------------------- | -------------------------------------------------------------------------------------------------- |
| `db/alerts.py`                  | アラート検索の実装 `find_alerts`                                                                   |
| `tests/test_alerts_property.py` | ch6 の手順 3 で書くプロパティベーステストの一例（5 つの性質を確かめる）                            |
| `tests/test_alerts_spec.py`     | 判定器 `alert-check` を呼ぶプロパティベーステスト                                                  |
| `lean/AlertSpec.lean`           | 仕様（`classify` / `hits` / `page` / `Spec`）、性質の定理、判定関数 `checkSpec` と `checkSpec_iff` |
| `lean/Main.lean`                | 判定器 `alert-check` の入出力（JSON Lines を読んで合否を返す）                                     |

`lean/AlertSpec.lean` には、ch6 の手順 6.1 の 3 つの定理に加え、手順 12.1 の `spec_sorted` と `spec_numFound_ignores_below` も証明済みです。

## 注意事項

- `tests/test_alerts_property.py` と `lean/AlertSpec.lean` は、演習で Claude Code が書くコードの一例です。演習での出力は、これと同じになるとは限りません
- `sorry` は残っていません。`grep -n "sorry" lean/*.lean` で確認できます
