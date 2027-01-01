<h1>
<picture>
<source media="(prefers-color-scheme: dark)" srcset="docs/images/R_Toolkit_banner_dark.png">
<img src="docs/images/R_Toolkit_banner.png" alt="R_Toolkit: roundness beyond circularity" width="816">
</picture>
</h1>

[![ImageJ Macro](https://img.shields.io/badge/ImageJ_Macro-1F5C4E)](scripts/) [![R](https://img.shields.io/badge/R-276DC3)](scripts/) [![Release](https://img.shields.io/github/v/release/YasuTakashimi/R_Toolkit?color=5F5F5F)](https://github.com/YasuTakashimi/R_Toolkit/releases) [![License: MIT](https://img.shields.io/badge/License-MIT-5F5F5F)](LICENSE) [![DOI](https://img.shields.io/badge/DOI-10.5281%2Fzenodo.20316299-0072B2)](https://doi.org/10.5281/zenodo.20316299) [![Paper](https://img.shields.io/badge/Paper-10.1186%2Fs40645--015--0078--x-1F5C4E)](https://doi.org/10.1186/s40645-015-0078-x)

*[English version here / 英語版はこちら](README.md)*

堆積粒子の円磨度パラメータ ***R***（Takashimizu & Iiyoshi, 2016）を，光学写真・顕微鏡画像・スキャナ画像から半自動で計測・統計解析・可視化する ImageJ マクロ + R スクリプト群．

> **はじめての方へ：** Fiji，R，RStudio の入れ方から，最初の1回の解析までを，[はじめに（Getting Started）](docs/01_Getting_Started_ja.md#1-インストール) で順に説明しています．

**バージョン：** 2.0（2026）  
**作者：** 髙清水 康博（新潟大学 教育学部 地学研究室）  
**ライセンス：** MIT License

---

## R_Toolkit の特長（Why R_Toolkit?）

**粒子の丸さを，写真から，誰でも，無料で測れます．**

- **すべて無料です．** 必要なソフトウェア（Fiji，R，RStudio）も無償で入手できます．画面の案内に沿って操作でき，プログラミングは必要ありません．
- **確かめられた円磨度の指標です．** *R* は，Krumbein (1941) の印象図による円磨度と高い相関を示します（81粒子で r = 0.937，2次回帰による）．計算が難しいフーリエやフラクタルを使う方法（0.940，0.939）と同程度です（Takashimizu & Iiyoshi, 2016，表3）．v2.0 で測り直しても r = 0.940 で，円形度だけの場合（0.841）を上回りました．
- **細長い粒子にも使えます．** 円形度は，輪郭がなめらかで丸くても，細長いだけで低くなります．*R* は，これをアスペクト比で補正します（下の図）．
- **測って終わりではありません．** 1粒ごとの値から，平均，中央値，分位点，最頻値を求め，分布の図までを一続きで描きます．篩分析と組み合わせれば，粒径クラスごとの重量で重みを付けた統計も得られます．

<img src="docs/images/R_concept.png" alt="円磨度パラメータ R の概念図．輪郭がでこぼこになると，円形度も R も下がる．なめらかなまま細長くなると，円形度は下がるが，R は高いまま変わらない．" width="800">

> 測り直しの方法と結果，*R* の限界，計算方法と値の読み方は，[docs/08_Formulas_ja.md](docs/08_Formulas_ja.md) をご覧ください．

### 画面の案内に沿って進めます

次にすることは，画面の案内が示します．写真ごとに，ラベルや定規を囲んで消すと，粒子が自動で検出されます（R_Scale では，その前に定規でスケールを較正します）．

写真は，室内のライトボックスでも，野外の空を背景にしても撮れます（[撮り方](docs/01_Getting_Started_ja.md#0-撮影の推奨最初に知っておくこと)）．

<img src="docs/images/R_Scale_workflow.png" alt="R_Scale の操作の流れ．1 写真を撮る．2 画面の案内を読む．3 定規を囲み，OK で消す．4 粒子が検出される．" width="800">

### 1つの値ではなく，分布で見る

円磨度は，1粒ではなく，多数の粒子で語るものです．R_Graph は，結果を，報告書や論文に使いやすい図にします．図は PNG と PDF の両方で出力されます．**PDF はベクター形式なので，拡大しても粗くならず，色，線，文字を Adobe Illustrator などで自由に編集できます．**

<img src="docs/images/R_Graph_H1.png" alt="実試料 H1 の R_Graph の出力2つ．R のヒストグラムと，R ごとに色分けした粒度のヒストグラム．1φ より細粒な粒子は，篩分析だけで，画像解析はしていない．" width="800">

> 実試料 H1 の結果です．下のグラフの灰色の部分（1φ より細粒）は，篩分析だけを行い，画像解析はしていません．粒径クラスごとの *R* の図や，試料どうしを比べる図も出力されます（[docs/05_R_Graph_ja.md](docs/05_R_Graph_ja.md)）．

---

## 概要（Overview）

R_Toolkit は，礫・砂粒子・工業粉体・マイクロプラスチック・砕石・鉄道バラストなどの粒子画像から，円磨度パラメータ ***R*** を計測する解析ツール群です．画像からの粒子検出（ImageJ）から，統計解析・グラフ出力（R）までを一貫して行えます．

円磨度 *R* は，円形度をアスペクト比で補正した指標で，細長い粒子で円形度が過小評価される従来手法の問題を解決します（Takashimizu & Iiyoshi, 2016）．

---

## 必要性（Statement of Need）

粒子の円磨度は，運搬距離・運搬様式・堆積環境を推定するための基礎的な指標です．しかし従来の円形度（circularity）は，細長い粒子に対して実際よりも低い値を返すため，円磨度の指標としては不正確でした．

Takashimizu & Iiyoshi (2016) は，円形度をアスペクト比で補正した新しいパラメータ *R* を提案し，この問題を解決しました．R_Toolkit は，この *R* を**誰でも・再現可能な形で**計測できるようにすることを目的としています．画像の二値化・粒子検出・形状計測・統計処理・作図の全工程を，透明なロジックで実装しており，ブラックボックスを避けています．

粒径分布のある試料（篩分析あり）と，粒径が均質な試料（篩なし）の両方に対応するため，2つの解析経路（R_Scale / R_Eye）を用意しています．

---

## 主な特徴（Key Features）

- 不要物体（ラベル・スケールバー・ゴミなど）の除去
- 自動二値化（Otsu 法の閾値を背景側へ寄せ，半透明の粒子の輪郭も残す．曇り空のように背景にむらがある写真用の設定も選べる）
- 粒子の自動検出と形状計測
- *R* 値・アスペクト比の CSV 出力
- サンプルごとの再解析・バージョン管理
- 論文の方法（Methods）を書くための記録（使った設定，写真ごとの閾値と粒子数，英語の下書き）の自動保存
- 篩加重統計（R_Scale 経路）／非加重統計（R_Eye 経路）の自動判別
- ヒストグラム・バイオリンプロット等の作図

---

## スクリプト一覧（Scripts at a Glance）

| スクリプト | 言語 | 役割 |
|---|---|---|
| `R_Scale.ijm` | ImageJ Macro | スケール較正あり版：粒径分布あり（篩分析あり） |
| `R_Eye.ijm` | ImageJ Macro | スケール較正なし版：粒径均質（篩なし・*R* のみ） |
| `R_Stat.R` | R | 統計解析（平均・分位点・最頻値・ヒストグラム等） |
| `R_Graph.R` | R | 可視化（ヒストグラム・バイオリンプロット等） |
| `lib/R_Utils.R` | R | 共有ユーティリティ関数群（自動読み込み） |

**経路の選び方：**
- **R_Scale** — 篩分析を行い，粒径ごとの円磨度分布を見たい試料に
- **R_Eye** — 粒径が揃った試料（工業製品・特定運搬堆積物など）に

---

## ワークフロー（Workflow）

```
[画像] → R_Scale.ijm または R_Eye.ijm  （ImageJ：粒子検出・R 計算）
            ↓ Particle_R_*.csv
         R_Stat.R                       （R：統計解析）
            ↓ Stats_*.csv / Histogram_*.csv
         R_Graph.R                      （R：作図）
            ↓ *.png / *.pdf
       [図表・統計値]
```

ImageJ マクロが粒子ごとの *R* 値を CSV に書き出し，R_Stat.R が統計値とヒストグラムを計算し，R_Graph.R がそれを図にします．各スクリプトの詳細は [docs/](docs/) を参照してください．

---

## 動作環境（Requirements）

| 項目 | 要件 |
|---|---|
| ImageJ マクロ実行環境 | Fiji（ImageJ 2.x），Java 21 以降 |
| R 実行環境 | R + RStudio |
| R パッケージ | `rstudioapi`（フォルダ選択 GUI に必須），`ggplot2`（R_Graph に必須） |
| OS | Windows 10/11，macOS，Linux |

> **注：** R スクリプトはフォルダ選択ダイアログに `rstudioapi` を使用するため，**RStudio 上での実行を前提**としています．

Fiji は [https://fiji.sc](https://fiji.sc) から，R は [https://www.r-project.org](https://www.r-project.org)，RStudio は [https://posit.co](https://posit.co) から無償で入手できます．

### 動作確認の状況（v2.1，2027年1月）

- **Windows：** R_Scale 経路と R_Eye 経路のそれぞれで，実試料1つを，マクロ（Fiji）から R スクリプト（RStudio）の作図まで通して処理し，動作を確かめました．
- **Windows で未確認：** 複数の試料をまとめた処理，保留した画像の再開．
- **macOS：** 確認していません．

不具合を見つけた方は，[GitHub Issues](https://github.com/YasuTakashimi/R_Toolkit/issues) でお知らせください．

---

## クイックスタート（Quick Start）

1. Fiji のメニュー **Plugins > Macros > Run...** で `R_Scale.ijm`（または `R_Eye.ijm`）を選んで実行
2. `input_R_Scale`（または `input_R_Eye`）フォルダを選択 → 粒子検出・*R* 計算が走り，`Particle_R_*.csv` が出力される
3. 出力された `Particle_R_*.csv` を `input_R_Stat` フォルダにコピー
4. RStudio で `R_Stat.R` を実行 → 統計値・ヒストグラムが出力される
5. RStudio で `R_Graph.R` を実行 → 図（PNG・PDF）が出力される

詳しい手順は [docs/01_Getting_Started_ja.md](docs/01_Getting_Started_ja.md) を参照してください．

---

## ドキュメント（Documentation Map）

| ファイル | 内容 |
|---|---|
| [docs/00_README_ja.md](docs/00_README_ja.md) | プロジェクト全体の俯瞰 |
| [docs/01_Getting_Started_ja.md](docs/01_Getting_Started_ja.md) | インストールと最初の通し手順 |
| [docs/02_R_Scale_ja.md](docs/02_R_Scale_ja.md) | R_Scale.ijm マニュアル |
| [docs/03_R_Eye_ja.md](docs/03_R_Eye_ja.md) | R_Eye.ijm マニュアル |
| [docs/04_R_Stat_ja.md](docs/04_R_Stat_ja.md) | R_Stat.R マニュアル |
| [docs/05_R_Graph_ja.md](docs/05_R_Graph_ja.md) | R_Graph.R マニュアル |
| [docs/06_Workflow_ja.md](docs/06_Workflow_ja.md) | スクリプト連携・データ受け渡し |
| [docs/07_Folder_Structure_ja.md](docs/07_Folder_Structure_ja.md) | フォルダ構造 |
| [docs/08_Formulas_ja.md](docs/08_Formulas_ja.md) | 数式・係数・参照論文 |
| [docs/09_FAQ_ja.md](docs/09_FAQ_ja.md) | よくある質問 |
| [docs/10_Citation_License_ja.md](docs/10_Citation_License_ja.md) | 引用・ライセンス |

---

## 引用（Citation）

R_Toolkit を用いた研究を公表する際は，以下の論文を引用してください．

> Takashimizu, Y. & Iiyoshi, M., 2016,
> New parameter of roundness *R*: circularity corrected by aspect ratio.
> *Progress in Earth and Planetary Science*, **3**, 2, pp. 1–16.
> DOI: [10.1186/s40645-015-0078-x](https://doi.org/10.1186/s40645-015-0078-x)

ソフトウェア本体の引用には，次の Zenodo の DOI（全版共通）を使い，使用した版（例：v2.1）も書き添えてください．  
DOI: [10.5281/zenodo.20316299](https://doi.org/10.5281/zenodo.20316299)

---

## ライセンス（License）

本ソフトウェアは MIT License の下で公開されています．詳細は [LICENSE](LICENSE) を参照してください．

---

## 謝辞（Acknowledgements）

本ソフトウェアの科学的な設計と，方法の採否の判断は，作者が行いました．AI（Claude，Anthropic 社）は，コーディングと文書作成の支援のほか，半透明の粒子に対応する二値化の改善案，検証の実行，不具合の発見と修正案に使用しました．作者は，その結果を確認し，Windows でも，マクロと R スクリプトの動作を確かめました．

---

## サポート・フィードバック（Support & Feedback）

不具合の報告・質問・改善提案は，GitHub の Issue へお寄せください．

→ [https://github.com/YasuTakashimi/R_Toolkit/issues](https://github.com/YasuTakashimi/R_Toolkit/issues)

不具合報告の際は，可能な範囲で以下をご記載ください．
- エラーメッセージ（あれば）
- 再現手順
- ImageJ/Fiji のバージョン
- サンプル画像（可能であれば）
