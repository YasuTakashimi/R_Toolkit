# R_Graph.R マニュアル

*[English version here / 英語版はこちら](05_R_Graph.md)*
*[← ドキュメント全体ガイドに戻る](00_README_ja.md)*

R_Graph.R は，R_Stat.R が出力した統計データを読み込み，円磨度 *R* と粒度に関する図（ヒストグラム・バイオリンプロットなど）を描画する R スクリプトです．

---

## 1. R_Graph とは

R_Graph.R は，`output_R_Stat/` にある R_Stat.R の出力を読み込み，PNG と PDF の図を生成します．

R_Stat.R と同様に，`output_R_Stat/` 内のファイル名から **R_Scale 経路か R_Eye 経路かを自動判別**します（`Histogram_R_Scale_*.csv` があれば R_Scale，`Histogram_R_Eye_*.csv` があれば R_Eye）．両方が混在しているとエラーで停止します．

> R_Graph.R は RStudio 上で **Source 実行**してください（Ctrl+Enter での全選択実行は避けてください）．理由は [01_Getting_Started_ja.md](01_Getting_Started_ja.md) を参照してください．

---

## 2. 事前準備

R_Graph.R を実行する前に，**R_Stat.R を実行して `output_R_Stat/` に統計ファイルが出力されている**必要があります．R_Graph.R はこのフォルダを入力として読み込みます．

```
任意のプロジェクトフォルダ/
├── output_R_Stat/          ← R_Stat.R の出力（R_Graph の入力）
└── output_R_Graph/         ← R_Graph.R の出力（自動生成）
```

---

## 3. 実行手順

### 3.1 Source 実行

RStudio で `scripts/R_Graph.R` を開き，**Source** ボタン（Ctrl+Shift+S）で実行します．

### 3.2 output_R_Stat フォルダの選択

フォルダ選択ダイアログで **`output_R_Stat` フォルダ**を選びます（`input` ではなく `output` です）．フォルダ名が `output_R_Stat` でないと，警告を出してそのまま続けます．警告が出たら，選んだフォルダが正しいか確認してください．

### 3.3 入力モードの自動判別（R_Scale 経路）

R_Scale 経路では，2つの入力モードが自動的に選ばれます．

| モード | 条件 | 動作 |
|---|---|---|
| from_output | `output_R_Stat/` に `Histogram_R_Scale_*.csv` がある | R_Stat の出力を読んで作図（通常） |
| from_raw | 上記がない | `input_R_Stat/` の生 CSV から再計算して作図（フォールバック） |

通常は from_output が使われます．R_Eye 経路では from_output のみです．

---

## 4. 出力される図

経路によって出力される図が異なります．R_Eye は *R* ヒストグラム（Fig3.1）のみ，R_Scale は最大5種類が出力されます（Compare_R_mean は，サンプルが2つ以上のときだけです）．

### 4.1 Fig3.1 — *R* ヒストグラム（両経路）

*R* 値の度数分布を示すヒストグラムです．最頻値などの位置に縦線が引かれます．

- R_Scale：`<sample>_Fig3.1_R_histogram_R_Scale.png` / `.pdf`（篩加重）
- R_Eye：`<sample>_Fig3.1_R_histogram_R_Eye.png` / `.pdf`（カウントベース，Y 軸は Frequency [%]）

<img src="images/R_Eye_Kajikawa.png" alt="R_Eye 経路の R ヒストグラムの例．加治川の礫50個．平均 0.858．" width="600">

> R_Eye 経路の例です．新潟県加治川の礫50個を，空を背景に撮った写真1枚から測りました（撮影の様子は [01_Getting_Started_ja.md](01_Getting_Started_ja.md)）．R_Scale 経路の例は [README](../README_ja.md) にあります．

> 図中の中央値（Md）は，R_Scale 経路ではビンの中点から求めた値，R_Eye 経路では粒子ごとの *R* から求めた値です．R_Scale 経路の値は，粒子ごとの中央値よりビン幅のおよそ半分（0.025 なら約 0.0125）低く出ます．詳しくは [04_R_Stat_ja.md](04_R_Stat_ja.md) 第5節を参照してください．

### 4.2 Fig3.2 — 粒度ヒストグラム（R_Scale のみ）

篩分析に基づく粒度分布のヒストグラムです．横軸は粒径（φ単位）．

`<sample>_Fig3.2_GrainSize_histogram_R_Scale.png` / `.pdf`

### 4.3 Fig3.3 — 粒度クラス別 *R* 分布・バイオリンプロット（R_Scale のみ）

篩クラスごとに *R* の分布をバイオリンプロットで示します．粒径によって円磨度がどう変わるかを見られます．

`<sample>_Fig3.3_R_violin_by_grainsize_R_Scale.png` / `.pdf`

### 4.4 Fig3.4 — *R* 中央値 vs 粒径中央値（R_Scale のみ）

*R* の中央値と粒径の中央値の関係を，四分位（Q1〜Q3）のエラーバー付きでプロットします．複数サンプルをまとめて比較できます．*R* の中央値と四分位は，ビンの中点から求めた値です（4.1 の注を参照）．

`<sample(s)>_Fig3.4_R_vs_GrainSize_quartiles_R_Scale.png` / `.pdf`

### 4.5 Compare_R_mean — サンプル比較（R_Scale のみ）

全サンプルの加重平均 *R* を並べて比較する図です．サンプルが2つ以上のときだけ出力されます．

`Compare_R_mean.png` / `.pdf`

---

## 5. 出力形式

- すべての図は **PNG（300 dpi）と PDF の両方**で出力されます
- 図のサイズ指定は **mm 単位**です
- PNG は印刷・スライド用，PDF はベクター形式で論文・拡大用に向いています

---

## 6. 出力ファイルの場所

すべての図は `output_R_Graph/` に保存されます．

```
output_R_Graph/
├── SampleA_Fig3.1_R_histogram_R_Scale.png
├── SampleA_Fig3.1_R_histogram_R_Scale.pdf
├── SampleA_Fig3.2_GrainSize_histogram_R_Scale.png
├── ...
└── Compare_R_mean.pdf
```

---

## 7. よくあるエラーと対処

| エラー | 原因 | 対処 |
|---|---|---|
| 経路混在で停止 | `output_R_Stat/` に R_Scale と R_Eye の両方のヒストグラム CSV がある | どちらか一方だけ残す |
| フォルダ名の警告 | `output_R_Stat` 以外のフォルダを選んだ | `output_R_Stat` を選ぶ |
| 図が生成されない | R_Stat.R を先に実行していない | 先に R_Stat.R を実行する |
| `ggplot2` 関連のエラー | パッケージ未インストール | `install.packages("ggplot2")` を実行 |

---

## 8. 次のステップ

これで，画像 → 粒子検出 → 統計 → 作図 の一連の流れが完了します．スクリプト全体の連携については [06_Workflow_ja.md](06_Workflow_ja.md) を，図の元になる統計量については [04_R_Stat_ja.md](04_R_Stat_ja.md) を参照してください．
