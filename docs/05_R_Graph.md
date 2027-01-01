# R_Graph.R Manual

*[日本語版はこちら / Japanese version here](05_R_Graph_ja.md)*
*[← Back to the overall guide](00_README.md)*

R_Graph.R is an R script that reads the statistical data output by R_Stat.R and draws figures (histograms, violin plots, etc.) for roundness *R* and grain size.

---

## 1. What is R_Graph?

R_Graph.R reads the output of R_Stat.R in `output_R_Stat/` and generates PNG and PDF figures.

Like R_Stat.R, it **automatically detects whether it is the R_Scale path or the R_Eye path** from the file names in `output_R_Stat/` (R_Scale if `Histogram_R_Scale_*.csv` exists; R_Eye if `Histogram_R_Eye_*.csv` exists). If both are mixed, it stops with an error.

> Run R_Graph.R using **Source** in RStudio (avoid select-all execution with Ctrl+Enter). See [01_Getting_Started.md](01_Getting_Started.md) for the reason.

---

## 2. Preparation

Before running R_Graph.R, you must have **run R_Stat.R so that statistics files exist in `output_R_Stat/`**. R_Graph.R reads this folder as its input.

```
Any project folder/
├── output_R_Stat/          <- output of R_Stat.R (input to R_Graph)
└── output_R_Graph/         <- output of R_Graph.R (auto-generated)
```

---

## 3. How to Run

### 3.1 Source execution

Open `scripts/R_Graph.R` in RStudio and run it with the **Source** button (Ctrl+Shift+S).

### 3.2 Selecting the output_R_Stat folder

Select the **`output_R_Stat` folder** in the folder-selection dialog (note: `output`, not `input`). If the folder is not named `output_R_Stat`, a warning is shown and the script continues. If you see the warning, check that you selected the correct folder.

### 3.3 Automatic input mode detection (R_Scale path)

For the R_Scale path, one of two input modes is selected automatically.

| Mode | Condition | Behavior |
|---|---|---|
| from_output | `Histogram_R_Scale_*.csv` exists in `output_R_Stat/` | Read R_Stat's output and plot (normal) |
| from_raw | The above does not exist | Recompute from the raw CSVs in `input_R_Stat/` and plot (fallback) |

Normally, from_output is used. For the R_Eye path, only from_output is available.

---

## 4. Output Figures

The figures produced differ by path. R_Eye outputs only the *R* histogram (Fig3.1), while R_Scale outputs up to five types (Compare_R_mean only when there are two or more samples).

### 4.1 Fig3.1 — *R* Histogram (both paths)

A histogram showing the frequency distribution of *R* values. Vertical lines are drawn at positions such as the mode.

- R_Scale: `<sample>_Fig3.1_R_histogram_R_Scale.png` / `.pdf` (sieve-weighted)
- R_Eye: `<sample>_Fig3.1_R_histogram_R_Eye.png` / `.pdf` (count-based; Y axis is Frequency [%])

<img src="images/R_Eye_Kajikawa.png" alt="Example of an R histogram from the R_Eye path: 50 pieces of gravel from the Kajikawa River, mean 0.858." width="600">

> An example from the R_Eye path: 50 pieces of gravel from the Kajikawa River, Niigata, Japan, measured from one photograph taken against the sky (see [01_Getting_Started.md](01_Getting_Started.md) for how it was taken). An example from the R_Scale path is shown in the [README](../README.md).

> The median (Md) in the figure is obtained from bin midpoints in the R_Scale path and from the individual *R* values in the R_Eye path. The R_Scale value is lower than the particle-based median by about half the bin width (about 0.0125 for 0.025). See Section 5 of [04_R_Stat.md](04_R_Stat.md) for details.

### 4.2 Fig3.2 — Grain-size Histogram (R_Scale only)

A histogram of the grain-size distribution based on sieve analysis. The horizontal axis is grain size (phi units).

`<sample>_Fig3.2_GrainSize_histogram_R_Scale.png` / `.pdf`

### 4.3 Fig3.3 — *R* Distribution by Grain-size Class, Violin Plot (R_Scale only)

Shows the distribution of *R* for each sieve class as a violin plot. You can see how roundness varies with grain size.

`<sample>_Fig3.3_R_violin_by_grainsize_R_Scale.png` / `.pdf`

### 4.4 Fig3.4 — Median *R* vs. Median Grain Size (R_Scale only)

Plots the relationship between the median *R* and the median grain size, with quartile (Q1–Q3) error bars. Multiple samples can be compared together. The median and quartiles of *R* are obtained from bin midpoints (see the note in 4.1).

`<sample(s)>_Fig3.4_R_vs_GrainSize_quartiles_R_Scale.png` / `.pdf`

### 4.5 Compare_R_mean — Sample Comparison (R_Scale only)

A figure comparing the weighted mean *R* across all samples. It is produced only when there are two or more samples.

`Compare_R_mean.png` / `.pdf`

---

## 5. Output Format

- All figures are output in **both PNG (300 dpi) and PDF**
- Figure sizes are specified in **mm units**
- PNG is suited to printing and slides; PDF is a vector format suited to papers and enlargement

---

## 6. Output Location

All figures are saved to `output_R_Graph/`.

```
output_R_Graph/
├── SampleA_Fig3.1_R_histogram_R_Scale.png
├── SampleA_Fig3.1_R_histogram_R_Scale.pdf
├── SampleA_Fig3.2_GrainSize_histogram_R_Scale.png
├── ...
└── Compare_R_mean.pdf
```

---

## 7. Common Errors and Remedies

| Error | Cause | Remedy |
|---|---|---|
| Stop due to mixed paths | Both R_Scale and R_Eye histogram CSVs are in `output_R_Stat/` | Keep only one path |
| Folder name warning | A folder other than `output_R_Stat` was selected | Select `output_R_Stat` |
| No figures generated | R_Stat.R was not run first | Run R_Stat.R first |
| `ggplot2`-related error | Package not installed | Run `install.packages("ggplot2")` |

---

## 8. Next Step

This completes the sequence of images → particle detection → statistics → plotting. See [06_Workflow.md](06_Workflow.md) for the integration of all scripts, and [04_R_Stat.md](04_R_Stat.md) for the statistics underlying the figures.
