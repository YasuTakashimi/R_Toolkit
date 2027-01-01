# R_Toolkit ドキュメント — 全体ガイド

*[English version here / 英語版はこちら](00_README.md)*
*[← トップ README に戻る](../README_ja.md)*

このページは R_Toolkit のドキュメント全体の入口です．「どこから読めばよいか」「自分の試料にどの経路を使えばよいか」が分かるように構成しています．各スクリプトの詳しい使い方は，それぞれの個別ページにまとめてあります．

---

## 1. はじめに読む順番

R_Toolkit を初めて使う方は，次の順で読むことをおすすめします．

1. **[01_Getting_Started_ja.md](01_Getting_Started_ja.md)** — Fiji と R のインストール，最初の1回の通し手順
2. 自分の試料に合う経路（R_Scale か R_Eye）を下の「2. 経路の選び方」で確認
3. 選んだ経路の個別マニュアル（**[02_R_Scale_ja.md](02_R_Scale_ja.md)** または **[03_R_Eye_ja.md](03_R_Eye_ja.md)**）
4. 統計・作図（**[04_R_Stat_ja.md](04_R_Stat_ja.md)** → **[05_R_Graph_ja.md](05_R_Graph_ja.md)**）

すでに使い方が分かっている方は，下の「4. ドキュメント一覧」から必要なページへ直接進んでください．

---

## 2. 経路の選び方（R_Scale か R_Eye か）

R_Toolkit には2つの解析経路があります．**試料の粒径がそろっているかどうか**で選びます．

| 判断のポイント | R_Scale を選ぶ | R_Eye を選ぶ |
|---|---|---|
| 試料の粒径 | 幅がある（粒径分布を見たい） | おおむねそろっている |
| 篩分析 | 行う | 行わない |
| スケール較正（px/mm） | 行う（mm 単位の粒径も出力） | 行わない（*R* のみ・px 単位） |
| 統計の重み付け | 篩クラスで加重 | 非加重 |
| 典型的な対象 | 河川礫・海浜砂など自然堆積物 | 工業製品・特定運搬様式の堆積物・粒径を揃えた試料 |

### 出力される CSV の違い

両経路とも `Particle_R_<sample>.csv` という名前で粒子データを出力しますが，**列構成が異なります**．

- **R_Scale**：`sieve_phi`（篩クラス）と `Scale_pxPerMm`（スケール）の列を含む
- **R_Eye**：これらの列を含まない（*R* と形状量のみ）

この列の有無を **R_Stat.R が自動判別**し，加重統計（R_Scale）か非加重統計（R_Eye）かを切り替えます．そのため，1回の R_Stat.R 実行では，どちらか一方の経路の CSV のみを処理します（混在させるとエラーで停止します）．

> **補足：** R_Eye はスケール較正を行わないため，粒径を mm 単位で出力しません．粒径分布が必要な場合は R_Scale を使ってください．

---

## 3. 全体の流れ（地図）

```
試料の粒径はそろっている？
        │
   ┌────┴────┐
  No          Yes
   │            │
R_Scale.ijm   R_Eye.ijm        ← ImageJ：粒子検出・R 計算
   │            │
   └─── Particle_R_*.csv ───┐
                            │
                       （input_R_Stat にコピー）
                            │
                        R_Stat.R          ← R：統計解析
                            │
              Stats_*.csv / Histogram_*.csv
                            │
                       （自動で受け渡し）
                            │
                        R_Graph.R         ← R：作図
                            │
                       *.png / *.pdf
```

ImageJ 層（R_Scale / R_Eye）は経路名を出力ファイル名に付けず，R 層（R_Stat / R_Graph）の成果物のみ `_R_Scale` / `_R_Eye` を付けて区別します．スクリプト間のデータ受け渡しの詳細は [06_Workflow_ja.md](06_Workflow_ja.md) を参照してください．

---

## 4. ドキュメント一覧

| ファイル | 内容 | こんなときに読む |
|---|---|---|
| [01_Getting_Started_ja.md](01_Getting_Started_ja.md) | インストールと最初の通し手順 | 環境構築から始めたい |
| [02_R_Scale_ja.md](02_R_Scale_ja.md) | R_Scale.ijm の詳細マニュアル | 篩分析ありで解析したい |
| [03_R_Eye_ja.md](03_R_Eye_ja.md) | R_Eye.ijm の詳細マニュアル | 篩なしで解析したい |
| [04_R_Stat_ja.md](04_R_Stat_ja.md) | R_Stat.R の詳細マニュアル | 統計値の意味・出力を知りたい |
| [05_R_Graph_ja.md](05_R_Graph_ja.md) | R_Graph.R の詳細マニュアル | 図の種類・カスタマイズを知りたい |
| [06_Workflow_ja.md](06_Workflow_ja.md) | スクリプト連携・データ受け渡し | 全体の流れを詳しく知りたい |
| [07_Folder_Structure_ja.md](07_Folder_Structure_ja.md) | フォルダ構造 | フォルダの作り方・命名規則を知りたい |
| [08_Formulas_ja.md](08_Formulas_ja.md) | 数式・係数・参照論文 | *R* の計算式を確認したい |
| [09_FAQ_ja.md](09_FAQ_ja.md) | よくある質問・エラー対処 | 困ったとき |
| [10_Citation_License_ja.md](10_Citation_License_ja.md) | 引用・ライセンス | 論文に使う・引用方法を知りたい |

---

## 5. 用語について

ドキュメント全体で使う主な用語（*R*・円形度・アスペクト比・篩クラスなど）の意味と数式は，**[08_Formulas_ja.md](08_Formulas_ja.md)** にまとめてあります．用語の意味が分からなくなったら，そちらを参照してください．

この説明書では，斜体の *R* は円磨度パラメータ，立体の R はソフトウェアの名前です．

---

*このページはドキュメントの入口です．迷ったら [01_Getting_Started_ja.md](01_Getting_Started_ja.md) から始めてください．*
