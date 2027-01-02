<h1>
<picture>
<source media="(prefers-color-scheme: dark)" srcset="docs/images/MacaroniStat_banner_dark.png">
<img src="docs/images/MacaroniStat_banner.png" alt="MacaroniStat（マカロニスタット）：自然界に存在するマカロニ様物体のための方向統計学" width="816">
</picture>
</h1>

[![ImageJ Macro](https://img.shields.io/badge/ImageJ_Macro-1F5C4E)](scripts/) [![Release](https://img.shields.io/github/v/release/YasuTakashimi/MacaroniStat?include_prereleases&color=5F5F5F)](https://github.com/YasuTakashimi/MacaroniStat/releases) [![License: MIT](https://img.shields.io/badge/License-MIT-5F5F5F)](LICENSE) [![Example](https://img.shields.io/badge/Example-known_answers-1F5C4E)](example/README_ja.md)

**自然界に存在するマカロニ様物体のための方向統計学**

*[English version here / 英語版はこちら](README.md)*

> **ベータ版（0.1.0-beta）です．** 結果，ファイル名，設定は変わることがあります．結果は必ずご自身で確認してください．

MacaroniStat（マカロニスタット）は，3本の ImageJ / Fiji マクロです．白黒画像に写った「細長くて曲がったもの」（生痕化石，巣穴など）が，どの向きにそろっているかを測ります．

名前は macaroni（マカロニ）と statistics（統計学）を合わせたものです．最初の対象である生痕化石 *Macaronichnus* にちなんでいます．

**バージョン：** 0.1.0-beta（2027年）  
**作者：** 髙清水 康博（新潟大学教育学部）  
**ライセンス：** MIT License

<img src="docs/images/example_classes.png" alt="MS2_Measure の結果の例．対象は分類ごとに色分けされ，中心線が黒で描かれる．" width="700">

## 開発の背景

*Macaronichnus* のような生痕は曲がっているため，1本の向きを1つに決められません．短い区間に切れば多くの向きが得られますが，同じ1本から切り出した区間は互いに独立ではありません．これらを独立として検定すると，P 値が小さくなりすぎます．

MacaroniStat は，1本ごとに中心線をたどり，**1本を1票**と数えます．平均方向を，95%信頼区間，配向の強さ R，Rayleigh 検定とともに示します．閾値，縮尺，設定値はすべてテキストファイルに残るので，解析をやり直せます．

入力は**二値画像**です．写真から対象を自動で見つける機能はありません．先にトレースなどで白黒画像を作ってください．

## 必要なもの

- [Fiji](https://fiji.sc/)，または ImageJ 1.53t 以降
- プラグインは不要です

## すぐに試す

1. このリポジトリをダウンロードし（**Code > Download ZIP**），展開します．
2. Fiji の **Plugins > Macros > Run...** で `scripts/MS1_Clean.ijm` を開きます．
3. `example/input_MacaroniStat` フォルダを選び，画面の案内に従います．
4. 同じフォルダを選んで，`MS2_Measure.ijm`，`MS3_Stat.ijm` を順に実行します．

例題は，向きの分かっている人工の図なので，答え合わせができます．入力する値と許容差は [example/README_ja.md](example/README_ja.md) にあります．

## 3つのマクロ

番号の順に使います．MS は MacaroniStat の略です．

| マクロ | 内容 | 主な出力 | 料理にたとえると |
|---|---|---|---|
| `MS1_Clean` | 二値化，縮尺，スケールや文字の削除，基準方向の指定 | `*_clean.tif`，`*_MS1_params.txt` | 下ごしらえをする |
| `MS2_Measure` | 1本ごとの中心線，長さ，幅の計測と分類 | `*_MS2_objects.csv`，`*_classes_preview.png` | 麺の芯を確かめる |
| `MS3_Stat` | 方向の統計とローズ図 | `*_MS3_summary.txt`，`*_MS3_rose.png`，`*_MS3_traces.csv` | ロゼソースで仕上げる |

## 文書

| ファイル | 内容 |
|---|---|
| [docs/01_Getting_Started_ja.md](docs/01_Getting_Started_ja.md) | 画像の準備と最初の解析 |
| [docs/02_Manual_ja.md](docs/02_Manual_ja.md) | 各マクロの画面，設定，出力ファイル |
| [docs/03_Folder_Structure_ja.md](docs/03_Folder_Structure_ja.md) | フォルダ，ファイル名，使えない文字 |
| [docs/04_Formulas_and_Limitations_ja.md](docs/04_Formulas_and_Limitations_ja.md) | 計算式，検証，分かっている限界，文献 |
| [example/README_ja.md](example/README_ja.md) | 答えの分かっている例題 |

## 動作確認の状況（0.1.0-beta，2027年1月）

- **Windows の Fiji**：作者が例題を使い，3本を手で操作して確認しました．分類は見本と一致し，平均方向（20.3°），R（0.541），平均幅（4.03 mm）は許容差の範囲でした．
- **自動試験（ImageJ 1.54p，Linux）**：画面への入力をスクリプトで代行し，例題で3本を最初から最後まで実行しました．結果は真の値と合いました．
- **未確認**：Windows での日本語の試料名（Linux では動作），macOS．

## 引用

[CITATION.cff](CITATION.cff) に従って引用し，使ったバージョンを記してください．

## ライセンス

MIT License です．[LICENSE](LICENSE) をご覧ください．

## 謝辞

目的，採用する方法，設計は作者が決めました．AI（Claude, Anthropic）を，コーディングと文書作成の補助，方法の提案，人工の試験画像の作成，Linux での検証試験の実行に利用しました．Windows での検証試験は作者が行いました．

## お問い合わせ

[GitHub Issues](https://github.com/YasuTakashimi/MacaroniStat/issues) へお願いします．
