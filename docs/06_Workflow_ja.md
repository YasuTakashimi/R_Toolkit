# ワークフロー（スクリプト連携）

*[English version here / 英語版はこちら](06_Workflow.md)*
*[← ドキュメント全体ガイドに戻る](00_README_ja.md)*

このページでは，4つのスクリプト（R_Scale / R_Eye → R_Stat → R_Graph）が，どのフォルダの何を，次にどこへ受け渡すのかを説明します．各スクリプトの詳しい使い方は，それぞれの個別マニュアルを参照してください．

---

## 1. 全体の流れ

```
[画像]
   │
   ▼
R_Scale.ijm  または  R_Eye.ijm          （ImageJ：粒子検出・R 計算）
   │   出力: output_R_Scale/ または output_R_Eye/
   │        └ Particle_R_<sample>.csv / Methods_<sample>.txt
   │
   │  ★手動コピー（＋R_Scale なら Sieve_Analysis.csv も用意）
   ▼
input_R_Stat/
   │
   ▼
R_Stat.R                                （R：統計解析）
   │   出力: output_R_Stat/
   │        └ Stats_*.csv / Histogram_*.csv / Methods_R_Stat.txt
   │
   │  （自動：R_Graph が output_R_Stat を直接読む）
   ▼
R_Graph.R                               （R：作図）
   │   出力: output_R_Graph/
   │        └ *.png / *.pdf
   ▼
[図表・統計値]
```

ポイントは，**手動コピーが必要なのは1箇所だけ**（ImageJ の出力を `input_R_Stat/` へ）という点です．R_Stat → R_Graph は自動的につながります．

---

## 2. 各スクリプトが選ぶフォルダと入出力

| スクリプト | 選択するフォルダ | 読む入力 | 書き出す出力 |
|---|---|---|---|
| R_Scale.ijm | `input_R_Scale` | 原画像 | `output_R_Scale/` |
| R_Eye.ijm | `input_R_Eye` | 原画像 | `output_R_Eye/` |
| R_Stat.R | `input_R_Stat` | `Particle_R_*.csv`（+R_Scale なら `Sieve_Analysis.csv`） | `output_R_Stat/` |
| R_Graph.R | `output_R_Stat` | R_Stat の出力 | `output_R_Graph/` |

> R_Graph.R だけは `output_` フォルダを選びます（R_Stat の出力をそのまま読むため）．他の3つは `input_` フォルダを選びます．

---

## 3. つなぎ目の詳細

### つなぎ目 1：ImageJ → R_Stat（手動コピー）

ImageJ マクロの出力 `Particle_R_*.csv` を，自分で `input_R_Stat/` にコピーします．

**R_Scale 経路の場合：**
- `output_R_Scale/Particle_R_*.csv` を `input_R_Stat/` へコピー
- さらに **`Sieve_Analysis.csv` を自分で用意**して `input_R_Stat/` に置く（形式は [04_R_Stat_ja.md](04_R_Stat_ja.md) 参照）

**R_Eye 経路の場合：**
- `output_R_Eye/Particle_R_*.csv` を `input_R_Stat/` へコピー
- `Sieve_Analysis.csv` は不要

> R_Scale 経路では，すべてのサンプルが正常完了すると，ImageJ がコピーすべきファイル名を案内するダイアログを表示します．

### つなぎ目 2：R_Stat → R_Graph（自動）

R_Graph.R は `output_R_Stat/` を直接読むため，手動コピーは不要です．R_Stat.R を実行したあと，R_Graph.R を実行して `output_R_Stat` フォルダを選ぶだけです．

---

## 4. 経路ごとの完全な流れ

### R_Scale 経路（篩分析あり・粒径も計測）

1. `input_R_Scale/<sample>/` に画像を配置
2. **R_Scale.ijm** を実行 → `output_R_Scale/Particle_R_*.csv`
3. `Particle_R_*.csv` を `input_R_Stat/` にコピー
4. `Sieve_Analysis.csv` を作成して `input_R_Stat/` に配置
5. **R_Stat.R** を実行（`input_R_Stat` を選択）→ `output_R_Stat/` に統計・ヒストグラム
6. **R_Graph.R** を実行（`output_R_Stat` を選択）→ `output_R_Graph/` に最大5種類の図

### R_Eye 経路（篩なし・*R* のみ）

1. `input_R_Eye/<sample>/` に画像を配置
2. **R_Eye.ijm** を実行 → `output_R_Eye/Particle_R_*.csv`
3. `Particle_R_*.csv` を `input_R_Stat/` にコピー（Sieve_Analysis.csv 不要）
4. **R_Stat.R** を実行（`input_R_Stat` を選択）→ `output_R_Stat/` に統計・ヒストグラム
5. **R_Graph.R** を実行（`output_R_Stat` を選択）→ `output_R_Graph/` に *R* ヒストグラム（Fig3.1）

---

## 5. フォルダ名の固定ルール

次のフォルダ名は**変更できません**．スクリプトがこの名前を前提に動作します．

| フォルダ名 | 役割 | 作成方法 |
|---|---|---|
| `input_R_Scale` | R_Scale の入力（画像） | 自分で作る |
| `output_R_Scale` | R_Scale の出力 | 自動生成 |
| `input_R_Eye` | R_Eye の入力（画像） | 自分で作る |
| `output_R_Eye` | R_Eye の出力 | 自動生成 |
| `input_R_Stat` | R_Stat の入力（CSV） | 自分で作る |
| `output_R_Stat` | R_Stat の出力 | 自動生成 |
| `output_R_Graph` | R_Graph の出力 | 自動生成 |

サンプルフォルダ名・ファイル名には，**カンマ（,）・パイプ（|）・`..`・`/`・`\`** を使えません（CSV の破損やパスの誤りを防ぐため）．

---

## 6. 経路を混ぜないこと

1回の R_Stat.R / R_Graph.R の実行では，**R_Scale 経路と R_Eye 経路を混在させないでください**．`input_R_Stat/`（または `output_R_Stat/`）に両経路のファイルが混ざっていると，スクリプトはエラーで停止します．

別経路の解析を行うときは，`input_R_Stat/` と `output_R_Stat/` の中身を入れ替える（または別のプロジェクトフォルダを用意する）ようにしてください．

---

## 7. 各スクリプトの詳細

| スクリプト | マニュアル |
|---|---|
| R_Scale.ijm | [02_R_Scale_ja.md](02_R_Scale_ja.md) |
| R_Eye.ijm | [03_R_Eye_ja.md](03_R_Eye_ja.md) |
| R_Stat.R | [04_R_Stat_ja.md](04_R_Stat_ja.md) |
| R_Graph.R | [05_R_Graph_ja.md](05_R_Graph_ja.md) |

フォルダ構造の全体像は [07_Folder_Structure_ja.md](07_Folder_Structure_ja.md) を参照してください．
