# R_Scale.ijm Manual

*[日本語版はこちら / Japanese version here](02_R_Scale_ja.md)*
*[← Back to the overall guide](00_README.md)*

R_Scale.ijm is an ImageJ macro that performs scale calibration (px/mm) and measures, in addition to the roundness parameter *R*, the **grain size in mm**. It supports both samples that have undergone sieve analysis and those that have not.

---

## 1. What is R_Scale?

R_Scale.ijm semi-automatically measures the following from particle images:

- The roundness parameter *R* (Takashimizu & Iiyoshi, 2016)
- Aspect ratio and circularity
- **Grain size in mm** based on scale calibration (arithmetic mean diameter, geometric mean diameter, minimum/maximum Feret diameter)
- (In sieve analysis mode) statistics per sieve class

### Difference from R_Eye

| | R_Scale | R_Eye |
|---|---|---|
| Scale calibration (px/mm) | Yes | No |
| Grain size in mm | Output | Not output |
| Sieve analysis | Selectable on/off | None |
| Use case | Analysis where you also want the grain size | Analysis where *R* alone is sufficient |

If you do not need grain size in mm, or you work with images that lack scale information, use [R_Eye.ijm](03_R_Eye.md) instead.

---

## 2. Preparation

### Folder structure

```
Any project folder/
└── input_R_Scale/          <- this name is fixed
    ├── SampleA/            <- sample folder (any name)
    │   ├── image001.jpg
    │   └── image002.jpg
    └── SampleB/
        └── image001.jpg
```

- The name `input_R_Scale` cannot be changed
- **Commas (,) cannot be used** in sample folder names or file names
- `..`, `/`, and `\` cannot be used in sample folder names
- Supported formats: JPG, JPEG, TIF, TIFF, BMP, PNG
- `output_R_Scale` is auto-generated at run time (same directory as `input_R_Scale`)

See [01_Getting_Started.md](01_Getting_Started.md) for photography recommendations (transmitted-light photography).

---

## 3. Launch and Basic Flow

### 3.1 Launch

1. Launch Fiji
2. Choose **Plugins > Macros > Run...** from the menu
3. Select and open `R_Scale.ijm`; it starts immediately
4. Click "OK" on the splash screen (author and citation information)

> You can also drag and drop the macro and run it from the Script Editor, but the error "could not match input" may appear. This is a problem in the Fiji editor, not in the macro (see [09_FAQ.md](09_FAQ.md)).

### 3.2 Selecting the sieve analysis mode

At the start of a session, select the sieve analysis mode.

```
┌────────────────────────────────────────┐
│ Sieve Analysis Mode                    │
│                                        │
│ Is this R_Scale session for particles  │
│ collected by sieve analysis?           │
│                                        │
│ ○ Yes (sieved sample)   <- default      │
│ ○ No (unsieved/raw sample)             │
└────────────────────────────────────────┘
```

| Choice | Meaning |
|---|---|
| **Yes (sieved sample)** | A sieved sample. Sieve-class-weighted statistics are available |
| **No (unsieved/raw sample)** | An unsieved sample. Sieving is skipped; *R* and grain size only |

**If you choose Yes**, you then select the sieve interval.

```
┌────────────────────────────────┐
│ Sieve Interval                 │
│ Select the sieve interval used:│
│ ○ 1 phi                        │
│ ○ 1/2 phi   <- default          │
│ ○ 1/4 phi                      │
└────────────────────────────────┘
```

> The sieve mode choice determines whether the `sieve_phi` column is included in the output CSV (see Section 7).

### 3.3 Selecting the input_R_Scale folder

Select the `input_R_Scale` folder. **An error occurs if the folder is not named `input_R_Scale`.**

### 3.4 Sample selection

Select the samples to analyze.

| Option | Behavior |
|---|---|
| **New and pending** | Samples not yet analyzed and samples with deferred images (default) |
| **All** | All samples |
| **Individual** | Select individually via checkboxes |

`[new]` indicates a first-time analysis, `[previous run found]` a previously analyzed sample, and `[PENDING re-analysis]` a sample with images still deferred for re-photography (see Section 6).

### 3.5 Grain type

Choose how the binarization threshold is determined. **If in doubt, choose "Standard" (default).**

| Option | Photographs |
|---|---|
| **Standard** | Most photographs, including those of opaque particles. Default |
| **Opaque grains only** | Photographs with an uneven background, such as a cloudy sky, in which dark parts of the background are detected as particles. Use it **only for opaque particles** |

If you choose "Opaque grains only" for photographs that include translucent particles (such as quartz), their bright rims can be classified as background, and *R* can be underestimated. **Use the same setting for all samples that you compare.** A sample with deferred images keeps the setting it was started with, whatever you choose here. See Section 7 of [08_Formulas.md](08_Formulas.md) for details.

### 3.6 Re-analysis mode

Displayed when previously analyzed samples are included in the selection.

| Option | Behavior |
|---|---|
| **Keep previous results** | Retain previous results and output as a new version (`_v2`, `_v3`, …) |
| **Delete previous results** | Delete the specified version(s) before re-analyzing |

Choosing Delete opens a dialog to select which versions to delete (all unchecked by default to prevent accidental deletion). See Section 8 for details.

---

## 4. Per-Image Operations

For each image, perform the following in order. Every screen shows the image number and the file name (e.g., `Image 4 of 15`).

### 4.1 Entering the sieve class (sieve mode only)

When sieve mode is Yes, enter the sieve class (phi value) for each image. Enter the **fine-grained end** of the class (e.g., −1.0 for −1.5 to −1.0 phi). This becomes the `sieve_phi` column in the CSV.

The field is empty at first for every image, so that the value of the previous image is not used by mistake. Check the file name shown on the screen when you enter the value.

### 4.2 Scale calibration

Specify the length of the scale bar in the image to determine the px/mm correspondence.

```
┌────────────────────────────────────────────┐
│ Scale Calibration - <file name>             │
│ Check the image and select the reference   │
│ length of the scale bar:                   │
│ ○ 15 cm  ○ 12 cm  ○ 10 cm  ○ 5 cm           │
│ ○ 2 cm   ○ 1 cm   ○ Other                   │
│ ○ No particles in this image (skip analysis)│
│ Custom length in cm: [        ]            │
└────────────────────────────────────────────┘
```

- Either choose from the preset scale-bar lengths, or specify an arbitrary length with `Other` + Custom length (cm)
- After choosing the length, draw a line along the scale bar to confirm
- If you only want to redraw the line, you can retry without re-selecting the reference length

> The scale-bar length is specified in **cm**, but internally it is handled in the mm system (px/mm).

**Checking the calibration:** Drawing the line once per image is enough.

1. **First image after any change of magnification:** check that the **numbers on the scale** covered by the line match the reference length you chose. Long marks are not always 1 cm apart (some rulers have them every 5 mm)
2. **From the second image on:** the Confirm Calibration screen shows the difference from the px/mm of the previous image. If the magnification is the same but the difference is **over 1%**, choose "Redo" and draw the line again (1% is a guideline; a difference is normal when the magnification has changed)

> The calibration is used only for particle size in mm. **R is calculated in pixels, so a calibration error does not affect *R*.**

**Size warning (sieve mode only):** For each image, the median minor axis of the valid particles is divided by the sieve opening (2^(−φ) mm) and written to the Log as `Size check`. If this ratio is outside 0.85 to 1.25 × 2^(sieve interval) (0.85 to 1.77 for 1/2 phi), the warning `Check Scale and Sieve Class` appears.

| Option | Behavior |
|---|---|
| **Redo this image** | Redo this image (default) |
| **Keep - the values are correct** | Keep the result |

When an image is redone from the per-image review (Phase 2 in Section 6), the warning is for information only. To correct the image, choose B again on the next screen.

> This warning is meant to catch **large errors, such as choosing the wrong reference length**. It may not appear for small errors, so please also check the numbers on the scale and the sieve class yourself. The limits are practical values and have not been tested for 1 phi and 1/4 phi intervals.

### 4.3 Removing unwanted objects

Remove labels, scale bars, dust, and so on.

1. Enclose **one** object with the rectangle, polygon, or freehand tool. **Do not touch any particles**
2. Click OK to erase it (filled to match the background, so binarization is not adversely affected)
3. Options:
   - **Yes - proceed to binarization**: removal complete, proceed to binarization
   - **No - select another object**: continue removing another region
   - **Redo - undo last fill and reselect**: undo the last fill

The screens and the Log show the progress, for example `Image 3 of 18   (Sample: SampleA)`. When several samples are processed, the position of the sample is also shown, for example `Sample 2 of 4`.

> **Also erase dark areas at the edges of the photograph.** If an edge is dark because of uneven lighting, its border is detected as many small dots, and more images are flagged for re-photography. The area you erase can shift the threshold slightly and therefore change *R* slightly (by at most 0.011 in the 18 images we checked).
>
> **Do not click Cancel.** It terminates the macro.

### 4.4 Skipping "no particles" images (empty class)

If you choose **"No particles in this image (skip analysis)"** in the scale calibration dialog, that image is recorded as an "empty class with zero particles," and binarization and particle analysis are skipped. Use this for images that show only a label or scale bar and no particles (for example, when a sieve class had no particles in a sieve analysis).

---

## 5. Automated Processing (Binarization → Particle Detection → *R* Calculation)

After removing unwanted objects, the following run automatically:

1. **Automatic binarization** (the threshold is the midpoint between the Otsu level and the background gray level, followed by a 3 × 3 median filter; with "Opaque grains only", the Otsu level itself is used; see Section 7 of [08_Formulas.md](08_Formulas.md))
2. **Saving the binarized PNG** (`output_R_Scale/<sample>/`; white background, black particles)
3. **Particle detection** via Analyze Particles
4. **Calculation of *R* values and grain size, and CSV output**

> **Do not mix these results with earlier ones.** The binarization method was changed in December 2026, so *R* and size values differ slightly from those obtained with earlier versions, even for the same photograph. Before comparing samples, re-process all of them with the same version. Binarization with "Standard" in v2.1 is identical to that in v2.0.

---

## 6. Phase 1 / Phase 2 Dialogs (Reshoot / Review)

After a sample (folder) is analyzed, if there are problematic images, a two-phase dialog is displayed.

**Conditions that raise a flag:**
- **Reshoot (re-photography recommended):** `Major < 100 px` accounts for **10% or more** of the detected objects (possible insufficient zoom)
- **Review (needs checking):** no particles were detected (possible acquisition failure)

> **Expect many flagged images.** Small debris and background texture also count as detected objects, so an image can be flagged even when all of its large particles are valid. Look at the binarized PNG and the number of valid particles, and accept the image if there is no problem.

### Phase 1: Folder-level selection

The list of flagged images and statistics are displayed, and you choose one of the following at the folder level:

| Option | Behavior |
|---|---|
| **A. Review each image individually** | Proceed to Phase 2 |
| **B. Re-analyze the folder now** | Redo the same images, starting from calibration and object removal |
| **C. Stop here and re-photograph later** | **Defer all flagged images** (see "Deferred images" below) |

> The label of option B says "adjust threshold first," but the macro always sets the threshold automatically. Changing the threshold in the ImageJ settings does not affect the results.

### Phase 2: Per-image decision (when Option A is selected)

Review each flagged image one at a time and choose one of the following. `Flagged image 1 of 15` on the screen counts only the flagged images.

| Option | Behavior |
|---|---|
| **A. OK - Accept as-is** | Accept as is |
| **B. Re-analyze now** | Redo only this image, starting from calibration and object removal. You then see the new result and choose from A to D again |
| **C. Re-photograph later** | Defer this image |
| **D. Exit R_Scale** | Quit R_Scale (a confirmation is shown; this sample is not written to the Summary) |

### Deferred images (option C in Phase 1 or Phase 2)

When an image is deferred:

- Its **particle data (CSV rows) and binarized PNG are deleted immediately**. The original photograph is not deleted
- Its name is recorded in `output_R_Scale/<sample>/PENDING_REANALYSIS.txt`
- The results of images that were not deferred are kept
- The sample is not written to the Summary until it is complete

**To continue later:**

1. Put the new photograph in `input_R_Scale/<sample>/` under **the same file name** as the original (replace it). The original photograph is overwritten, so **keep a copy of it elsewhere first**
2. Run R_Scale. The sample is shown as `[PENDING re-analysis]` and is selected by the default option "New and pending"
3. Only the deferred images are processed, and their results are added to the existing ones

> If a deferred image is not found, it stays deferred. The Summary of a resumed sample covers the whole sample, including the images processed earlier. For samples started with v2.0, however, the detected and excluded counts do not include the exclusions of the images processed earlier (the number of valid particles covers the whole sample).

> In any case, `Reshoot_<sample>.txt` (a list of flagged images and the log) is output.

### Final review screen (Review Sample)

When all samples have been processed, a screen appears for each completed sample.

| Option | Behavior |
|---|---|
| **OK - no problem** | Keep the results (default) |
| **Re-process now** | **Delete all results** of this sample and redo it with the same images |
| **Re-shoot later** | **Delete all results** of this sample and add it to the re-photography list |

> If you choose either option other than "OK", **a confirmation screen appears before anything is deleted**. The default, "Go back (keep the results)", deletes nothing and returns to this screen. "Delete and continue" deletes the CSV, the binarized PNGs, and the Summary row of that sample (the original photographs are not deleted). To redo a sample while keeping its results, finish with "OK" and use the Keep mode (Section 8) in the next run. To re-photograph only some of the images, defer them (option C above) instead of using this screen.

---

## 7. Output Files

### Folder structure

```
output_R_Scale/
├── SampleA/                       <- binarized PNGs (per sample)
│   ├── image001.png
│   ├── image002.png
│   └── PENDING_REANALYSIS.txt     <- list of deferred images (when applicable; do not delete)
├── Particle_R_SampleA.csv         <- particle data (per sample)
├── Particle_R_Summary.csv         <- summary (cumulative across all runs)
├── Log_SampleA.txt                <- run log
├── Methods_SampleA.txt            <- record for the Methods section of a paper
├── Reshoot_SampleA.txt            <- list of flagged images (when applicable)
└── ReAnalysis_Required.txt        <- list of images to re-photograph (when applicable)
```

### Columns in Particle_R_<sample>.csv

Whether the `sieve_phi` column is present depends on the sieve mode.

| Column | Contents |
|---|---|
| FolderName | Sample folder name |
| FileName | Original image file name |
| ParticleID | Sequential particle number within the image (valid particles only) |
| **sieve_phi** | Sieve class (**only when sieve mode is Yes**) |
| Scale_pxPerMm | Scale (px/mm) |
| Area_px2 | Particle area (px²) |
| Perimeter_px | Perimeter (px) |
| Major_px | Major axis of the fitted ellipse (px) |
| Minor_px | Minor axis of the fitted ellipse (px) |
| D_arith_mm | Arithmetic mean diameter (mm) |
| D_geo_mm | Geometric mean diameter (mm) |
| D_Feret_min_mm | Minimum Feret diameter (mm) |
| D_Feret_max_mm | Maximum Feret diameter (mm) |
| Circ_I | Circularity |
| AR_I | Aspect ratio |
| R | Roundness parameter *R* |

### Methods_<sample>.txt (record for the Methods section of a paper)

For each sample, the settings actually used and the resulting counts are saved in a text file.

| Part | Contents |
|---|---|
| [Record] | Versions of R_Toolkit and ImageJ, grain type, threshold, scale, sieve interval, number of images, and numbers of detected, excluded, and valid particles |
| [Images] | Threshold and particle counts, sieve class, and scale of each image |
| [Draft text] | English draft for the Methods section. Replace the parts in square brackets, such as `[camera]` |
| [References] | References to cite |

While deferred images remain, the record is marked `INCOMPLETE`. Always check the draft, and set *R* in italics, before you use it.

### Columns in Particle_R_Summary.csv

| Column | Contents |
|---|---|
| FolderName | Sample folder name (including version suffix) |
| TotalDetected | Total number of detected particles |
| TotalValid | Number of valid particles |
| ExcludedMajor | Number excluded for Major < 100 px |
| ExcludedAR | Number excluded for AR > 10 |
| RunTimestamp | Analysis completion timestamp (yyyy/mm/dd hh:mm) |
| Scale_repr | Representative scale value |

This file is **appended** across runs. Analyzing the same sample multiple times adds new rows.

---

## 8. Re-analysis and Version Management

### Keep mode (version management)

Output is saved as a new version while retaining previous results.

```
SampleA        <- first run
SampleA_v2     <- second run
SampleA_v3     <- third run
```

Versions are managed from `_v2` through `_v50`. A new row per version is appended to the Summary CSV, distinguishable by RunTimestamp.

### Delete mode (delete and re-analyze)

The specified version(s) are deleted before re-analysis. All checkboxes in the deletion dialog are unchecked by default, minimizing the risk of accidental deletion.

> Rows in the Summary CSV are not deleted (they are retained as a record of analysis history).

---

## 9. Handoff to R_Stat

When all samples complete normally (in sieve mode), a copy guide for R_Stat is displayed.

```
Copy the Particle_R_*.csv files produced in
output_R_Scale/ into input_R_Stat/
```

For the R_Scale path, you also need to place **`Sieve_Analysis.csv` in `input_R_Stat/`** (see [04_R_Stat.md](04_R_Stat.md)). After copying, run R_Stat.R.

---

## 10. Particle Exclusion Criteria

Particles meeting the following conditions are excluded from calculation and counted in the Summary CSV.

| Condition | Reason |
|---|---|
| Major < 100 px | Pixelation error is too large for reliable shape measurement; small scratches and fine particles in the background are also excluded automatically |
| AR > 10 | Too elongated to be meaningful as a roundness indicator |

> **Recommendation:** Set the magnification and resolution so that the major axis of a particle image is at least **100 px**.

### Relationship between exclusion and the reshoot flag

The two exclusion criteria **contribute differently to the reshoot (re-photography recommended) flag**.

- **Major < 100 px** (a resolution problem): caused by insufficient zoom during photography, so it **can be improved by re-photographing**. Therefore, when this exclusion rate reaches 10%, a reshoot flag is raised (Section 6).
- **AR > 10** (a shape problem): caused by the particle itself being elongated, so it **does not change with re-photographing**. Therefore, the count is recorded in the log but is not used to decide the reshoot flag.

---

## 11. Notes and Limitations

- **Commas cannot be used** in folder or file names (the CSV will be corrupted)
- `..`, `/`, `\`, and `|` cannot be used in folder names
- Up to **100** sample folders are supported within a single `input_R_Scale` by default (you can increase this by changing `maxSamples` in the code; this is not a physical limit, but a value set for operational safety)
- Re-analysis versions are managed per sample from `_v2` through `_v50`
- Scale calibration is not possible for images without a scale bar
- See [08_Formulas.md](08_Formulas.md) for detailed formulas and coefficients

---

*Next step: For statistical processing after analysis, go to [04_R_Stat.md](04_R_Stat.md).*
