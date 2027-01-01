# Frequently Asked Questions (FAQ)

*[日本語版はこちら / Japanese version here](09_FAQ_ja.md)*
*[← Back to the overall guide](00_README.md)*

A Q&A collection to consult when you are stuck. See the individual manuals for details on each script.

---

## Installation and Environment

**Q. The R script stops with an error like "lib/R_Utils.R not found."**  
A. Check that you are running the R script with **Source**. With select-all execution via Ctrl+A → Ctrl+Enter, the script's own file location may not be obtained, and it may fail to load the shared functions in `lib/R_Utils.R`. Use the **Source button (Ctrl+Shift+S)** in RStudio (see [01_Getting_Started.md](01_Getting_Started.md)).

**Q. The folder-selection dialog does not appear in the R script.**  
A. The R scripts use `rstudioapi`, so they **assume execution within RStudio**. They have not been verified with R alone or with other IDEs. Also check that `rstudioapi` is installed (`install.packages("rstudioapi")`).

**Q. I get a `ggplot2`-related error in R_Graph.R.**  
A. `ggplot2` may not be installed. Run `install.packages("ggplot2")`.

**Q. The error "could not match input" appears when I open a macro.**  
A. This is a problem in the syntax coloring of the Fiji editor, not in the macro. Close the editor, choose **Plugins > Macros > Run...** from the menu, and select the macro.

---

## Preparing Folders and Files

**Q. I get an error "The selected folder is not named input_R_Scale."**  
A. Check the name of the folder you selected. The ImageJ macro assumes a folder named `input_R_Scale` (or `input_R_Eye`). If the spelling differs, rename the folder.

**Q. My sample folder is not recognized.**  
A. Check that the folder name does not contain a comma (,), pipe (|), `..`, `/`, or `\`. Folders containing these characters are skipped.

**Q. Which should I use, R_Scale or R_Eye?**  
A. Use **R_Scale** for samples with a range of grain sizes (you want the grain-size distribution), and **R_Eye** for samples with uniform grain size (such as industrial products). If you need grain size in mm, use R_Scale. See "Choosing a Path" in [00_README.md](00_README.md) for details.

---

## Particle Detection

**Q. No particles are detected at all.**  
A. Open the saved binarized PNG (e.g., `output_R_Scale/<sample>/`) and check that the image was converted to black and white correctly. Also check that you did not accidentally fill particles during the unwanted-object removal step. The photograph must also have a bright background and dark particles.

**Q. Many particles are excluded.**  
A. Check the `ExcludedMajor` column in the Summary CSV. If many particles are excluded for `Major < 100 px`, consider increasing the magnification or using a higher-resolution scanner. A good target is a major axis of at least 100 px for a particle image.

**Q. A reshoot flag was raised. What should I do?**  
A. An image is flagged when `Major < 100 px` accounts for 10% or more of the detected objects. The zoom may be insufficient, but small debris also counts as detected, so images without any problem are flagged as well. Look at the binarized PNG and the number of valid particles, and accept the image if there is no problem. Choosing "re-photograph later" deletes the results of that image. See "Section 6. Phase 1 / Phase 2 Dialogs" in [02_R_Scale.md](02_R_Scale.md) for details.

**Q. Particles are not detected in images with a gray background.**  
A. The background gray level is taken from the range 128 to 255 (0 = black, 255 = white). A gray background in this range can be used, but photographs with a darker background cannot be measured. If particles are still not detected, review the contrast during photography (transmitted-light photography is recommended).

**Q. Which setting should I choose on the "Grain Type" screen?**  
A. If in doubt, choose "Standard." It is suitable for opaque particles as well. Choose "Opaque grains only" only when the background is uneven, as with a cloudy sky, and its dark parts are detected as particles. Do not use it for photographs that include translucent particles (see Section 7 of [08_Formulas.md](08_Formulas.md)).

**Q. The background of the binarized PNG is black or gray.**  
A. In versions before December 2026, a PNG could be saved with black and white reversed or with a gray background, depending on the ImageJ settings and other factors. The CSV values are not affected. In the current version, the background is always white and the particles are black.

**Q. *R* differs from the results of an earlier version.**  
A. The binarization method was changed in December 2026 so that the outlines of translucent particles are not cut away. The definition of *R* has not changed. Do not mix old and new results; re-process all samples you want to compare with the same version (see Section 7 of [08_Formulas.md](08_Formulas.md)).

**Q. The warning "Check Scale and Sieve Class" appeared.**  
A. The particle size does not match the sieve class. Check how you counted the marks on the scale bar (for example, marks every 5 mm counted as 1 cm) and whether the phi value you entered matches the label. If there is an error, choose "Redo this image." If the values are correct, choose "Keep" (see Section 4.2 of [02_R_Scale.md](02_R_Scale.md)).

**Q. How can I check that the calibration is correct?**  
A. On the first image after any change of magnification, check that the numbers on the scale covered by the line match the reference length you chose. From the second image on, the confirmation screen shows the difference from the previous image; if it is over 1% at the same magnification, draw the line again. A calibration error affects particle size in mm but not *R*.

---

## Statistics (R_Stat.R)

**Q. It stops with "Sieve_Analysis.csv not found."**  
A. For the R_Scale path, you must place `Sieve_Analysis.csv` in `input_R_Stat/`. See Section 2.3 of [04_R_Stat.md](04_R_Stat.md) for the format (three required columns: SampleName, sieve_phi, wt_percent). It is not needed for the R_Eye path.

**Q. It stops with a sample name mismatch.**  
A. It stops if a sample in `Particle_R_*.csv` is not found in `Sieve_Analysis.csv`. Cross-check the sample names. Note that the `SampleName` used for matching is the `FolderName` with the re-analysis version suffix (e.g., `_v2`) removed (e.g., `SampleA_v2` → `SampleA`).

**Q. I get an error like "Both R_Scale and R_Eye outputs found."**  
A. A single run cannot mix the R_Scale path and the R_Eye path. Check that files from both paths are not mixed in `input_R_Stat/` (or `output_R_Stat/`), and keep only one path.

**Q. R_mean and R_mean_bin have different values. Which should I use?**  
A. `R_mean` (particle version) is a continuous value computed directly from individual particle values and does not depend on bin width; this is recommended for papers and inter-sample comparison. `R_mean_bin` is based on histogram bin midpoints and matches the vertical lines in R_Graph.R's figures, but contains discretization error due to bin width.

**Q. There are two kinds of median *R*. Which should I use?**  
A. The median and quartiles with `_bin` are lower than the particle-based values by about half the bin width (about 0.0125 for 0.025). Use the `_bin` values when comparing with the 2016 paper and the particle-based values when you need a value close to the actual median, and state which one you used (see Section 5 of [04_R_Stat.md](04_R_Stat.md)). Note that the binarization also differs (thresholds were set manually in the paper), so a difference may remain even with the `_bin` values (see Section 7 of [08_Formulas.md](08_Formulas.md)).

**Q. The median differs slightly from the value of `MEDIAN` in Excel.**  
A. The method is different; this is not an error. R_Toolkit interpolates the value at which the cumulative percentage reaches 50% (see Section 5 of [04_R_Stat.md](04_R_Stat.md)).

**Q. It stops with "Two or more CSV files were found for the same sample."**  
A. `input_R_Stat/` contains both the original and a re-analyzed version (such as `_v2`) of the same sample, or copies of the same file. The script stops so that the particles are not counted twice. Of the files listed in the error, keep only the version you want to use, then run the script again.

---

## Plotting (R_Graph.R)

**Q. R_Graph.R does not generate figures.**  
A. Check that you ran R_Stat.R first and that statistics files exist in `output_R_Stat/`. R_Graph.R reads this folder as its input.

**Q. Which folder should I select in R_Graph.R?**  
A. Select the **`output_R_Stat` folder** (not `input`). R_Graph.R reads R_Stat.R's output directly.

**Q. Should I use PNG or PDF?**  
A. PNG (300 dpi) is for printing and slides; PDF is a vector format for papers and enlargement. Use them according to your purpose.

---

## Re-analysis and Version Management

**Q. The Summary CSV has multiple rows with the same sample name.**  
A. This is the record of analyzing the same sample multiple times (Keep mode, or re-analysis after deletion). Use the `RunTimestamp` column to distinguish runs.

**Q. I want to redo an analysis without deleting past results.**  
A. In re-analysis mode, choose "Keep previous results" to output a new version (`_v2`, `_v3`, …) while retaining past results. Versions are managed up to `_v50`.

**Q. I want to process only the images I re-photographed.**  
A. Images for which you chose "C. Re-photograph later" are deferred. Put the new photographs in the input folder under **the same file names** as the originals and run the macro again. The original photographs are overwritten, so keep copies of them elsewhere first. The sample is shown as `[PENDING re-analysis]`, and only the deferred images are processed (see Section 6 of [02_R_Scale.md](02_R_Scale.md)).

---

## Other

**Q. What should I write in the Methods section of a paper?**  
A. The settings used and an English draft are saved in `Methods_<sample>.txt` and `Methods_R_Stat.txt`. Use them as the basis of your text (see [10_Citation_License.md](10_Citation_License.md)).

**Q. The output CSV has garbled text or shifted columns.**  
A. Check that folder names and file names do not contain commas (,). A comma is the CSV delimiter, so it breaks the column structure.

**Q. I also want grain size in mm.**  
A. Use the R_Scale path. It performs scale calibration and outputs the arithmetic mean diameter, geometric mean diameter, and minimum/maximum Feret diameter in mm. The R_Eye path does not output grain size.

---

*For problems not solved here, please open an Issue on GitHub (see [10_Citation_License.md](10_Citation_License.md)).*
