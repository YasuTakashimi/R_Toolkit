# はじめに（Getting Started）

*[English version here / 英語版はこちら](01_Getting_Started.md)*
*[← ドキュメント全体ガイドに戻る](00_README_ja.md)*

このページでは，R_Toolkit を初めて使うための環境構築と，画像から図表までを一通り実行する手順を説明します．R_Scale 経路（篩あり）と R_Eye 経路（篩なし）の両方を取り上げます．

---

## 0. 撮影の推奨（最初に知っておくこと）

円磨度を正確に計測するには，**粒子のシルエットがくっきり識別できる画像**を用意することが重要です．**背面からの透過光（バックライト）撮影を推奨します．**

- **屋内：** ライトボックス（透過光テーブル）の上に粒子を置くと，輪郭が鮮明になります．
- **屋外：** 透明な板の上に粒子を置き，空を背景にして下から撮影すると，粒子の輪郭がはっきりします．曇りの日でも撮れます（下の図）．

<img src="images/Outdoor_photography.jpg" alt="野外での撮影の流れ．1 川原で礫を採る．2 透明な板の台を組み立て，カメラを上に向けて下に置く．3 板の上に礫を離して並べる．4 空を背景に，下から撮る．" width="800">

> 新潟県加治川の礫の例です．礫どうしが触れないように並べます．下から撮るので左右は逆になりますが，*R* の値には影響しません．写り込んだ枠は，不要物体を除去する画面で囲んで消します．R_Scale では，スケールの較正に使う定規も板の上に置いてください．
>
> **空の明るさにむらがあるときは，「Grain Type」の画面で「Opaque grains only」を選んでください．** 既定の「Standard」では，暗い雲の部分が粒子と判定され，近くの粒子とつながることがあります．この図の写真では，「Standard」で正しく分かれなかった礫も，「Opaque grains only」では50個すべてを1つずつ測れました．この設定は，礫のような不透明な粒子だけに使えます．どちらの設定でも，出力された二値化画像（PNG）で，粒子が1つずつ正しく取れているかを必ず確かめてください（[08_Formulas_ja.md](08_Formulas_ja.md) 第7節）．

> **必要な条件：背景が明るく，粒子が暗い写真を使ってください．** マクロは，明るさ 128〜255（0 が黒，255 が白）で最も多い値を背景の明るさとみなします．暗い背景に明るい粒子を置いた写真は測定できません．
>
> 輪郭がぼやけた画像や，粒子と背景のコントラストが低い画像では，二値化（白黒変換）がうまくいかず，粒子が検出されないことがあります．

---

## 1. インストール

### 1.1 Fiji（ImageJ）

ImageJ マクロ（`R_Scale.ijm` / `R_Eye.ijm`）を実行するために必要です．

1. [Fiji の配布ページ](https://imagej.net/software/fiji/downloads) の**いちばん上の表**から，お使いの OS 用のものをダウンロード（Windows パソコンの多くは `x86-64`）
2. 解凍して，自分のユーザーフォルダの中に置く（例：`C:\Users\ユーザー名\Fiji`．インストール作業は不要）
3. Fiji を起動できることを確認
4. Fiji の小さな横長の画面で，いちばん下の欄（ステータスバー）をクリックし，**Java 21** 以降と表示されることを確認

**要件：** ImageJ 2.x，Java 21 以降．

> **つまずきやすい点**
>
> - **ページの下のほうにある古い版（Java 8 用など）は選ばないでください．** R_Toolkit は Java 21 で動作を確かめています．
> - **「Portable (no JDK)」も選ばないでください．** Java が入っていないため，別に用意する必要があります．
> - **`C:\Program Files` には置かないでください．** Windows が Fiji の書き込みを止めるため，更新できなくなります．

### 1.2 R と RStudio

統計解析（`R_Stat.R`）と作図（`R_Graph.R`）に必要です．

**R を先に，RStudio を後に**入れてください．RStudio は R を使うための画面で，R 本体がないと動きません．

1. R 本体を [https://cloud.r-project.org](https://cloud.r-project.org) からダウンロードしてインストール
2. RStudio Desktop（無料）を [RStudio の配布ページ](https://docs.posit.co/ide/user/download.html) からダウンロードしてインストール（同じページで勧められる Positron は別のソフトです）
3. RStudio を起動し，左側の **Console** に `R version …` と表示されることを確認

最新の RStudio は，Windows 11 と macOS 15 以降に対応しています（2026年12月に確認）．それより古い OS では，[以前の版の一覧](https://docs.posit.co/supported-versions/rstudio.html) をご覧ください．

> **重要：** R スクリプトはフォルダ選択ダイアログに `rstudioapi` を使うため，**RStudio 上で実行する**ことを前提としています．R 単体やほかの IDE では動作を確認していません．
>
> また，R スクリプトは必ず **Source ボタン（または Ctrl+Shift+S）で実行**してください．**Ctrl+A → Ctrl+Enter による全選択実行は避けてください．** このスクリプトは自分自身のファイル位置を基準に共有関数 `lib/R_Utils.R` を読み込みますが，Ctrl+Enter 実行ではファイル位置が正しく取得できず，途中でエラー停止することがあります．

### 1.3 R パッケージ

RStudio を起動し，コンソールで次を実行してください．

```r
install.packages("rstudioapi")
install.packages("ggplot2")
```

終わったら，次の2行を実行してください．どちらも版の番号が表示されれば，準備は完了です．

```r
packageVersion("rstudioapi")
packageVersion("ggplot2")
```

| パッケージ | 用途 | 必要なスクリプト |
|---|---|---|
| `rstudioapi` | フォルダ選択ダイアログ | R_Stat.R・R_Graph.R |
| `ggplot2` | 作図 | R_Graph.R |

> `lib/R_Utils.R`（共有関数）はスクリプトが自動で読み込むため，個別のインストールは不要です．

### 1.4 R_Toolkit の入手

[GitHub リポジトリ](https://github.com/YasuTakashimi/R_Toolkit) から入手します．

- **方法 A（簡単）：** ページ右上の「Code」→「Download ZIP」でダウンロードし，解凍
- **方法 B（Git 利用者）：** `git clone https://github.com/YasuTakashimi/R_Toolkit.git`

解凍すると `scripts/` フォルダに 4 つのスクリプトと `lib/` が入っています．

---

## 2. フォルダの準備

解析を始める前に，入力フォルダを作ります．**フォルダ名は固定**で，変更できません．

### R_Scale 経路の場合

```
任意のプロジェクトフォルダ/
└── input_R_Scale/          ← この名前は固定
    ├── SampleA/            ← サンプルフォルダ（名前は自由）
    │   ├── image001.jpg
    │   └── image002.jpg
    └── SampleB/
        └── image001.jpg
```

### R_Eye 経路の場合

```
任意のプロジェクトフォルダ/
└── input_R_Eye/            ← この名前は固定
    └── SampleA/
        └── image001.jpg
```

### フォルダ・ファイル名の注意

- `input_R_Scale` / `input_R_Eye` の名前は変更不可
- サンプルフォルダ名・画像ファイル名に **カンマ（,）は使用不可**（CSV 出力が壊れます）
- サンプルフォルダ名に `..`，`/`，`\` は使用不可
- 対応画像形式：JPG，JPEG，TIF，TIFF，BMP，PNG
- `output_R_Scale` / `output_R_Eye` は実行時に自動生成されます（`input_R_*` と同じ階層に）

---

## 3. チュートリアル（画像から図表まで）

ここからは実際の解析の流れです．R_Scale と R_Eye で手順はほぼ同じですが，**R_Stat.R の入力で違いが1つあります**（後述）．

### ステップ 1：ImageJ マクロを実行する

1. Fiji を起動
2. メニューから **Plugins > Macros > Run...** を選ぶ
3. `R_Scale.ijm`（または `R_Eye.ijm`）を選んで開く（すぐに実行が始まる）
4. 起動画面（作者情報・引用情報）で「OK」
5. `input_R_Scale`（または `input_R_Eye`）フォルダを選択
6. 解析するサンプルを選ぶダイアログが出るので選択し，続く「Grain Type」の画面で設定を選ぶ（**迷ったら既定の「Standard」**）
7. 画像ごとに，不要物体（ラベル・スケールバー・ゴミ）を除去する画面が出る
   - 除去したい物体を矩形・多角形・フリーハンドで1つずつ囲む（粒子に触れない）→ OK で背景の明るさに合わせて消す
   - 写真の端に暗い部分があれば，それも同じように囲んで消す
   - すべて除去し終えたら「Yes - proceed to binarization」
8. 自動で二値化・粒子検出・*R* 計算が走り，`Particle_R_<sample>.csv` と，論文の方法を書くための記録 `Methods_<sample>.txt` が出力される

出力先は `output_R_Scale/`（または `output_R_Eye/`）です．

### ステップ 2：CSV を R_Stat の入力フォルダにコピーする

`output_R_Scale/`（または `output_R_Eye/`）にできた **`Particle_R_*.csv` を，`input_R_Stat/` フォルダにコピー**します．

```
任意のプロジェクトフォルダ/
└── input_R_Stat/           ← この名前は固定．自分で作る
    ├── Particle_R_SampleA.csv
    └── Particle_R_SampleB.csv
```

> **R_Scale 経路だけの追加手順：** R_Scale では，篩分析の結果をまとめた **`Sieve_Analysis.csv` も `input_R_Stat/` に置く必要があります**．これがないと R_Stat.R は停止します．R_Eye 経路では不要です．
>
> `Sieve_Analysis.csv` の形式は [04_R_Stat_ja.md](04_R_Stat_ja.md) を参照してください．

### ステップ 3：R_Stat.R を実行する（統計解析）

1. RStudio で `scripts/R_Stat.R` を開く
2. **Source** ボタン（または Ctrl+Shift+S）で実行（Ctrl+Enter での全選択実行は避けてください）
3. フォルダ選択ダイアログで `input_R_Stat` フォルダを選択
4. *R* ビン幅などの設定ダイアログに答える
5. 統計ファイルが `output_R_Stat/` に出力される

R_Stat.R は `Particle_R_*.csv` の列を見て，**R_Scale 経路か R_Eye 経路かを自動判別**します（`sieve_phi` 列の有無で判定）．

主な出力（経路により異なる）：
- R_Scale：`Stats_R_Scale_Summary.csv`，`Histogram_R_Scale_<sample>.csv` ほか
- R_Eye：`Stats_R_Eye_Summary.csv`，`Histogram_R_Eye_<sample>.csv`

### ステップ 4：R_Graph.R を実行する（作図）

1. RStudio で `scripts/R_Graph.R` を開く
2. **Source** ボタンで実行
3. フォルダ選択ダイアログで **`output_R_Stat` フォルダ**を選択（R_Stat の出力をそのまま読みます）
4. 図が `output_R_Graph/` に出力される

R_Graph.R も `output_R_Stat/` 内のファイル名から経路を自動判別します．

主な出力：
- R_Scale：`<sample>_Fig3.1_R_histogram_R_Scale.png` ほか複数の図
- R_Eye：`<sample>_Fig3.1_R_histogram_R_Eye.png`（*R* ヒストグラムのみ）

### ステップ 5：出力を確認する

`output_R_Graph/` に PNG・PDF の図ができていれば成功です．二値化画像（粒子検出の結果）は `output_R_Scale/<sample>/`（または `output_R_Eye/<sample>/`）に PNG で保存されています．粒子が正しく検出されているか，この二値化画像（背景が白，粒子が黒）で確認できます．

---

## 4. フォルダ全体のまとめ

最終的に，プロジェクトフォルダは次のようになります（R_Scale の例）．

```
任意のプロジェクトフォルダ/
├── input_R_Scale/          ← 原画像（自分で用意）
├── output_R_Scale/         ← R_Scale.ijm の出力（自動生成）
├── input_R_Stat/           ← Particle_R_*.csv + Sieve_Analysis.csv（自分でコピー・配置）
├── output_R_Stat/          ← R_Stat.R の出力（自動生成）
└── output_R_Graph/         ← R_Graph.R の出力（自動生成）
```

各経路のフォルダ構成の詳細は [07_Folder_Structure_ja.md](07_Folder_Structure_ja.md) を参照してください．

---

## 5. 次に読むページ

- 各マクロの詳しい使い方 → [02_R_Scale_ja.md](02_R_Scale_ja.md) / [03_R_Eye_ja.md](03_R_Eye_ja.md)
- 統計値の意味 → [04_R_Stat_ja.md](04_R_Stat_ja.md)
- 図の種類 → [05_R_Graph_ja.md](05_R_Graph_ja.md)
- うまくいかないとき → [09_FAQ_ja.md](09_FAQ_ja.md)
