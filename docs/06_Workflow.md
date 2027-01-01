# Workflow (Script Integration)

*[日本語版はこちら / Japanese version here](06_Workflow_ja.md)*
*[← Back to the overall guide](00_README.md)*

This page explains how the four scripts (R_Scale / R_Eye → R_Stat → R_Graph) hand off data — what goes from which folder to where next. For detailed usage of each script, see its individual manual.

---

## 1. The Overall Flow

```
[Images]
   |
   v
R_Scale.ijm  or  R_Eye.ijm              (ImageJ: particle detection, R calculation)
   |   Output: output_R_Scale/ or output_R_Eye/
   |          Particle_R_<sample>.csv / Methods_<sample>.txt
   |
   |  *Manual copy (+ prepare Sieve_Analysis.csv for R_Scale)
   v
input_R_Stat/
   |
   v
R_Stat.R                                (R: statistical analysis)
   |   Output: output_R_Stat/
   |          Stats_*.csv / Histogram_*.csv / Methods_R_Stat.txt
   |
   |  (Automatic: R_Graph reads output_R_Stat directly)
   v
R_Graph.R                               (R: plotting)
   |   Output: output_R_Graph/
   |          *.png / *.pdf
   v
[Figures and statistics]
```

The key point is that **a manual copy is needed in only one place** (the ImageJ output to `input_R_Stat/`). R_Stat → R_Graph is connected automatically.

---

## 2. Folders Each Script Selects, and Inputs/Outputs

| Script | Folder selected | Input read | Output written |
|---|---|---|---|
| R_Scale.ijm | `input_R_Scale` | Original images | `output_R_Scale/` |
| R_Eye.ijm | `input_R_Eye` | Original images | `output_R_Eye/` |
| R_Stat.R | `input_R_Stat` | `Particle_R_*.csv` (+ `Sieve_Analysis.csv` for R_Scale) | `output_R_Stat/` |
| R_Graph.R | `output_R_Stat` | R_Stat's output | `output_R_Graph/` |

> Only R_Graph.R selects an `output_` folder (because it reads R_Stat's output directly). The other three select `input_` folders.

---

## 3. Details of the Handoffs

### Handoff 1: ImageJ → R_Stat (manual copy)

Copy the ImageJ macro output `Particle_R_*.csv` into `input_R_Stat/` yourself.

**For the R_Scale path:**
- Copy `output_R_Scale/Particle_R_*.csv` into `input_R_Stat/`
- Also **prepare `Sieve_Analysis.csv` yourself** and place it in `input_R_Stat/` (see [04_R_Stat.md](04_R_Stat.md) for the format)

**For the R_Eye path:**
- Copy `output_R_Eye/Particle_R_*.csv` into `input_R_Stat/`
- `Sieve_Analysis.csv` is not needed

> For the R_Scale path, when all samples complete normally, ImageJ displays a dialog listing the file names to copy.

### Handoff 2: R_Stat → R_Graph (automatic)

R_Graph.R reads `output_R_Stat/` directly, so no manual copy is needed. After running R_Stat.R, just run R_Graph.R and select the `output_R_Stat` folder.

---

## 4. The Complete Flow per Path

### R_Scale path (with sieve analysis; also measures grain size)

1. Place images in `input_R_Scale/<sample>/`
2. Run **R_Scale.ijm** → `output_R_Scale/Particle_R_*.csv`
3. Copy `Particle_R_*.csv` into `input_R_Stat/`
4. Create `Sieve_Analysis.csv` and place it in `input_R_Stat/`
5. Run **R_Stat.R** (select `input_R_Stat`) → statistics and histograms in `output_R_Stat/`
6. Run **R_Graph.R** (select `output_R_Stat`) → up to five types of figures in `output_R_Graph/`

### R_Eye path (no sieving; *R* only)

1. Place images in `input_R_Eye/<sample>/`
2. Run **R_Eye.ijm** → `output_R_Eye/Particle_R_*.csv`
3. Copy `Particle_R_*.csv` into `input_R_Stat/` (no Sieve_Analysis.csv needed)
4. Run **R_Stat.R** (select `input_R_Stat`) → statistics and histograms in `output_R_Stat/`
5. Run **R_Graph.R** (select `output_R_Stat`) → *R* histogram (Fig3.1) in `output_R_Graph/`

---

## 5. Fixed Folder Names

The following folder names **cannot be changed**. The scripts assume these names.

| Folder name | Role | How created |
|---|---|---|
| `input_R_Scale` | R_Scale input (images) | Create yourself |
| `output_R_Scale` | R_Scale output | Auto-generated |
| `input_R_Eye` | R_Eye input (images) | Create yourself |
| `output_R_Eye` | R_Eye output | Auto-generated |
| `input_R_Stat` | R_Stat input (CSV) | Create yourself |
| `output_R_Stat` | R_Stat output | Auto-generated |
| `output_R_Graph` | R_Graph output | Auto-generated |

Sample folder names and file names cannot contain **commas (,), pipes (|), `..`, `/`, or `\`** (to prevent CSV corruption and path errors).

---

## 6. Do Not Mix Paths

In a single run of R_Stat.R / R_Graph.R, **do not mix the R_Scale path and the R_Eye path**. If files from both paths are mixed in `input_R_Stat/` (or `output_R_Stat/`), the script stops with an error.

When analyzing a different path, swap the contents of `input_R_Stat/` and `output_R_Stat/` (or prepare a separate project folder).

---

## 7. Details of Each Script

| Script | Manual |
|---|---|
| R_Scale.ijm | [02_R_Scale.md](02_R_Scale.md) |
| R_Eye.ijm | [03_R_Eye.md](03_R_Eye.md) |
| R_Stat.R | [04_R_Stat.md](04_R_Stat.md) |
| R_Graph.R | [05_R_Graph.md](05_R_Graph.md) |

See [07_Folder_Structure.md](07_Folder_Structure.md) for the overall folder structure.
