# Getting Started

*[日本語版はこちら / Japanese version here](01_Getting_Started_ja.md)*
*[← Back to the overall guide](00_README.md)*

This page explains how to set up the environment for first-time use of R_Toolkit and how to run a complete analysis from images to figures. It covers both the R_Scale path (with sieving) and the R_Eye path (without sieving).

---

## 0. Photography Recommendations (Read This First)

To measure roundness accurately, it is important to prepare images **in which particle silhouettes can be clearly identified**. **Backlit (transmitted-light) photography is recommended.**

- **Indoors:** Placing particles on a light box (transmission table) yields sharper outlines.
- **Outdoors:** Placing particles on a transparent plate and photographing from below with the sky as the background yields well-defined particle contours. This also works on a cloudy day, as shown below.

<img src="images/Outdoor_photography.jpg" alt="Photographing gravel outdoors. 1 Collect the gravel on the riverbed. 2 Set up the stand with a clear plate and place the camera below, facing up. 3 Spread the gravel on the plate without contact. 4 Photograph from below against the sky." width="800">

> Example: gravel of the Kajikawa River, Niigata, Japan. Spread the particles so that they do not touch each other. The image is mirrored because it is taken from below, but this does not affect *R*. Enclose and erase the frame of the stand in the object-removal step. For R_Scale, also place a ruler on the plate for scale calibration.
>
> **When the brightness of the sky is uneven, choose "Opaque grains only" on the "Grain Type" screen.** With the default setting, "Standard", dark parts of clouds may be detected as particles and joined to nearby particles. In the photograph shown here, some particles were not separated correctly with "Standard", whereas all 50 were measured individually with "Opaque grains only". Use this setting only for opaque particles such as gravel. With either setting, always check in the output binary image (PNG) that each particle was detected separately and correctly (see Section 7 of [08_Formulas.md](08_Formulas.md)).

> **Requirement: use photographs with a bright background and dark particles.** The macros take the most frequent gray level between 128 and 255 (0 = black, 255 = white) as the background. Photographs of bright particles on a dark background cannot be measured.
>
> With blurry images or images with low contrast between particles and background, binarization (black-and-white conversion) may fail and particles may not be detected.

---

## 1. Installation

### 1.1 Fiji (ImageJ)

Required for running the ImageJ macros (`R_Scale.ijm` / `R_Eye.ijm`).

1. On the [Fiji downloads page](https://imagej.net/software/fiji/downloads), download the version for your operating system from the **table at the top** (`x86-64` for most Windows PCs)
2. Unzip it and place it inside your own user folder (for example, `C:\Users\your name\Fiji`; no installation step needed)
3. Confirm that Fiji launches
4. Click the status bar (the bottom line of the small, wide Fiji window) and confirm that it shows **Java 21** or later

**Requirements:** ImageJ 2.x, Java 21 or later.

> **Common pitfalls**
>
> - **Do not choose the older versions listed further down the page (for Java 8 and earlier).** R_Toolkit has been tested with Java 21.
> - **Do not choose "Portable (no JDK)" either.** It does not include Java, so you would have to install Java separately.
> - **Do not place Fiji in `C:\Program Files`.** Windows blocks Fiji from writing there, so Fiji cannot be updated.

### 1.2 R and RStudio

Required for statistical analysis (`R_Stat.R`) and plotting (`R_Graph.R`).

**Install R first, then RStudio.** RStudio is an interface for R and does not work without R itself.

1. Download and install R itself from [https://cloud.r-project.org](https://cloud.r-project.org)
2. Download and install RStudio Desktop (free) from the [RStudio download page](https://docs.posit.co/ide/user/download.html) (Positron, also promoted on that page, is a different program)
3. Launch RStudio and confirm that `R version ...` appears in the **Console** on the left

The latest RStudio supports Windows 11 and macOS 15 or later (checked in December 2026). For older systems, see the [list of earlier versions](https://docs.posit.co/supported-versions/rstudio.html).

> **Important:** The R scripts use `rstudioapi` for folder-selection dialogs, so they **assume execution within RStudio**. They have not been verified with R alone or with other IDEs.
>
> Also, run the R scripts using the **Source** button (or Ctrl+Shift+S). **Avoid running them by selecting all with Ctrl+A → Ctrl+Enter.** These scripts load the shared functions in `lib/R_Utils.R` relative to their own file location, and with Ctrl+Enter execution that location may not be obtained correctly, causing the script to stop with an error partway through.

### 1.3 R Packages

Launch RStudio and run the following in the console:

```r
install.packages("rstudioapi")
install.packages("ggplot2")
```

When it finishes, run the following two lines. If a version number appears for each, you are ready.

```r
packageVersion("rstudioapi")
packageVersion("ggplot2")
```

| Package | Purpose | Required by |
|---|---|---|
| `rstudioapi` | Folder-selection dialogs | R_Stat.R, R_Graph.R |
| `ggplot2` | Plotting | R_Graph.R |

> `lib/R_Utils.R` (shared functions) is loaded automatically by the scripts, so no separate installation is needed.

### 1.4 Obtaining R_Toolkit

Obtain it from the [GitHub repository](https://github.com/YasuTakashimi/R_Toolkit).

- **Method A (easy):** Click "Code" at the top right of the page, then "Download ZIP," and unzip
- **Method B (Git users):** `git clone https://github.com/YasuTakashimi/R_Toolkit.git`

After unzipping, the four scripts and `lib/` are in the `scripts/` folder.

---

## 2. Preparing Folders

Before starting an analysis, create the input folder. **Folder names are fixed** and cannot be changed.

### For the R_Scale path

```
Any project folder/
└── input_R_Scale/          <- this name is fixed
    ├── SampleA/            <- sample folder (any name)
    │   ├── image001.jpg
    │   └── image002.jpg
    └── SampleB/
        └── image001.jpg
```

### For the R_Eye path

```
Any project folder/
└── input_R_Eye/            <- this name is fixed
    └── SampleA/
        └── image001.jpg
```

### Notes on folder and file names

- The name `input_R_Scale` / `input_R_Eye` cannot be changed
- **Commas (,) cannot be used** in sample folder names or image file names (they corrupt the CSV output)
- `..`, `/`, and `\` cannot be used in sample folder names
- Supported image formats: JPG, JPEG, TIF, TIFF, BMP, PNG
- `output_R_Scale` / `output_R_Eye` is created automatically at run time (in the same directory as `input_R_*`)

---

## 3. Tutorial (From Images to Figures)

This section covers the actual analysis flow. The steps are almost the same for R_Scale and R_Eye, but there is **one difference in the input for R_Stat.R** (described below).

### Step 1: Run the ImageJ macro

1. Launch Fiji
2. Choose **Plugins > Macros > Run...** from the menu
3. Select and open `R_Scale.ijm` (or `R_Eye.ijm`); it starts immediately
4. Click "OK" on the splash screen (author and citation information)
5. Select the `input_R_Scale` (or `input_R_Eye`) folder
6. A dialog to select samples to analyze appears; make your selection, then choose the setting on the "Grain Type" screen (**if in doubt, keep the default, "Standard"**)
7. For each image, a screen appears for removing unwanted objects (labels, scale bars, dust)
   - Enclose one object at a time with the rectangle, polygon, or freehand tool (do not touch any particles), then click OK to erase it (filled to match the background)
   - If an edge of the photograph is dark, enclose and erase that area in the same way
   - When you have removed everything, choose "Yes - proceed to binarization"
8. Binarization, particle detection, and *R* calculation run automatically, producing `Particle_R_<sample>.csv` and `Methods_<sample>.txt`, a record for the Methods section of a paper

The output goes to `output_R_Scale/` (or `output_R_Eye/`).

### Step 2: Copy the CSV to the R_Stat input folder

**Copy the `Particle_R_*.csv` files** produced in `output_R_Scale/` (or `output_R_Eye/`) **into the `input_R_Stat/` folder.**

```
Any project folder/
└── input_R_Stat/           <- this name is fixed; create it yourself
    ├── Particle_R_SampleA.csv
    └── Particle_R_SampleB.csv
```

> **Additional step for the R_Scale path only:** For R_Scale, you also need to place **`Sieve_Analysis.csv` in `input_R_Stat/`**, summarizing the sieve analysis results. Without it, R_Stat.R will stop. It is not needed for the R_Eye path.
>
> See [04_R_Stat.md](04_R_Stat.md) for the format of `Sieve_Analysis.csv`.

### Step 3: Run R_Stat.R (statistical analysis)

1. Open `scripts/R_Stat.R` in RStudio
2. Run it with the **Source** button (or Ctrl+Shift+S) (avoid select-all execution with Ctrl+Enter)
3. Select the `input_R_Stat` folder in the folder-selection dialog
4. Answer the settings dialog (*R* bin width, etc.)
5. Statistics files are output to `output_R_Stat/`

R_Stat.R looks at the columns of `Particle_R_*.csv` and **automatically detects whether it is the R_Scale path or the R_Eye path** (based on the presence or absence of the `sieve_phi` column).

Main outputs (differ by path):
- R_Scale: `Stats_R_Scale_Summary.csv`, `Histogram_R_Scale_<sample>.csv`, and others
- R_Eye: `Stats_R_Eye_Summary.csv`, `Histogram_R_Eye_<sample>.csv`

### Step 4: Run R_Graph.R (plotting)

1. Open `scripts/R_Graph.R` in RStudio
2. Run it with the **Source** button
3. Select the **`output_R_Stat` folder** in the folder-selection dialog (it reads R_Stat's output directly)
4. Figures are output to `output_R_Graph/`

R_Graph.R also automatically detects the path from the file names in `output_R_Stat/`.

Main outputs:
- R_Scale: `<sample>_Fig3.1_R_histogram_R_Scale.png` and several other figures
- R_Eye: `<sample>_Fig3.1_R_histogram_R_Eye.png` (*R* histogram only)

### Step 5: Check the output

If PNG and PDF figures appear in `output_R_Graph/`, the run succeeded. The binarized images (particle-detection results) are saved as PNG in `output_R_Scale/<sample>/` (or `output_R_Eye/<sample>/`). You can use these binarized images (white background, black particles) to verify that particles were detected correctly.

---

## 4. The Whole Folder, Summarized

In the end, the project folder looks like this (R_Scale example):

```
Any project folder/
├── input_R_Scale/          <- original images (you prepare these)
├── output_R_Scale/         <- output of R_Scale.ijm (auto-generated)
├── input_R_Stat/           <- Particle_R_*.csv + Sieve_Analysis.csv (you copy/place these)
├── output_R_Stat/          <- output of R_Stat.R (auto-generated)
└── output_R_Graph/         <- output of R_Graph.R (auto-generated)
```

See [07_Folder_Structure.md](07_Folder_Structure.md) for details on the folder structure of each path.

---

## 5. What to Read Next

- Detailed usage of each macro → [02_R_Scale.md](02_R_Scale.md) / [03_R_Eye.md](03_R_Eye.md)
- Meaning of the statistics → [04_R_Stat.md](04_R_Stat.md)
- Types of figures → [05_R_Graph.md](05_R_Graph.md)
- When things go wrong → [09_FAQ.md](09_FAQ.md)
