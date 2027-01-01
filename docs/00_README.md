# R_Toolkit Documentation — Overall Guide

*[日本語版はこちら / Japanese version here](00_README_ja.md)*
*[← Back to top README](../README.md)*

This page is the entry point for the entire R_Toolkit documentation. It is organized so you can find out where to start reading and which path to use for your samples. Detailed instructions for each script are in their respective pages.

---

## 1. Reading Order

If you are using R_Toolkit for the first time, we recommend reading in the following order:

1. **[01_Getting_Started.md](01_Getting_Started.md)** — installing Fiji and R, and a first end-to-end walkthrough
2. Check which path (R_Scale or R_Eye) suits your sample in "2. Choosing a Path" below
3. The manual for your chosen path (**[02_R_Scale.md](02_R_Scale.md)** or **[03_R_Eye.md](03_R_Eye.md)**)
4. Statistics and plotting (**[04_R_Stat.md](04_R_Stat.md)** → **[05_R_Graph.md](05_R_Graph.md)**)

If you already know how to use the toolkit, go directly to the page you need from "4. Documentation List" below.

---

## 2. Choosing a Path (R_Scale or R_Eye)

R_Toolkit has two analysis paths. Choose based on **whether your sample has a uniform grain size**.

| Consideration | Choose R_Scale | Choose R_Eye |
|---|---|---|
| Grain size of the sample | Has a range (you want the grain-size distribution) | Roughly uniform |
| Sieve analysis | Performed | Not performed |
| Scale calibration (px/mm) | Performed (also outputs grain size in mm) | Not performed (*R* only; in px) |
| Statistical weighting | Weighted by sieve class | Unweighted |
| Typical targets | Natural deposits such as river gravel and beach sand | Industrial products, deposits sorted by a specific transport mode, samples with uniform grain size |

### Difference in the output CSV

Both paths output particle data named `Particle_R_<sample>.csv`, but **the column structure differs**.

- **R_Scale**: includes the `sieve_phi` (sieve class) and `Scale_pxPerMm` (scale) columns
- **R_Eye**: does not include these columns (*R* and shape quantities only)

**R_Stat.R automatically detects** the presence or absence of these columns and switches between weighted statistics (R_Scale) and unweighted statistics (R_Eye). Therefore, a single run of R_Stat.R processes only one path's CSVs (mixing them causes an error and stops).

> **Note:** Because R_Eye does not perform scale calibration, it does not output grain size in mm. If you need the grain-size distribution, use R_Scale.

---

## 3. The Overall Flow (Map)

```
Is the grain size of the sample uniform?
        |
   +----+----+
  No          Yes
   |            |
R_Scale.ijm   R_Eye.ijm        (ImageJ: particle detection, R calculation)
   |            |
   +--- Particle_R_*.csv ---+
                            |
                       (copy to input_R_Stat)
                            |
                        R_Stat.R          (R: statistical analysis)
                            |
              Stats_*.csv / Histogram_*.csv
                            |
                       (handed off automatically)
                            |
                        R_Graph.R         (R: plotting)
                            |
                       *.png / *.pdf
```

The ImageJ layer (R_Scale / R_Eye) does not put the path name in its output file names; only the products of the R layer (R_Stat / R_Graph) are distinguished with `_R_Scale` / `_R_Eye`. See [06_Workflow.md](06_Workflow.md) for details on data handoff between scripts.

---

## 4. Documentation List

| File | Contents | When to read |
|---|---|---|
| [01_Getting_Started.md](01_Getting_Started.md) | Installation and a first end-to-end walkthrough | You want to start from setting up the environment |
| [02_R_Scale.md](02_R_Scale.md) | R_Scale.ijm manual | You want to analyze with sieve analysis |
| [03_R_Eye.md](03_R_Eye.md) | R_Eye.ijm manual | You want to analyze without sieving |
| [04_R_Stat.md](04_R_Stat.md) | R_Stat.R manual | You want to know the meaning and outputs of the statistics |
| [05_R_Graph.md](05_R_Graph.md) | R_Graph.R manual | You want to know the types of figures and how to customize them |
| [06_Workflow.md](06_Workflow.md) | Script integration and data handoff | You want to understand the overall flow in detail |
| [07_Folder_Structure.md](07_Folder_Structure.md) | Folder structure | You want to know how to create folders and the naming rules |
| [08_Formulas.md](08_Formulas.md) | Formulas, coefficients, and references | You want to check the formula for *R* |
| [09_FAQ.md](09_FAQ.md) | FAQ and troubleshooting | When you are stuck |
| [10_Citation_License.md](10_Citation_License.md) | Citation and license | You are using it in a paper, or want to know how to cite |

---

## 5. Terminology

The meanings and formulas of the main terms used throughout the documentation (*R*, circularity, aspect ratio, sieve class, etc.) are collected in **[08_Formulas.md](08_Formulas.md)**. Refer to that page whenever a term is unclear.

In this documentation, italic *R* is the roundness parameter, and upright R is the software.

---

*This page is the entry point to the documentation. If in doubt, start with [01_Getting_Started.md](01_Getting_Started.md).*
