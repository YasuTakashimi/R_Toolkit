# R_Stat.R Manual

*[日本語版はこちら / Japanese version here](04_R_Stat_ja.md)*
*[← Back to the overall guide](00_README.md)*

R_Stat.R is an R script that reads the particle data (`Particle_R_*.csv`) output by the ImageJ macros (R_Scale / R_Eye) and computes statistics and histograms of the roundness *R*.

---

## 1. What is R_Stat?

R_Stat.R computes per-sample statistics (mean, percentiles, mode, etc.) and histograms from the *R* value of each particle.

It looks at the columns of the input `Particle_R_*.csv` and **automatically detects whether it is the R_Scale path (sieve-weighted statistics) or the R_Eye path (unweighted statistics)** (based on the presence or absence of the `sieve_phi` column). A single run processes only one path's files (mixing them causes an error and stops).

> Run R_Stat.R using **Source** in RStudio (avoid select-all execution with Ctrl+Enter). See [01_Getting_Started.md](01_Getting_Started.md) for the reason.

---

## 2. Preparation

### 2.1 Preparing the input_R_Stat folder

Create an `input_R_Stat` folder in the project folder (the name is fixed).

```
Any project folder/
└── input_R_Stat/           <- this name is fixed; create it yourself
    ├── Particle_R_SampleA.csv
    ├── Particle_R_SampleB.csv
    └── Sieve_Analysis.csv   <- R_Scale path only
```

### 2.2 Copying Particle_R_*.csv

**Copy the `Particle_R_*.csv` files** from `output_R_Scale/` (or `output_R_Eye/`) produced by the ImageJ macro **into `input_R_Stat/`**.

> **Place only one version of each sample.** If both the original and a re-analyzed version are present (for example, `Particle_R_SampleA.csv` and `Particle_R_SampleA_v2.csv`), R_Stat.R lists the files and **stops with an error**, so that the particles are not counted twice. The same applies to two copies of the same file.

### 2.3 Creating Sieve_Analysis.csv (R_Scale path only)

For the R_Scale path, you must **prepare `Sieve_Analysis.csv` yourself** (summarizing the sieve analysis results) and place it in `input_R_Stat/`. Without it, R_Stat.R will stop. It is not needed for the R_Eye path.

**Three required columns:**

| Column | Contents | Example |
|---|---|---|
| `SampleName` | Sample name (match it to `Particle_R_*.csv` per the rule below) | SampleA |
| `sieve_phi` | Sieve class (phi value) | -4.5 |
| `wt_percent` | Weight percent of that sieve class | 23.4 |

**Example (CSV):**

```
SampleName,sieve_phi,wt_percent
SampleA,-5.5,0
SampleA,-5.0,12.3
SampleA,-4.5,23.4
SampleA,-4.0,31.1
SampleA,-3.5,20.8
SampleA,-3.0,12.4
SampleB,-5.0,0
SampleB,-4.5,40.0
SampleB,-4.0,35.5
SampleB,-3.5,24.5
```

> **Notes on preparing the file:**
>
> - Enter the **fine-grained end** of each class in `sieve_phi` (the same value as on the R_Scale screen)
> - **Add a row with a weight of 0 for the class one step coarser than the coarsest class** (`SampleA,-5.5,0` in the example). It is the starting point of the cumulative curve. Without it, the mean grain size and sorting may not be calculated (NA)
> - Include all finer classes, even those without image analysis. The total of a sample should be 100
> - **Use the same `SampleName` in all rows of a sample.** When you copy a name by dragging in Excel, it can turn into a series (H1, H2, H3, …). Rows with a different name are not used for the sample, and no warning is shown
> - Save the file as CSV ("CSV UTF-8 (Comma delimited)" in Excel). `.xlsx` files cannot be read

> **SampleName matching rule:** The `SampleName` is the `FolderName` in `Particle_R_*.csv` with the re-analysis version suffix (`_v2`, `_v3`, etc.) removed. For example, if `FolderName` is `SampleA_v2`, write `SampleA` in `Sieve_Analysis.csv`.
>
> If a sample in `Particle_R_*.csv` is not found in `Sieve_Analysis.csv`, R_Stat.R **stops with a clear error message** (see Section 8).

---

## 3. How to Run

### 3.1 Source execution

Open `scripts/R_Stat.R` in RStudio and run it with the **Source** button (Ctrl+Shift+S).

### 3.2 Folder selection

Select the `input_R_Stat` folder in the folder-selection dialog.

### 3.3 Selecting the *R* bin width

Select the bin width used for the histogram and *R* mode calculation.

| Preset | Bin width | Use |
|---|---|---|
| 0.025 | High resolution (standard) | Default recommended value |
| 0.050 | Medium resolution | |
| 0.100 | Low resolution | |
| Custom | Arbitrary (greater than 0 and less than 0.913) | |

### 3.4 Confirmation dialog

The file names of the detected `Particle_R_*.csv` are listed. Check the contents and click "Proceed" to continue.

---

## 4. Automatic Path Detection

R_Stat.R detects the path based on whether `Particle_R_*.csv` has a `sieve_phi` column.

| sieve_phi column | Detection | Statistical method |
|---|---|---|
| Present | R_Scale path | Sieve-class-weighted statistics + grain-size analysis |
| Absent | R_Eye path | Unweighted *R* statistics only |

If R_Scale-origin and R_Eye-origin files are **mixed**, the run **stops with an error** (a single run handles one path only).

---

## 5. Meaning of the Output Statistics

These statistics describe the distribution of *R* values. A brief definition is given for each (detailed formulas are in [08_Formulas.md](08_Formulas.md)).

### Particle-level statistics (particle version)

Computed directly from individual particle *R* values. They use continuous values, do not depend on bin width, and are **recommended for publication and inter-sample comparison**.

| Statistic | Meaning | Brief definition |
|---|---|---|
| R_mean | Mean | Arithmetic mean of *R* values (sieve-weighted mean for R_Scale) |
| R_sd | Standard deviation | Spread of *R* values |
| R_p10–R_p90 | Percentiles | The 10th / 25th / 50th (median) / 75th / 90th percentile values |
| R_mode | Mode | Representative value of the *R* bin with the most particles |
| R_uniformity | Uniformity | R_p75 / R_p25. Closer to 1 means more uniform *R* |
| R_skewness | Skewness | Left-right bias of the distribution (positive: tail to the right; negative: tail to the left) |
| R_kurtosis | Kurtosis (excess) | Peakedness of the distribution (0 for a normal distribution) |

> For the R_Scale path, the column names have a `_particle` suffix (e.g., `R_mean_particle`). These are particle-level statistics computed with sieve weighting.

> **How the median and quartiles are determined:** The particles are sorted by *R*, and the value at which the cumulative percentage (sieve-weighted for R_Scale) reaches 50% (25% and 75% for the quartiles) is obtained by linear interpolation. The result can therefore differ slightly from that of `MEDIAN` and similar functions in spreadsheets. For 50 unweighted particles, for example, `MEDIAN` is the average of the 25th and 26th values, whereas R_Toolkit gives the 25th value, at which the cumulative percentage is exactly 50%. The difference becomes smaller with more particles. Only the median of each sieve class (`R_p50` in `Stats_R_Scale_ByClass_*.csv`) is calculated in the same way as `MEDIAN`.

### Bin-aggregated statistics (bin version)

Computed using the bin midpoint of the histogram as the representative value. For the R_Scale path, they **match the positions of the vertical lines and annotation values on the histogram drawn by R_Graph.R** (the R_Eye figure uses the particle version). Because they contain discretization error due to bin width, we recommend using the particle version for publication values.

| Statistic | Meaning |
|---|---|
| R_mean_bin | Bin-aggregated mean |
| R_p25_bin / R_p50_bin / R_p75_bin | Bin-aggregated percentiles |
| R_mode_bin | Bin-aggregated mode |
| R_mad_bin | Bin-aggregated median absolute deviation |

> **The bin-aggregated median and quartiles are lower than the particle version.** The difference is about half the bin width, that is, about 0.0125 for a bin width of 0.025. It arises because bin midpoints are paired with cumulative frequencies for interpolation; it is not a calculation error. The medians in Takashimizu & Iiyoshi (2016) were also obtained from bin midpoints, so use the **bin version when comparing with the 2016 paper** and the **particle version when you need a value close to the actual median**. Always state which one you used. Note that the binarization also differs (thresholds were set manually in the paper), so a difference may remain even with the bin version (see Section 7 of [08_Formulas.md](08_Formulas.md)). The mean and the mode are hardly affected.

### Grain-size statistics (R_Scale path only; Folk & Ward 1957)

For the R_Scale path, grain-size parameters are also computed from the sieve analysis data (the graphic method of Folk & Ward, 1957).

| Statistic | Meaning |
|---|---|
| Mz_phi | Mean grain size (phi units) |
| sigma_phi | Sorting (phi units) |
| Sk_phi | Skewness (phi units) |
| Kg_phi | Kurtosis (phi units) |
| Mz_mm | Mean grain size (mm units) |
| sigma_mm | Sorting (mm units) |

---

## 6. Output Files

Output is saved to `output_R_Stat/` (differs by path).

### 6.1 R_Eye path output

| File | Contents |
|---|---|
| `Stats_R_Eye_Summary.csv` | Per-sample statistics summary |
| `Histogram_R_Eye_<sample>.csv` | *R* histogram (count-based, per sample) |
| `Methods_R_Stat.txt` | Record for the Methods section of a paper (weighting, bin width, method for the median, number of particles, version of R, and an English draft) |

### 6.2 R_Scale path output

| File | Contents |
|---|---|
| `Stats_R_Scale_Summary.csv` | Per-sample statistics summary (including grain-size statistics) |
| `Histogram_R_Scale_<sample>.csv` | *R* histogram (weighted, per sample) |
| `Stats_R_Scale_ByClass_<sample>.csv` | *R* statistics per sieve class (with 95% confidence intervals) |
| `Histogram_GrainSize_Scale_<sample>.csv` | Grain-size distribution histogram |
| `Methods_R_Stat.txt` | Record for the Methods section of a paper (as in the R_Eye path) |

> `Stats_R_Scale_ByClass_*.csv` contains the mean *R* per sieve class and its 95% confidence interval (based on the t distribution; NA for classes with n < 2).

---

## 7. Definition of the *R* Bins

The *R* histogram bins are generated **starting from R_MAX = 0.913, the maximum obtained from test images, and stepping down by the bin width**. That is, the boundaries decrease as 0.913, 0.913 − bin_width, 0.913 − 2 × bin_width, and so on.

There is a reason for this. The value 0.913 is the maximum circularity obtained from test images and serves as the practical upper limit of *R*. By **anchoring the upper edge of the bins at 0.913**, the most rounded particles always fall into the topmost bin (values slightly above 0.913 are also counted there). If bins were instead built upward from 0, a fractional bin would arise at the high-*R* end and shift statistics such as the mode. The design pushes the fractional bin to the low-*R* (angular) end.

> This principle is applied consistently in both the R_Stat.R histogram and the mode calculation (`weighted_mode_fn`).

---

## 8. Common Errors and Remedies

| Error | Cause | Remedy |
|---|---|---|
| `Sieve_Analysis.csv not found` | R_Scale path but no Sieve_Analysis.csv | Place Sieve_Analysis.csv in `input_R_Stat/` |
| Stop due to sample name mismatch | A sample in `Particle_R_*.csv` is not in Sieve_Analysis.csv | Check both sets of sample names and match them (the `_v` suffix is removed for matching) |
| `missing columns` | Missing or incorrect CSV column names | Check the required columns (Section 2.3) |
| Stop due to mixed paths | R_Scale-origin and R_Eye-origin CSVs are mixed | Keep only one path |
| `Two or more CSV files were found for the same sample` | Two or more CSVs exist for one sample (the original and `_v2`, or copies of a file) | Keep only the version you want to use in `input_R_Stat/` |

> On a sample name mismatch, R_Stat.R stops while clearly showing the sample names on both sides and the missing name (a dialog is also shown in RStudio). It is designed not to fail silently, so the cause is clear.

---

## 9. Next Step

Once the statistics are computed, **plot them with R_Graph.R**. R_Graph.R reads the output of `output_R_Stat/` directly. See [05_R_Graph.md](05_R_Graph.md) for details.
