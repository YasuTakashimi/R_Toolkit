# 引用・ライセンス・サポート

*[English version here / 英語版はこちら](10_Citation_License.md)*
*[← ドキュメント全体ガイドに戻る](00_README_ja.md)*

このページでは，R_Toolkit の引用方法，ライセンス，サポート窓口をまとめます．

---

## 1. 引用（Citation）

### 論文の引用

R_Toolkit を用いた研究を公表する際は，円磨度 *R* の定義を提案した次の論文を引用してください．

> Takashimizu, Y. & Iiyoshi, M., 2016,
> New parameter of roundness *R*: circularity corrected by aspect ratio.
> *Progress in Earth and Planetary Science*, **3**, 2, pp. 1–16.
> DOI: [10.1186/s40645-015-0078-x](https://doi.org/10.1186/s40645-015-0078-x)

### ソフトウェアの引用

ソフトウェア本体の引用には，次の Zenodo の DOI（全版共通）を使い，使用した版（例：v2.1）も書き添えてください．

> DOI: [10.5281/zenodo.20316299](https://doi.org/10.5281/zenodo.20316299)

### 論文の方法（Methods）の書き方

解析すると，方法を書くために必要な情報が，次のファイルに自動で保存されます．どちらにも英語の下書きが付いています．

- `Methods_<sample>.txt`（R_Scale / R_Eye）：計測の設定，画像数，粒子数
- `Methods_R_Stat.txt`（R_Stat）：統計の求め方，R の版

**日本語の例文**（角かっこの中は，`Methods_<sample>.txt` と撮影の条件に合わせて書き換えてください）：

> 円磨度パラメータ *R*（Takashimizu & Iiyoshi, 2016）は，ImageJ [版] 上の R_Toolkit version 2.1（[R_Scale または R_Eye]；Takashimizu, 2027）で計測した．粒子の写真は，[カメラ] と [照明] で撮影した．ラベルなどの不要な物体は，手作業で消去した．画像は，Otsu の閾値（Otsu, 1979）と背景の明るさの中間を閾値として二値化し，3×3 の中央値フィルタをかけた．画像の端に接する粒子，長径が100画素未満の粒子，アスペクト比が10を超える粒子は除外した．*R* は，[枚数] 枚の画像に写った [粒子数] 個の粒子について求めた．

「Opaque grains only」で計測したときは，二値化の文を「画像は，Otsu の閾値（Otsu, 1979）で二値化し，3×3 の中央値フィルタをかけた．」に替え，粒子がすべて不透明であることも書いてください．

---

## 2. ライセンス（License）

R_Toolkit は MIT License の下で公開されています．

```
MIT License

Copyright (c) 2026 TAKASHIMIZU, Yasuhiro, Niigata University

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

MIT License は，著作権表示とライセンス文を残せば，自由に使用・改変・再配布できる寛容なライセンスです．

---

## 3. AI 使用の開示（AI Usage Disclosure）

本ソフトウェアの科学的な設計と，方法の採否の判断は，作者が行いました．AI（Claude，Anthropic 社）は，コーディングと文書作成の支援のほか，半透明の粒子に対応する二値化の改善案，検証の実行，不具合の発見と修正案に使用しました．作者は，その結果を確認し，Windows でも，マクロと R スクリプトの動作を確かめました．

---

## 4. サポート・フィードバック（Support & Feedback）

不具合の報告，質問，改善提案は，GitHub の Issue へお寄せください．

→ [https://github.com/YasuTakashimi/R_Toolkit/issues](https://github.com/YasuTakashimi/R_Toolkit/issues)

不具合を報告する際は，可能な範囲で次の情報を添えていただけると，対応がスムーズになります．

- エラーメッセージ（あれば）
- 問題を再現する手順
- ImageJ/Fiji のバージョン，または R/RStudio のバージョン
- サンプル画像や入力 CSV（可能であれば）

---

*ドキュメントの入口に戻る：[00_README_ja.md](00_README_ja.md)*
