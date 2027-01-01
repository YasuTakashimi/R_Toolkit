# フォルダ構造

*[English version here / 英語版はこちら](07_Folder_Structure.md)*
*[← ドキュメント全体ガイドに戻る](00_README_ja.md)*

このページでは，R_Toolkit を使うときのフォルダ構造と命名規則をまとめます．

---

## 1. プロジェクトフォルダの全体像

解析作業は，1つの「プロジェクトフォルダ」の中で行います．フォルダ名は任意ですが，その中に作る `input_*` / `output_*` フォルダの名前は固定です．

### R_Scale 経路を使う場合

```
任意のプロジェクトフォルダ/
├── input_R_Scale/          ← 原画像を置く（自分で作る）
│   ├── SampleA/
│   │   ├── image001.jpg
│   │   └── image002.jpg
│   └── SampleB/
│       └── image001.jpg
├── output_R_Scale/         ← R_Scale.ijm の出力（自動生成）
├── input_R_Stat/           ← CSV を置く（自分で作る）
│   ├── Particle_R_SampleA.csv
│   ├── Particle_R_SampleB.csv
│   └── Sieve_Analysis.csv
├── output_R_Stat/          ← R_Stat.R の出力（自動生成）
└── output_R_Graph/         ← R_Graph.R の出力（自動生成）
```

### R_Eye 経路を使う場合

```
任意のプロジェクトフォルダ/
├── input_R_Eye/            ← 原画像を置く（自分で作る）
│   └── SampleA/
│       └── image001.jpg
├── output_R_Eye/           ← R_Eye.ijm の出力（自動生成）
├── input_R_Stat/           ← CSV を置く（自分で作る．Sieve_Analysis.csv は不要）
│   └── Particle_R_SampleA.csv
├── output_R_Stat/          ← R_Stat.R の出力（自動生成）
└── output_R_Graph/         ← R_Graph.R の出力（自動生成）
```

---

## 2. フォルダの一覧

| フォルダ名 | 役割 | 作成方法 |
|---|---|---|
| `input_R_Scale` | R_Scale の入力（画像） | 自分で作る |
| `output_R_Scale` | R_Scale の出力 | 自動生成 |
| `input_R_Eye` | R_Eye の入力（画像） | 自分で作る |
| `output_R_Eye` | R_Eye の出力 | 自動生成 |
| `input_R_Stat` | R_Stat の入力（CSV） | 自分で作る |
| `output_R_Stat` | R_Stat の出力 | 自動生成 |
| `output_R_Graph` | R_Graph の出力 | 自動生成 |

> `input_*` フォルダは自分で作成します．`output_*` フォルダは各スクリプトが実行時に自動生成します（`input_*` と同じ階層に作られます）．

---

## 3. 命名規則

### フォルダ名・ファイル名で使えない文字

サンプルフォルダ名・画像ファイル名には，次の文字を使えません．

| 使えない文字 | 理由 |
|---|---|
| カンマ `,` | CSV の列構造を壊すため |
| パイプ `\|` | スクリプト内部の区切り文字に使われているため |
| `..` | フォルダの外に出てしまう恐れがあるため |
| `/`，`\` | パス区切り文字のため |

### 固定フォルダ名

`input_R_Scale`，`output_R_Scale`，`input_R_Eye`，`output_R_Eye`，`input_R_Stat`，`output_R_Stat`，`output_R_Graph` の名前は変更できません．スクリプトがこれらの名前を前提に動作します．

### 対応画像形式

JPG，JPEG，TIF，TIFF，BMP，PNG

---

## 4. 出力ファイルの命名規則

ImageJ 層（R_Scale / R_Eye）の出力ファイル名には経路名を付けず，R 層（R_Stat / R_Graph）の成果物にのみ `_R_Scale` / `_R_Eye` を付けて区別します．

| 層 | R_Scale 由来 | R_Eye 由来 |
|---|---|---|
| ImageJ 出力（粒子 CSV） | `Particle_R_<sample>.csv` | `Particle_R_<sample>.csv`（共通） |
| ImageJ 出力（論文の方法の記録） | `Methods_<sample>.txt` | `Methods_<sample>.txt`（共通） |
| R_Stat 出力（統計） | `Stats_R_Scale_*.csv` | `Stats_R_Eye_*.csv` |
| R_Stat 出力（ヒストグラム） | `Histogram_R_Scale_<sample>.csv` | `Histogram_R_Eye_<sample>.csv` |
| R_Stat 出力（論文の方法の記録） | `Methods_R_Stat.txt` | `Methods_R_Stat.txt`（共通） |
| R_Graph 出力（図） | `<sample>_Fig3.x_..._R_Scale.{png,pdf}` | `<sample>_Fig3.1_..._R_Eye.{png,pdf}` |

> **設計の考え方：** ImageJ の出力（`Particle_R_*.csv`）は経路名を含みません．どちらの経路かは，R_Stat.R が CSV の `sieve_phi` 列の有無で自動判別します（[04_R_Stat_ja.md](04_R_Stat_ja.md) 参照）．

---

## 5. 再解析時のフォルダ

R_Scale / R_Eye で再解析（Keep モード）を行うと，バージョン付きのフォルダ・ファイルが追加されます．

```
output_R_Scale/
├── SampleA/                       ← 初回
├── SampleA_v2/                    ← 2回目
├── Particle_R_SampleA.csv
├── Particle_R_SampleA_v2.csv
├── Methods_SampleA.txt
├── Methods_SampleA_v2.txt
└── Particle_R_Summary.csv
```

バージョンは `_v2` から `_v50` まで管理されます．詳しくは各マクロのマニュアル（[02_R_Scale_ja.md](02_R_Scale_ja.md) / [03_R_Eye_ja.md](03_R_Eye_ja.md)）を参照してください．

撮り直しのために画像を保留すると，次のファイルが作られます．

| ファイル | 場所 | 内容 |
|---|---|---|
| `PENDING_REANALYSIS.txt` | `output_R_Scale/<sample>/`，`output_R_Eye/<sample>/` | 保留した画像の一覧．再解析が終わると自動で消える．**自分では消さないこと** |
| `ReAnalysis_Required.txt` | `output_R_Scale/`（R_Scale だけ） | 撮り直しが必要な画像の一覧と手順．再解析が終わっても残る |

---

*スクリプト間のデータの流れは [06_Workflow_ja.md](06_Workflow_ja.md) を参照してください．*
