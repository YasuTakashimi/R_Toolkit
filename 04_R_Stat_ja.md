# R_Stat.R マニュアル

*[English version here / 英語版はこちら](04_R_Stat.md)*
*[← ドキュメント全体ガイドに戻る](00_README_ja.md)*

R_Stat.R は，ImageJ マクロ（R_Scale / R_Eye）が出力した粒子データ（`Particle_R_*.csv`）を読み込み，円磨度 R の統計量とヒストグラムを計算する R スクリプトです．

---

## 1. R_Stat とは

R_Stat.R は，粒子1つひとつの R 値から，サンプルごとの統計量（平均・分位点・最頻値など）とヒストグラムを計算します．

入力された `Particle_R_*.csv` の列を見て，**R_Scale 経路（篩加重統計）か R_Eye 経路（非加重統計）かを自動判別**します（`sieve_phi` 列の有無で判定）．1回の実行では，どちらか一方の経路のファイルのみを処理します（混在しているとエラーで停止します）．

> R_Stat.R は RStudio 上で **Source 実行**してください（Ctrl+Enter での全選択実行は避けてください）．理由は [01_Getting_Started_ja.md](01_Getting_Started_ja.md) を参照してください．

---

## 2. 事前準備

### 2.1 input_R_Stat フォルダの用意

プロジェクトフォルダに `input_R_Stat` フォルダを作ります（名前は固定）．

```
任意のプロジェクトフォルダ/
└── input_R_Stat/           ← この名前は固定．自分で作る
    ├── Particle_R_SampleA.csv
    ├── Particle_R_SampleB.csv
    └── Sieve_Analysis.csv   ← R_Scale 経路のみ必要
```

### 2.2 Particle_R_*.csv のコピー

ImageJ マクロが出力した `output_R_Scale/`（または `output_R_Eye/`）の中の **`Particle_R_*.csv` を，`input_R_Stat/` にコピー**します．

> **同じサンプルの版は，1つだけ置いてください．** `Particle_R_SampleA.csv` と `Particle_R_SampleA_v2.csv` のように，元の版と再解析した版を両方置くと，粒子が二重に数えられるのを防ぐため，R_Stat.R は該当するファイル名を示して**エラーで停止**します．同じファイルのコピーを置いた場合も同じです．

### 2.3 Sieve_Analysis.csv の作成（R_Scale 経路のみ）

R_Scale 経路では，篩分析の結果をまとめた `Sieve_Analysis.csv` を **自分で用意**し，`input_R_Stat/` に置く必要があります．これがないと R_Stat.R は停止します．R_Eye 経路では不要です．

**必須の3列：**

| 列名 | 内容 | 例 |
|---|---|---|
| `SampleName` | サンプル名（後述の規則で `Particle_R_*.csv` と一致させる） | SampleA |
| `sieve_phi` | 篩クラス（φ値） | -4.5 |
| `wt_percent` | その篩クラスの重量パーセント | 23.4 |

**記入例（CSV）：**

```
SampleName,sieve_phi,wt_percent
SampleA,-5.0,12.3
SampleA,-4.5,23.4
SampleA,-4.0,31.1
SampleA,-3.5,20.8
SampleA,-3.0,12.4
SampleB,-4.5,40.0
SampleB,-4.0,35.5
SampleB,-3.5,24.5
```

> **SampleName の一致規則：** `Particle_R_*.csv` の `FolderName` から再解析バージョン接尾辞（`_v2`，`_v3` など）を除いた名前が `SampleName` になります．たとえば `FolderName` が `SampleA_v2` なら，`Sieve_Analysis.csv` には `SampleA` と書きます．
>
> `Particle_R_*.csv` に含まれるサンプルが `Sieve_Analysis.csv` に見つからないと，R_Stat.R は**明確なエラーメッセージを出して停止**します（第8節参照）．

---

## 3. 実行手順

### 3.1 Source 実行

RStudio で `scripts/R_Stat.R` を開き，**Source** ボタン（Ctrl+Shift+S）で実行します．

### 3.2 フォルダ選択

フォルダ選択ダイアログで `input_R_Stat` フォルダを選びます．

### 3.3 R ビン幅の選択

ヒストグラムと R 最頻値の計算に使うビン幅を選びます．

| プリセット | ビン幅 | 用途 |
|---|---|---|
| 0.025 | 高解像（標準） | 既定の推奨値 |
| 0.050 | 中解像 | |
| 0.100 | 低解像 | |
| カスタム | 任意（0 より大きく 0.913 未満） | |

### 3.4 確認ダイアログ

検出された `Particle_R_*.csv` のファイル名が一覧表示されます．内容を確認して「Proceed」で続行します．

---

## 4. 経路の自動判別

R_Stat.R は，`Particle_R_*.csv` に `sieve_phi` 列があるかどうかで経路を判別します．

| sieve_phi 列 | 判定 | 統計方法 |
|---|---|---|
| あり | R_Scale 経路 | 篩クラスで加重した統計 + 粒度分析 |
| なし | R_Eye 経路 | 非加重の R 統計のみ |

複数の `Particle_R_*.csv` を入れたとき，R_Scale 由来と R_Eye 由来が**混在しているとエラーで停止**します（1回の実行は単一経路のみ）．

---

## 5. 出力される統計量の意味

R 値の分布を表す統計量です．各量の簡単な定義を併記します（詳しい数式は [08_Formulas_ja.md](08_Formulas_ja.md)）．

### 粒子レベル統計（particle 版）

個々の粒子の R 値から直接計算します．連続値を使うためビン幅に依存せず，**論文やサンプル間比較に推奨**されます．

| 統計量 | 意味 | 簡単な定義 |
|---|---|---|
| R_mean | 平均 | R 値の算術平均（R_Scale では篩加重平均） |
| R_sd | 標準偏差 | R 値のばらつき |
| R_p10〜R_p90 | パーセンタイル | 下から 10%・25%・50%（中央値）・75%・90% の値 |
| R_mode | 最頻値 | 最も粒子が多い R ビンの代表値 |
| R_uniformity | 均等度 | R_p75 / R_p25．1 に近いほど R が揃っている |
| R_skewness | 歪度 | 分布の左右の偏り（正なら右に裾，負なら左に裾） |
| R_kurtosis | 尖度（超過尖度） | 分布の尖り具合（正規分布で 0） |

> R_Scale 経路では，列名に `_particle` が付きます（例：`R_mean_particle`）．これは篩加重で計算した粒子レベル統計です．

### ビン集約統計（bin 版）

ヒストグラムのビン中央値を代表値として計算します．R_Scale 経路では，**R_Graph.R が描くヒストグラム上の縦線や注記の値と一致**します（R_Eye 経路の図は particle 版の値を使います）．ビン幅による離散化誤差を含むため，論文値には particle 版を使うことを推奨します．

| 統計量 | 意味 |
|---|---|
| R_mean_bin | ビン集約版の平均 |
| R_p25_bin / R_p50_bin / R_p75_bin | ビン集約版の分位点 |
| R_mode_bin | ビン集約版の最頻値 |
| R_mad_bin | ビン集約版の中央絶対偏差 |

> **ビン集約版の中央値と四分位は，particle 版より低く出ます．** 差はビン幅のおよそ半分で，ビン幅 0.025 なら約 0.0125 です．ビンの中点と累積頻度を組にして補間するためで，計算の誤りではありません．Takashimizu & Iiyoshi (2016) の中央値もビンの中点を使って求めたため，**2016年論文の値と比べるときはビン集約版**を，**実際の中央値に近い値が必要なときは particle 版**を使ってください．どちらを使ったかを必ず書いてください．ただし，二値化の方法も違う（論文は手動の閾値）ため，ビン集約版を使っても差が残ることがあります（[08_Formulas_ja.md](08_Formulas_ja.md) 第7節）．平均と最頻値には，この差はほとんどありません．

### 粒度統計（R_Scale 経路のみ・Folk & Ward 1957）

R_Scale 経路では，篩分析データから粒度パラメータも計算されます（Folk & Ward, 1957 の図式法）．

| 統計量 | 意味 |
|---|---|
| Mz_phi | 平均粒径（φ単位） |
| sigma_phi | 淘汰度（分級度，φ単位） |
| Sk_phi | 歪度（φ単位） |
| Kg_phi | 尖度（φ単位） |
| Mz_mm | 平均粒径（mm 単位） |
| sigma_mm | 淘汰度（mm 単位） |

---

## 6. 出力ファイル

出力は `output_R_Stat/` に保存されます（経路により異なる）．

### 6.1 R_Eye 経路の出力

| ファイル | 内容 |
|---|---|
| `Stats_R_Eye_Summary.csv` | サンプル別の統計サマリー |
| `Histogram_R_Eye_<sample>.csv` | R ヒストグラム（カウントベース，サンプルごと） |

### 6.2 R_Scale 経路の出力

| ファイル | 内容 |
|---|---|
| `Stats_R_Scale_Summary.csv` | サンプル別の統計サマリー（粒度統計含む） |
| `Histogram_R_Scale_<sample>.csv` | R ヒストグラム（加重，サンプルごと） |
| `Stats_R_Scale_ByClass_<sample>.csv` | 篩クラスごとの R 統計（95% 信頼区間付き） |
| `Histogram_GrainSize_Scale_<sample>.csv` | 粒度分布ヒストグラム |

> `Stats_R_Scale_ByClass_*.csv` には，篩クラスごとの平均 R と，その 95% 信頼区間（t 分布に基づく，粒子数 n<2 のクラスは NA）が含まれます．

---

## 7. R ビンの定義

R のヒストグラムビンは，**試験画像で得た最大値 R_MAX = 0.913 を起点に，ビン幅ずつ下方向へ生成**します．つまり，区切りは 0.913, 0.913−bin_width, 0.913−2×bin_width, … という順で下がっていきます．

この方式には理由があります．0.913 は試験画像で得た円形度の最大値で，R の上限の目安です．**ビンの上端を 0.913 にそろえる**ことで，最も円磨された粒子が必ず最上位ビンに入ります（0.913 をわずかに超えた値も，最上位ビンに数えます）．もし 0 から上方向にビンを作ると，端数のビンが高 R 側に生じ，最頻値などの統計値がずれてしまいます．端数のビンは低 R 側（角ばった側）に寄せる設計です．

> この原則は，R_Stat.R のヒストグラムと，最頻値計算（`weighted_mode_fn`）の両方で一貫して適用されています．

---

## 8. よくあるエラーと対処

| エラー | 原因 | 対処 |
|---|---|---|
| `Sieve_Analysis.csv not found` | R_Scale 経路なのに Sieve_Analysis.csv がない | `input_R_Stat/` に Sieve_Analysis.csv を置く |
| サンプル名不一致で停止 | `Particle_R_*.csv` のサンプルが Sieve_Analysis.csv にない | 両方のサンプル名を確認し，一致させる（_v 接尾辞は除いて照合） |
| `missing columns` | CSV の列名が不足・誤り | 必須列（第2.3節）を確認 |
| 経路混在で停止 | R_Scale 由来と R_Eye 由来の CSV が混在 | どちらか一方だけにする |
| `Two or more CSV files were found for the same sample` | 同じサンプルの CSV が2つ以上ある（元の版と `_v2`，またはファイルのコピー） | 使う版だけを `input_R_Stat/` に残す |

> サンプル名不一致のとき，R_Stat.R は両側のサンプル名と欠落している名前を明示して停止します（RStudio ではダイアログも表示）．サイレントに失敗せず，原因が分かるよう設計されています．

---

## 9. 次のステップ

統計計算が終わったら，**R_Graph.R で作図**します．R_Graph.R は `output_R_Stat/` の出力をそのまま読み込みます．詳しくは [05_R_Graph_ja.md](05_R_Graph_ja.md) を参照してください．
