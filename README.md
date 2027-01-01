<h1>
<picture>
<source media="(prefers-color-scheme: dark)" srcset="docs/images/R_Toolkit_banner_dark.png">
<img src="docs/images/R_Toolkit_banner.png" alt="R_Toolkit: roundness beyond circularity" width="816">
</picture>
</h1>

[![ImageJ Macro](https://img.shields.io/badge/ImageJ_Macro-1F5C4E)](scripts/) [![R](https://img.shields.io/badge/R-276DC3)](scripts/) [![Release](https://img.shields.io/github/v/release/YasuTakashimi/R_Toolkit?color=5F5F5F)](https://github.com/YasuTakashimi/R_Toolkit/releases) [![License: MIT](https://img.shields.io/badge/License-MIT-5F5F5F)](LICENSE) [![DOI](https://img.shields.io/badge/DOI-10.5281%2Fzenodo.20316299-0072B2)](https://doi.org/10.5281/zenodo.20316299) [![Paper](https://img.shields.io/badge/Paper-10.1186%2Fs40645--015--0078--x-1F5C4E)](https://doi.org/10.1186/s40645-015-0078-x)

*[日本語版はこちら / Japanese version here](README_ja.md)*

A suite of ImageJ macros and R scripts for semi-automatically measuring, analyzing, and visualizing the roundness parameter ***R*** (Takashimizu & Iiyoshi, 2016) of sedimentary particles from optical photographs, microscope images, and scanner images.

> **New to Fiji or R?** [Getting Started](docs/01_Getting_Started.md#1-installation) takes you from installing Fiji, R, and RStudio through your first analysis.

**Version:** 2.0 (2026)  
**Author:** TAKASHIMIZU, Yasuhiro (Laboratory of Geology, Faculty of Education, Niigata University)  
**License:** MIT License

---

## Why R_Toolkit?

**Measure how round particles are, from photographs. Anyone can do it, for free.**

- **Everything is free.** The software it needs (Fiji, R, and RStudio) is also available free of charge. On-screen dialogs guide you, and no programming is required.
- **A tested measure of roundness.** *R* correlates strongly with the visual roundness of Krumbein (1941): r = 0.937 for 81 particles (quadratic regression). This is comparable to Fourier and fractal methods (0.940 and 0.939), which are harder to apply (Takashimizu & Iiyoshi, 2016, Table 3). Measured again with v2.0, *R* gave r = 0.940, higher than circularity alone (0.841).
- **Works for elongated particles.** Circularity falls when a particle is long, even if its outline is smooth and round. *R* corrects this by using the aspect ratio, as shown below.
- **From measurement to statistics.** R_Toolkit does not stop at measuring. From the values of individual particles, it computes the mean, median, percentiles, and mode, and draws the distributions. Combined with sieve analysis, the statistics are weighted by the mass of each grain-size class.

<img src="docs/images/R_concept.png" alt="Concept of the roundness parameter R. When the outline becomes rougher, both circularity and R fall. When a smooth shape becomes longer, circularity falls but R stays high." width="800">

> For how the new measurement was made, its results, the limits of *R*, how *R* is calculated, and how its values should be read, see [docs/08_Formulas.md](docs/08_Formulas.md).

### On-screen dialogs guide you

The dialogs tell you what to do next. For each photograph, outline the label and the ruler to erase them, and the particles are then detected automatically (in R_Scale, you first calibrate the scale with the ruler).

You can take the photographs indoors on a light box or outdoors against the sky ([how to photograph](docs/01_Getting_Started.md#0-photography-recommendations-read-this-first)).

<img src="docs/images/R_Scale_workflow.png" alt="Steps in R_Scale. 1: take a photo. 2: follow the on-screen guide. 3: outline the ruler and click OK to erase it. 4: grains are detected." width="800">

### See the whole distribution, not just one value

Roundness is a property of many particles, not of one. R_Graph turns the results into figures suited to reports and papers, saved as both PNG and PDF. **The PDF files are vector graphics: they stay sharp at any size, and you can freely edit their colors, lines, and text in software such as Adobe Illustrator.**

<img src="docs/images/R_Graph_H1.png" alt="Two examples of R_Graph output for measured sample H1: a histogram of R, and a grain-size histogram divided by R. Particles finer than 1 phi were sieved only, with no image analysis." width="800">

> Results for a measured sample, H1. The gray part of the lower graph (finer than 1 phi) was sieved only, with no image analysis. R_Graph also draws *R* for each grain-size class and compares samples (see [docs/05_R_Graph.md](docs/05_R_Graph.md)).

---

## Overview

R_Toolkit measures the roundness parameter ***R*** of particles — gravel, sand grains, industrial powders, microplastics, crushed stone, railway ballast, and so on — from particle images. It covers the entire process, from particle detection (ImageJ) through statistical analysis and figure generation (R).

The roundness parameter *R* is circularity corrected by aspect ratio. It resolves the problem of conventional circularity being underestimated for elongated particles (Takashimizu & Iiyoshi, 2016).

---

## Statement of Need

Particle roundness is a fundamental indicator for inferring transport distance, transport mode, and depositional environment. However, conventional circularity returns values lower than the true roundness for elongated particles, making it an inaccurate roundness indicator.

Takashimizu & Iiyoshi (2016) resolved this problem by proposing a new parameter, *R*, which corrects circularity by aspect ratio. R_Toolkit aims to make *R* measurable **by anyone, in a reproducible way**. The entire workflow — image binarization, particle detection, shape measurement, statistical processing, and plotting — is implemented with transparent logic, avoiding a black-box approach.

To handle both samples with a grain-size distribution (with sieve analysis) and samples with uniform grain size (without sieving), two analysis paths are provided (R_Scale / R_Eye).

---

## Key Features

- Removal of unwanted objects (labels, scale bars, dust, etc.)
- Automatic binarization (the Otsu threshold is shifted toward the background so that the outlines of translucent particles are kept; a separate setting is available for photographs with an uneven background, such as a cloudy sky)
- Automatic particle detection and shape measurement
- CSV output of *R* values and aspect ratio
- Per-sample re-analysis and version management
- Automatic record for the Methods section of a paper (settings used, threshold and particle counts of each photograph, and a draft text)
- Automatic discrimination between sieve-weighted statistics (R_Scale path) and unweighted statistics (R_Eye path)
- Plotting of histograms, violin plots, and more

---

## Scripts at a Glance

| Script | Language | Role |
|---|---|---|
| `R_Scale.ijm` | ImageJ Macro | With scale calibration: samples with a grain-size distribution (sieve analysis available) |
| `R_Eye.ijm` | ImageJ Macro | Without scale calibration: uniform grain size (no sieving; *R* only) |
| `R_Stat.R` | R | Statistical analysis (mean, percentiles, mode, histograms, etc.) |
| `R_Graph.R` | R | Visualization (histograms, violin plots, etc.) |
| `lib/R_Utils.R` | R | Shared utility functions (loaded automatically) |

**Choosing a path:**
- **R_Scale** — for samples where you perform sieve analysis and want to see the roundness distribution per grain size
- **R_Eye** — for samples with uniform grain size (industrial products, deposits sorted by a specific transport process, etc.)

---

## Workflow

```
[Images] -> R_Scale.ijm or R_Eye.ijm   (ImageJ: particle detection, R calculation)
               | Particle_R_*.csv
            R_Stat.R                    (R: statistical analysis)
               | Stats_*.csv / Histogram_*.csv
            R_Graph.R                   (R: plotting)
               | *.png / *.pdf
         [Figures and statistics]
```

The ImageJ macro writes per-particle *R* values to a CSV, R_Stat.R computes statistics and histograms, and R_Graph.R turns them into figures. See [docs/](docs/) for details on each script.

---

## Requirements

| Item | Requirement |
|---|---|
| ImageJ macro environment | Fiji (ImageJ 2.x), Java 21 or later |
| R environment | R + RStudio |
| R packages | `rstudioapi` (required for the folder-selection GUI), `ggplot2` (required for R_Graph) |
| OS | Windows 10/11, macOS, Linux |

> **Note:** The R scripts use `rstudioapi` for folder-selection dialogs, so they **assume execution within RStudio**.

Fiji is available free of charge at [https://fiji.sc](https://fiji.sc), R at [https://www.r-project.org](https://www.r-project.org), and RStudio at [https://posit.co](https://posit.co).

### Verification status (v2.1, January 2027)

- **Windows:** for each of the R_Scale and R_Eye paths, one real sample was processed from the macro (in Fiji) to the figures of the R scripts (in RStudio), and both were confirmed to work.
- **Not yet checked on Windows:** processing several samples together, and resuming samples with deferred images.
- **macOS:** not tested.

If you find a problem, please report it through [GitHub Issues](https://github.com/YasuTakashimi/R_Toolkit/issues).

---

## Quick Start

1. In Fiji, choose **Plugins > Macros > Run...** and select `R_Scale.ijm` (or `R_Eye.ijm`)
2. Select the `input_R_Scale` (or `input_R_Eye`) folder -> particle detection and *R* calculation run, producing `Particle_R_*.csv`
3. Copy the resulting `Particle_R_*.csv` into the `input_R_Stat` folder
4. Run `R_Stat.R` in RStudio -> statistics and histograms are produced
5. Run `R_Graph.R` in RStudio -> figures (PNG, PDF) are produced

See [docs/01_Getting_Started.md](docs/01_Getting_Started.md) for detailed instructions.

---

## Documentation Map

| File | Contents |
|---|---|
| [docs/00_README.md](docs/00_README.md) | Overview of the whole project |
| [docs/01_Getting_Started.md](docs/01_Getting_Started.md) | Installation and a first end-to-end walkthrough |
| [docs/02_R_Scale.md](docs/02_R_Scale.md) | R_Scale.ijm manual |
| [docs/03_R_Eye.md](docs/03_R_Eye.md) | R_Eye.ijm manual |
| [docs/04_R_Stat.md](docs/04_R_Stat.md) | R_Stat.R manual |
| [docs/05_R_Graph.md](docs/05_R_Graph.md) | R_Graph.R manual |
| [docs/06_Workflow.md](docs/06_Workflow.md) | Script integration and data handoff |
| [docs/07_Folder_Structure.md](docs/07_Folder_Structure.md) | Folder structure |
| [docs/08_Formulas.md](docs/08_Formulas.md) | Formulas, coefficients, and references |
| [docs/09_FAQ.md](docs/09_FAQ.md) | Frequently asked questions |
| [docs/10_Citation_License.md](docs/10_Citation_License.md) | Citation and license |

---

## Citation

When publishing research that uses R_Toolkit, please cite the following paper:

> Takashimizu, Y. & Iiyoshi, M., 2016,
> New parameter of roundness *R*: circularity corrected by aspect ratio.
> *Progress in Earth and Planetary Science*, **3**, 2, pp. 1–16.
> DOI: [10.1186/s40645-015-0078-x](https://doi.org/10.1186/s40645-015-0078-x)

To cite the software itself, please use the Zenodo DOI below, which covers all versions, and state the version you used (e.g., v2.1).  
DOI: [10.5281/zenodo.20316299](https://doi.org/10.5281/zenodo.20316299)

---

## License

This software is released under the MIT License. See [LICENSE](LICENSE) for details.

---

## Acknowledgements

The author carried out the scientific design of this software and decided which methods to adopt. AI (Claude, Anthropic) was used to assist with coding and documentation, and also to propose the binarization step for translucent particles, to run verification tests, and to find bugs and propose fixes. The author reviewed the results and also tested the macros and the R scripts on a Windows system.

---

## Support & Feedback

For bug reports, questions, or improvement suggestions, please open an Issue on GitHub:

→ [https://github.com/YasuTakashimi/R_Toolkit/issues](https://github.com/YasuTakashimi/R_Toolkit/issues)

When reporting a bug, please include the following where possible:
- Error message (if any)
- Steps to reproduce
- ImageJ/Fiji version
- Sample image (if possible)
