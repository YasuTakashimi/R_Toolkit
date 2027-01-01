# R_Eye.ijm Manual

*[日本語版はこちら / Japanese version here](03_R_Eye_ja.md)*
*[← Back to the overall guide](00_README.md)*

R_Eye.ijm is a simplified ImageJ macro that measures only the roundness parameter *R*, without scale calibration. It is suited to samples with uniform grain size.

---

## 1. What is R_Eye?

R_Eye.ijm measures the roundness parameter *R* (Takashimizu & Iiyoshi, 2016) from particle images. It does not perform scale calibration (px/mm) and **outputs only *R* and shape quantities, in px units**.

### When to use R_Eye

R_Eye is suited to **samples with little variation in grain size** — for example, industrial products, or deposits that are well sorted by a transport process. It computes only unweighted *R* statistics and does not perform grain-size analysis.

For samples with a wide grain-size range, perform sieve analysis and use [R_Scale.ijm](02_R_Scale.md). R_Scale weights *R* by the grain-size distribution and outputs full grain-size statistics.

### Difference from R_Scale

| | R_Eye | R_Scale |
|---|---|---|
| Scale calibration (px/mm) | No | Yes |
| Grain size in mm | Not output | Output |
| Sieve analysis | None | Selectable on/off |
| Statistical weighting | Unweighted | Weighted by sieve class |
| Output units | px only | px + mm |

If you need grain size in mm, or want to perform scale calibration, use [R_Scale.ijm](02_R_Scale.md).

---

## 2. Preparation

### Folder structure

```
Any project folder/
└── input_R_Eye/            <- this name is fixed
    ├── SampleA/            <- sample folder (any name)
    │   ├── image001.jpg
    │   └── image002.jpg
    └── SampleB/
        └── image001.jpg
```

- The name `input_R_Eye` cannot be changed
- **Commas (,) and pipes (|) cannot be used** in sample folder names or file names
- `..`, `/`, and `\` cannot be used in sample folder names
- Supported formats: JPG, JPEG, TIF, TIFF, BMP, PNG
- `output_R_Eye` is auto-generated at run time (same directory as `input_R_Eye`)

See [01_Getting_Started.md](01_Getting_Started.md) for photography recommendations (transmitted-light photography).

---

## 3. Launch and Basic Flow

### 3.1 Launch

1. Launch Fiji
2. Choose **Plugins > Macros > Run...** from the menu
3. Select and open `R_Eye.ijm`; it starts immediately
4. Click "OK" on the splash screen (author, citation information, and usage guidance)

> You can also drag and drop the macro and run it from the Script Editor, but the error "could not match input" may appear. This is a problem in the Fiji editor, not in the macro (see [09_FAQ.md](09_FAQ.md)).

> R_Eye does not have a sieve analysis mode selection like R_Scale. After launching, it proceeds directly to folder selection.

### 3.2 Selecting the input_R_Eye folder

Select the `input_R_Eye` folder. **An error occurs if the folder is not named `input_R_Eye`.**

### 3.3 Sample selection

Select the samples to analyze.

| Option | Behavior |
|---|---|
| **New and pending** | Samples not yet analyzed and samples with deferred images (default) |
| **All** | All samples |
| **Individual** | Select individually via checkboxes |

`[new]` indicates a first-time analysis, `[previous run found]` a previously analyzed sample, and `[PENDING re-analysis]` a sample with images still deferred for re-photography (see Section 6).

### 3.4 Grain type

Choose how the binarization threshold is determined. **If in doubt, choose "Standard" (default).**

| Option | Photographs |
|---|---|
| **Standard** | Most photographs, including those of opaque particles. Default |
| **Opaque grains only** | Photographs with an uneven background, such as a cloudy sky, in which dark parts of the background are detected as particles. Use it **only for opaque particles** |

If you choose "Opaque grains only" for photographs that include translucent particles (such as quartz), their bright rims can be classified as background, and *R* can be underestimated. **Use the same setting for all samples that you compare.** A sample with deferred images keeps the setting it was started with, whatever you choose here. See Section 7 of [08_Formulas.md](08_Formulas.md) for details.

### 3.5 Re-analysis mode

Displayed when previously analyzed samples are included in the selection. Choose between Keep (version management) and Delete (delete and re-analyze). The behavior is the same as R_Scale (see Section 8).

---

## 4. Per-Image Operations

In R_Eye, there is no scale calibration or sieve class entry. The only per-image operation is removing unwanted objects.

### 4.1 Removing unwanted objects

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

---

## 5. Automated Processing (Binarization → Particle Detection → *R* Calculation)

After removing unwanted objects, the following run automatically:

1. **Automatic binarization** (the threshold is the midpoint between the Otsu level and the background gray level, followed by a 3 × 3 median filter; with "Opaque grains only", the Otsu level itself is used; see Section 7 of [08_Formulas.md](08_Formulas.md))
2. **Saving the binarized PNG** (`output_R_Eye/<sample>/`; white background, black particles)
3. **Particle detection** via Analyze Particles
4. **Calculation of *R* values and CSV output**

> **Do not mix these results with earlier ones.** The binarization method was changed in December 2026, so *R* and size values differ slightly from those obtained with earlier versions, even for the same photograph. Before comparing samples, re-process all of them with the same version. Binarization with "Standard" in v2.1 is identical to that in v2.0.

The *R* value formula is the same as R_Scale (see [08_Formulas.md](08_Formulas.md)). Because there is no scale calibration, grain size in mm is not calculated.

---

## 6. Phase 1 / Phase 2 Dialogs (Reshoot / Review)

After a sample is analyzed, if there are problematic images, a two-phase dialog (folder-level selection → per-image decision) is displayed. **The mechanism is the same as R_Scale** (because there is no calibration, redoing starts from object removal). See "Section 6. Phase 1 / Phase 2 Dialogs" in [02_R_Scale.md](02_R_Scale.md) for details.

The key points, restated:

- **Flag conditions:** Reshoot (Major < 100 px accounts for 10% or more of the detected objects) / Review (no particles detected). Small debris also counts as detected, so expect many flagged images
- **Phase 1:** Choose at the folder level: A. review individually / B. re-analyze now / C. re-photograph later
- **Phase 2:** Choose per image: A. accept as-is / B. re-analyze now / C. re-photograph later / D. exit R_Eye
- **On either screen, option C deletes the particle data and binarized PNG of the images concerned and defers them.** Put the new photograph in `input_R_Eye/<sample>/` under **the same file name** as the original and run R_Eye again. The original photograph is overwritten, so keep a copy of it elsewhere first. The sample is shown as `[PENDING re-analysis]`

> R_Eye does not have the final review screen (Review Sample) of R_Scale.

---

## 7. Output Files

### Folder structure

```
output_R_Eye/
├── SampleA/                       <- binarized PNGs (per sample)
│   ├── image001.png
│   ├── image002.png
│   └── PENDING_REANALYSIS.txt     <- list of deferred images (when applicable; do not delete)
├── Particle_R_SampleA.csv         <- particle data (per sample)
├── Particle_R_Summary.csv         <- summary (cumulative across all runs)
├── Log_SampleA.txt                <- run log
├── Methods_SampleA.txt            <- record for the Methods section of a paper
└── Reshoot_SampleA.txt            <- list of flagged images (when applicable)
```

### Columns in Particle_R_<sample>.csv (10 columns)

Because R_Eye does not perform scale calibration or sieve analysis, there are only 10 columns (no `sieve_phi`, `Scale_pxPerMm`, or grain size in mm).

| Column | Contents |
|---|---|
| FolderName | Sample folder name |
| FileName | Original image file name |
| ParticleID | Sequential particle number within the image (valid particles only) |
| Area_px2 | Particle area (px²) |
| Perimeter_px | Perimeter (px) |
| Major_px | Major axis of the fitted ellipse (px) |
| Minor_px | Minor axis of the fitted ellipse (px) |
| Circ_I | Circularity |
| AR_I | Aspect ratio |
| R | Roundness parameter *R* |

### Methods_<sample>.txt (record for the Methods section of a paper)

For each sample, the settings actually used and the resulting counts are saved in a text file.

| Part | Contents |
|---|---|
| [Record] | Versions of R_Toolkit and ImageJ, grain type, threshold, number of images, and numbers of detected, excluded, and valid particles |
| [Images] | Threshold and particle counts of each image |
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

Unlike the R_Scale Summary, there is no `Scale_repr` (representative scale) column.

---

## 8. Re-analysis and Version Management

There is a Keep mode that retains previous results (`_v2` through `_v50`) and a Delete mode that deletes specified versions. **The behavior is the same as R_Scale.** See "Section 8. Re-analysis and Version Management" in [02_R_Scale.md](02_R_Scale.md) for details.

---

## 9. After Output (Handoff to R_Stat)

**Copy the `Particle_R_*.csv` files** produced in `output_R_Eye/` **into `input_R_Stat/`** and run R_Stat.R.

> **Difference from R_Scale:** For the R_Eye path, **`Sieve_Analysis.csv` is not needed** (because no sieve analysis is performed). You can run R_Stat.R simply by copying the `Particle_R_*.csv` files.

R_Stat.R looks at the CSV columns and automatically detects the R_Eye path (unweighted statistics). See [04_R_Stat.md](04_R_Stat.md) for details.

---

## 10. Particle Exclusion Criteria

Particles meeting the following conditions are excluded from calculation and counted in the Summary CSV. **The criteria are the same as R_Scale.**

| Condition | Reason |
|---|---|
| Major < 100 px | Pixelation error is too large for reliable shape measurement |
| AR > 10 | Too elongated to be meaningful as a roundness indicator |

Major < 100 is used to decide the reshoot flag because it can be improved by re-photographing, while AR > 10 is a shape problem and is only recorded (see "Section 10. Particle Exclusion Criteria" in [02_R_Scale.md](02_R_Scale.md)).

> **Recommendation:** Set the magnification and resolution so that the major axis of a particle image is at least **100 px**.

---

## 11. Notes and Limitations

- **Commas and pipes cannot be used** in folder or file names (the CSV will be corrupted)
- `..`, `/`, and `\` cannot be used in folder names
- Up to **100** sample folders are supported within a single `input_R_Eye` by default (configurable via `maxSamples` in the code)
- Re-analysis versions are managed per sample from `_v2` through `_v50`
- Because R_Eye does not perform scale calibration, it does not output grain size in mm (use R_Scale if needed)
- See [08_Formulas.md](08_Formulas.md) for detailed formulas and coefficients

---

*Next step: For statistical processing after analysis, go to [04_R_Stat.md](04_R_Stat.md).*
