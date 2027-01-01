// ============================================================
// R_Scale.ijm
// ------------------------------------------------------------
// Description:
//   Semi-automated macro for particle silhouette extraction,
//   diameter measurement, and roundness index R calculation.
//
// Author  : TAKASHIMIZU, Yasuhiro
//           Faculty of Education, Niigata University, Japan
//
// Copyright (c) 2026 TAKASHIMIZU, Yasuhiro, Niigata University.
// Released under the MIT License.
//
// If you use this macro in published work, please cite:
//   Takashimizu, Y. & Iiyoshi, M. (2016).
//   "New parameter of roundness *R*: circularity corrected
//    by aspect ratio."
//   Progress in Earth and Planetary Science, 3, 2, pp. 1-16.
//   DOI: 10.1186/s40645-015-0078-x
//   URL: https://doi.org/10.1186/s40645-015-0078-x
//
// Developed with AI coding assistance (Claude, Anthropic).
// Scientific design and adoption of methods by the author; AI also assisted with verification.
//
// Software : Fiji (ImageJ 2.x), Java 21
// Version  : 2.1
// ------------------------------------------------------------
// Version Control Note
//   2027-01-01 (version 2.1: grain type, record for the Methods section):
//     1. Grain type. The new screen "Grain Type" selects the threshold used
//        by binarizeGrains(). "Standard" is the v2.0 threshold, unchanged.
//        "Opaque grains only" uses the Otsu level, so that dark parts of an
//        uneven background (such as clouds) are not detected as grains.
//     2. Methods_<sample>.txt. The settings and the counts of every image are
//        saved with the results, followed by a draft text for the Methods
//        section of a paper.
//     3. A pending sample always keeps the grain type it was started with.
//     4. Every per-image screen shows "Image 4 of 15" and the file name.
//     5. Particle_R_Summary.csv: the detected and excluded counts of a sample
//        that is resumed now include the images accepted in earlier runs.
//     6. The sieve_phi field is empty for every image, so that the value of the
//        previous image cannot be accepted by mistake.
//     With "Standard", measurements are identical to v2.0.
//   2026-12-30 (calibration compared with the previous image):
//     The Confirm Calibration screen now also shows the px/mm of the
//     previous image and the difference in percent, so a wrong line is
//     noticed without drawing it twice. Display only: nothing is decided
//     automatically, and measurements are unchanged.
//   2026-12-30 (confirmation before deleting a sample's results):
//     On the Review Sample screen, "Re-process now" and "Re-shoot later"
//     deleted all results of the sample at once. A confirmation screen now
//     comes first; its default, "Go back", keeps the results.
//   2026-12-29 (review screen wording):
//     "Image 1 of 15" on the Image Review screen now reads "Flagged image
//     1 of 15": it counts only the images that need a review, whereas
//     "Image 1 of 18" on the other screens counts all images of the sample.
//   2026-12-29 (size check against the sieve class):
//     A misread scale bar or a wrong sieve_phi was not noticed, because there
//     is no reference value for px/mm. In sieve mode, the median grain width
//     is now compared with the sieve opening after each image. If the ratio
//     is outside the expected range, a warning is shown and the image can be
//     redone. Results are unchanged unless the user chooses to redo.
//   2026-12-29 (PNG masks always white background):
//     With "Black background" (Process > Binary > Options) off, a mask is
//     shown with reversed colors, and a PNG could now and then be saved that
//     way. PNGs are now written by saveMask() from a copy that is never shown
//     on screen: background white (255), grains black (0), whatever the
//     setting is. Measurements were never affected.
//   2026-12-29 (screen wording, progress display):
//     The object-removal screen said "fill with white", but removed areas are
//     filled to match the background; the text now says so, and it is defined
//     once in removalMessage(). "Paper" was replaced by "background" in the
//     Log, comments, and variable names, because grains may also be placed
//     directly on a table or on transparent film. The per-image screens and
//     the Log now show the progress, e.g. "Image 3 of 18". Measurements are
//     unchanged. Requirement: bright background, dark grains.
//   2026-12-29 (Phase 1 option C):
//     "C. Stop here - re-photograph later" now really defers the flagged
//     images. Previously no PENDING_REANALYSIS.txt was written, so the
//     sample appeared as [previous run found] in the next session and was
//     not selected by default. C now does the same as choosing "C" for
//     every flagged image in Phase 2: their CSV rows and PNGs are removed,
//     their names are written to the marker, and images that were not
//     flagged are kept. Both options use one function, deferImages().
//   2026-12-29 (translucent grains):
//     Binarization changed from plain Otsu to the midpoint between the
//     Otsu level and the background gray, then a 3 x 3 median filter.
//     Root cause: the bright rims of translucent grains were classified as
//     background, which made the outline jagged and R too low. The step is now
//     one function, binarizeGrains(), called from all three paths
//     (Block 6, Block 4P [P4], Phase 2 [3]). The definition of R is
//     unchanged, but R and size values differ from earlier results;
//     re-process old samples before comparing them with new ones.
//     Also fixed: some PNG masks were saved with a gray (77) instead of
//     a white (255) background. Measurements were never affected.
//   2026-06-04:
//     Added an "empty sieve class" path. When a sieve class is
//     intentionally empty (no grains retained), the photographed
//     image contains only the label and scale bar. Previously the
//     white-filled label/scale regions became the brightest cluster
//     in the (otherwise medium-gray) image, so the Otsu threshold
//     latched onto them and the interior label rectangle was counted
//     as a spurious particle (the edge-touching scale strip was
//     dropped by the "exclude" option). Because at least one particle
//     was then detected, the Detected==0 review guard never fired and
//     the empty class silently received a fake grain.
//
//     Fix: the per-image "Reference length" dialog now offers an extra
//     option, "No particles in this image (skip analysis)". Choosing it
//     (with the custom-length field left blank) and confirming records
//     the image with zero particles and skips object removal,
//     binarization, PNG saving, and Analyze Particles entirely, so the
//     fill-as-foreground path is never entered. Zero particle rows are
//     written; R_Stat.R detects the empty class from the absence of
//     particle data (phi_with_particles), which is the intended signal.
//     The empty declaration is kept distinct from the Detected==0
//     review flag, so genuine binarization/folder failures are still
//     caught. Applied consistently to all three analysis paths:
//     the main flow (Block 4), the partial re-analysis path (Block 4P),
//     and the Phase 2 single-image re-analysis (Block 8.2 Option B).
//     The empty option is never stored as the carried-over reference
//     length default, so subsequent images still default to the last
//     real length.
//
//   2026-06-04 (fill color, method A):
//     Object-removal fill color changed from pure white (255) to the
//     paper background gray. Root cause: on images whose paper is
//     medium-gray (measured here: mean ~184, max ~211, NOT blown-out
//     white), filling the cleared label/scale regions with 255 created
//     an artificial bright cluster that pulled the global Otsu threshold
//     up to ~211. The dark grains then fell on the same (dark) side as
//     the paper and disappeared from the mask -- an image with 5 grains
//     yielded 0 detected particles. Fix: just before the first fill,
//     the image is converted to 8-bit and the paper gray is measured as
//     the most frequent value among bright pixels (value >= 128) via
//     getHistogram (dark grains and ink are thereby excluded). The
//     cleared regions are filled with that gray, so they become
//     indistinguishable from the background and no longer distort Otsu.
//     With this image the threshold settles near ~99 and all 5 grains
//     are recovered (verified). The 8-bit conversion is moved ahead of
//     object removal so the histogram measurement and the fill share the
//     same 8-bit data; the later 8-bit step is already guarded by
//     bitDepth() and becomes a no-op. Applied to all three paths
//     (Block 5, Block 4P [P3], Phase 2 [2]). Note: this is the same
//     white-fill cluster behind the empty-class false particle above, so
//     the two fixes are complementary -- declared-empty images skip the
//     fill entirely, while analyzed images now fill with the paper gray.
// ============================================================

// ---- Global variables (can be changed inside functions) ----
// opaqueGrains   : 0 = standard threshold (translucent grains may be included)
//                  1 = Otsu threshold     (opaque grains only)
// imageRecords   : one line per image of the current sample; written to
//                  Methods_<sample>.txt (see recordImage)
// lastCut, lastOtsu, lastBackground : gray levels used for the latest image
var toolName       = "R_Scale";
var toolVersion    = "2.1";
var opaqueGrains   = 0;
var imageRecords   = "";
var lastCut        = 0;
var lastOtsu       = 0;
var lastBackground = 0;


// ========== Block 0: Splash screen ==========

Dialog.create("R_Scale");
Dialog.addMessage("R_Scale - Roundness Analysis Tool\n" +
    "TAKASHIMIZU, Yasuhiro, Niigata University (2026)");
Dialog.addMessage("We appreciate your use of this tool.");
Dialog.addMessage("If you use this tool in published work, please cite:\n" +
    "  Takashimizu & Iiyoshi (2016)\n" +
    "  Progress in Earth and Planetary Science, 3, 2\n" +
    "  DOI: 10.1186/s40645-015-0078-x");
Dialog.show();


// ========== Block 1.0: Sieve analysis mode selection ==========
// Run once at session start.

Dialog.create("Sieve Analysis Mode");
Dialog.addMessage(
    "Is this R_Scale session for particles collected\n" +
    "by sieve analysis?");
Dialog.addRadioButtonGroup("",
    newArray("Yes (sieved sample)", "No (unsieved/raw sample)"),
    2, 1, "Yes (sieved sample)");
Dialog.show();

sieveModeLabel = Dialog.getRadioButton();
if (sieveModeLabel == "Yes (sieved sample)") {
    sieveMode = 1;
} else {
    sieveMode = 0;
}

sieveInterval = 1.0;  // unit: phi; overwritten below if sieveMode == 1

if (sieveMode == 1) {
    Dialog.create("Sieve Interval");
    Dialog.addMessage("Select the sieve interval used:");
    Dialog.addRadioButtonGroup("",
        newArray("1 phi", "1/2 phi", "1/4 phi"),
        3, 1, "1/2 phi");
    Dialog.show();
    sieveIntervalLabel = Dialog.getRadioButton();
    if (sieveIntervalLabel == "1 phi") {
        sieveInterval = 1.0;
    } else if (sieveIntervalLabel == "1/2 phi") {
        sieveInterval = 0.5;
    } else {
        sieveInterval = 0.25;
    }
}


// ========== Block 1: Initialization ==========

// User-tunable thresholds.
// reshootThreshold: per-image exclusion rate (%) above which the image is
//   flagged as a candidate for re-photography. Exclusion is counted ONLY for
//   the major < 100 px criterion (resolution-related), not AR > 10 (shape).
//   High major<100 rate means the lens was not zoomed in enough.
//   Statistical reasoning: at p=3% true defect rate, n=50 images,
//   P(observed rate > 10%) is about 5%, balancing sensitivity vs false alarms.
reshootThreshold = 10;

// maxFilesInDialog: maximum number of flagged files shown inline in the
// Phase 1 dialog. Files beyond this limit are summarised as
// "... and N more -- see Log window" to keep the dialog from growing
// taller than the screen. The full list is always saved to
// Reshoot_<folder>.txt and is also visible in the Fiji Log window,
// which is brought to the front before the Phase 1 dialog appears.
maxFilesInDialog = 3;

// Block 1.1: Select and validate input_R_Scale folder
inputDir = getDirectory("Select the 'input_R_Scale' folder");

// Extract the native path separator from inputDir (last character).
// getDirectory() returns paths ending with the OS-native separator:
//   Windows -> "\"  /  macOS/Linux -> "/"
// Using this separator consistently prevents mixed-slash path issues on Windows,
// where File.makeDirectory() can fail silently on paths like "C:\foo/bar".
nativeSep = substring(inputDir, lengthOf(inputDir) - 1);

inputDirTrimmed = substring(inputDir, 0, lengthOf(inputDir) - 1);
lastSlash = lastIndexOf(inputDirTrimmed, "/");
if (lastSlash == -1) lastSlash = lastIndexOf(inputDirTrimmed, "\\");
inputFolderName = substring(inputDirTrimmed, lastSlash + 1);
parentDir       = substring(inputDirTrimmed, 0, lastSlash + 1);

if (inputFolderName != "input_R_Scale") {
    exit("Error: The selected folder must be named 'input_R_Scale'.\n" +
         "Selected: '" + inputFolderName + "'\n\n" +
         "Please re-run the macro and select the correct folder.");
}
print("input_R_Scale : " + inputDir);

// Block 1.2: Create output_R_Scale (sibling of input_R_Scale)
outputDir = parentDir + "output_R_Scale" + nativeSep;
if (!File.isDirectory(outputDir)) {
    File.makeDirectory(outputDir);
    print("Created output folder: " + outputDir);
} else {
    print("Using existing output folder: " + outputDir);
}

// Block 1.3: Scan input_R_Scale for sample subfolders
// sampleHasPrev: 0 = new (no previous output), 1 = previous run found
//
// Wrapped in a retry loop: if no sample subfolders are found, the user can
// add subfolders manually to input_R_Scale and click Retry, instead of having
// to restart the macro from scratch.
maxSamples    = 100;
sampleNames   = newArray(maxSamples);
sampleHasPrev = newArray(maxSamples);
// samplePending[i] == 1 when sample i has a PENDING_REANALYSIS.txt marker,
// i.e. some images were deferred (Re-shoot later) and await re-analysis.
samplePending = newArray(maxSamples);

samplesFoundOK = 0;
while (samplesFoundOK == 0) {
    // Reset counters before each scan attempt.
    nSamples = 0;

    allEntries = getFileList(inputDir);
    for (i = 0; i < allEntries.length; i++) {
    // Identify subfolders robustly across platforms.
    // Case 1 (standard): getFileList() appends "/" -> strip it to get folderLabel.
    // Case 2 (fallback): no trailing "/" -> treat full entry as folderLabel if it IS
    //   a directory (covers Windows environments where "\" may be used instead).
    // Files (images, etc.) are skipped in both cases.
    if (endsWith(allEntries[i], "/")) {
        folderLabel = substring(allEntries[i], 0, lengthOf(allEntries[i]) - 1);
    } else if (File.isDirectory(inputDir + allEntries[i])) {
        folderLabel = allEntries[i];
    } else {
        continue;  // not a folder -> skip
    }
    // Security: reject folder names that could cause CSV injection or path traversal.
    // Comma      -> would corrupt CSV column structure.
    // ".."       -> could escape outputDir when used in path construction.
    // "/" or "\" -> path separator in a folder name indicates an unsafe entry.
    // "|"        -> used as delimiter in sampleStatsList / layerLabelsList /
    //               flaggedImageData; a folder name containing "|" would corrupt
    //               those strings and break all pipe-based parsing.
    if (indexOf(folderLabel, ",") >= 0) {
        print("WARNING: Skipping folder '" + folderLabel +
              "': commas are not allowed in sample folder names.");
        continue;
    }
    if (indexOf(folderLabel, "..") >= 0 ||
        indexOf(folderLabel, "/")  >= 0 ||
        indexOf(folderLabel, "\\") >= 0) {
        print("WARNING: Skipping folder '" + folderLabel +
              "': path separators and '..' are not allowed in sample folder names.");
        continue;
    }
    if (indexOf(folderLabel, "|") >= 0) {
        print("WARNING: Skipping folder '" + folderLabel +
              "': pipe character '|' is not allowed in sample folder names.");
        continue;
    }

    // Guard against array overflow: skip folders beyond maxSamples.
    if (nSamples >= maxSamples) {
        print("WARNING: More than " + maxSamples + " sample folders found.");
        print("         Only the first " + maxSamples + " folders will be processed.");
        print("         Increase maxSamples in Block 1.3 if needed.");
        i = allEntries.length;  // exit the for loop
        continue;
    }
    sampleNames[nSamples] = folderLabel;

    // Check if any output already exists for this sample.
    // Inlined because IJM string assignments inside functions do not
    // propagate back to the outer scope reliably.
    prevExists = 0;
    if (File.isDirectory(outputDir + folderLabel)) {
        prevExists = 1;
    }
    if (prevExists == 0 && File.exists(outputDir + "Particle_R_" + folderLabel + ".csv")) {
        prevExists = 1;
    }
    if (prevExists == 0) {
        for (ve = 2; ve <= 50; ve++) {
            veName = folderLabel + "_v" + d2s(ve, 0);
            if (File.isDirectory(outputDir + veName)) {
                prevExists = 1;
                ve = 51;
            }
            if (prevExists == 0 && File.exists(outputDir + "Particle_R_" + veName + ".csv")) {
                prevExists = 1;
                ve = 51;
            }
        }
    }
    sampleHasPrev[nSamples] = prevExists;

    // Detect a pending-reanalysis marker for this sample (base name or any
    // version). If found, the sample has deferred images awaiting re-analysis.
    // Checked across base + versioned names because the deferred output may
    // live under any version label.
    pendingFound = 0;
    if (hasPendingMarker(folderLabel, nativeSep) == 1) {
        pendingFound = 1;
    }
    if (pendingFound == 0) {
        for (vp = 2; vp <= 50; vp++) {
            vpName = folderLabel + "_v" + d2s(vp, 0);
            if (hasPendingMarker(vpName, nativeSep) == 1) {
                pendingFound = 1;
                vp = 51;
            }
        }
    }
    samplePending[nSamples] = pendingFound;
    nSamples++;
    }  // end of: for (i = 0; i < allEntries.length; i++)

    if (nSamples == 0) {
        // No sample subfolders found. Let the user add folders and retry,
        // or cancel out of the macro entirely.
        Dialog.create("No Samples Found");
        Dialog.addMessage(
            "No sample subfolders were found in:\n\n" +
            "  " + inputDir + "\n\n" +
            "You can place one or more sample subfolders into input_R_Scale\n" +
            "using File Explorer or Finder, then click Retry below.");
        Dialog.addRadioButtonGroup("",
            newArray("Retry - I have added subfolders",
                     "Cancel - exit the macro"),
            2, 1, "Retry - I have added subfolders");
        Dialog.show();
        noSampleAction = Dialog.getRadioButton();
        if (noSampleAction == "Cancel - exit the macro") {
            exit("Macro cancelled by user (no samples found).");
        }
        // Otherwise: samplesFoundOK stays 0, while loop iterates again.
    } else {
        samplesFoundOK = 1;
    }
}  // end of: while (samplesFoundOK == 0)

// Block 1.4: Sample selection - two-dialog design.
// Dialog 1 (always): shows sample list and Quick select radio buttons.
// Dialog 2 (Individual only): shows per-sample checkboxes.
// Split design ensures radio button and checkbox state are always consistent,
// which is impossible in a single static IJM dialog.

// Build read-only sample list for Dialog 1.
// Uses validated sampleNames (no commas or path separators guaranteed by Block 1.3).
sampleListMsg = "";
for (i = 0; i < nSamples; i++) {
    if (samplePending[i] == 1) {
        sampleStatusStr = "[PENDING re-analysis]";
    } else if (sampleHasPrev[i] == 0) {
        sampleStatusStr = "[new]";
    } else {
        sampleStatusStr = "[previous run found]";
    }
    sampleListMsg = sampleListMsg + "  " + sampleNames[i] + "   " + sampleStatusStr + "\n";
}

// Sample selection loop: repeats if no samples are selected.
// This allows the user to change their selection (e.g. switch from
// "New and pending" to "All") without terminating the macro.
selectionAccepted = 0;
while (selectionAccepted == 0) {

// Dialog 1: Quick select
Dialog.create("Select Samples to Analyze");
Dialog.addMessage("input_R_Scale: " + inputDir);
Dialog.addMessage(" ");
Dialog.addMessage("Samples found:\n" + sampleListMsg);
Dialog.addRadioButtonGroup("Analyze:",
    newArray("New and pending", "All", "Individual"),
    3, 1, "New and pending");
Dialog.show();

quickSelect = Dialog.getRadioButton();
selectedFlags = newArray(nSamples);

if (quickSelect == "All") {
    for (i = 0; i < nSamples; i++) selectedFlags[i] = 1;

} else if (quickSelect == "New and pending") {
    // Select [new] samples (need first analysis) and [PENDING re-analysis]
    // samples (need completion). Skip fully-completed [previous run found].
    for (i = 0; i < nSamples; i++) {
        if (sampleHasPrev[i] == 0 || samplePending[i] == 1) {
            selectedFlags[i] = 1;
        } else {
            selectedFlags[i] = 0;
        }
    }

} else {
    // Individual: Dialog 2 - checkbox per sample.
    // Default: [new] samples checked, [previous run found] unchecked.
    Dialog.create("Individual Sample Selection");
    Dialog.addMessage("Check the samples to analyze:");
    Dialog.addMessage(" ");
    for (i = 0; i < nSamples; i++) {
        if (samplePending[i] == 1) {
            sampleStatusStr = "[PENDING re-analysis]";
        } else if (sampleHasPrev[i] == 0) {
            sampleStatusStr = "[new]";
        } else {
            sampleStatusStr = "[previous run found]";
        }
        // Default-check [new] and [PENDING re-analysis] samples:
        // new samples need first analysis; pending samples need completion.
        defaultCheck = (sampleHasPrev[i] == 0) || (samplePending[i] == 1);
        Dialog.addCheckbox(sampleNames[i] + "   " + sampleStatusStr, defaultCheck);
    }
    Dialog.show();
    for (i = 0; i < nSamples; i++) {
        if (Dialog.getCheckbox()) {
            selectedFlags[i] = 1;
        } else {
            selectedFlags[i] = 0;
        }
    }
}

nSelected = 0;
for (i = 0; i < nSamples; i++) {
    if (selectedFlags[i]) nSelected++;
}

if (nSelected == 0) {
    // Build a context-aware message explaining why nothing was selected.
    // Count new and pending samples so the user knows what is available.
    nNew     = 0;
    nPending = 0;
    for (i = 0; i < nSamples; i++) {
        if (samplePending[i] == 1)   nPending++;
        else if (sampleHasPrev[i] == 0) nNew++;
    }
    if (quickSelect == "New and pending") {
        if (nNew == 0 && nPending == 0) {
            noSelMsg =
                "No new or pending samples found.\n\n" +
                "All " + nSamples + " sample(s) already have completed\n" +
                "analysis results.\n\n" +
                "To re-analyze a completed sample,\n" +
                "please select 'All' or 'Individual'.";
        } else {
            // Should not normally happen, but guard just in case.
            noSelMsg =
                "No samples were selected.\n\n" +
                "Please try again with a different option.";
        }
    } else {
        noSelMsg =
            "No samples were selected.\n\n" +
            "Please check at least one sample to continue.";
    }
    showMessage("No Samples Selected", noSelMsg);
    // Loop back to Dialog 1.
} else {
    selectionAccepted = 1;
}

}  // end while (selectionAccepted == 0)

// Block 1.45: Grain type (selects the threshold used by binarizeGrains)
Dialog.create("Grain Type");
Dialog.addMessage("Select the setting that fits your photographs.");
Dialog.addRadioButtonGroup("",
    newArray("Standard - for most photographs, including those of opaque grains",
             "Opaque grains only - for an uneven background, such as a cloudy sky"),
    2, 1, "Standard - for most photographs, including those of opaque grains");
Dialog.addMessage(
    "If in doubt, choose Standard.\n \n" +
    "Choose 'Opaque grains only' if dark parts of the background (such as\n" +
    "clouds) are detected as grains. Do not choose it if the photographs\n" +
    "include translucent grains (e.g. quartz): their bright rims can be\n" +
    "classified as background, and R can be underestimated.\n \n" +
    "Use the same setting for all samples that you compare.");
Dialog.show();
if (startsWith(Dialog.getRadioButton(), "Opaque")) opaqueGrains = 1;
print("Grain type: " + grainTypeName(opaqueGrains));
// runGrainType keeps the choice while a pending sample uses its own setting.
runGrainType = opaqueGrains;

// Block 1.5: Re-analysis mode
// Shown only when at least one selected sample has previous output.
anyPrevSelected = 0;
for (i = 0; i < nSamples; i++) {
    if (selectedFlags[i] == 1 && sampleHasPrev[i] == 1) anyPrevSelected = 1;
}

reanalysisMode = "keep";
if (anyPrevSelected == 1) {
    Dialog.create("Re-analysis Mode");
    Dialog.addMessage(
        "One or more selected samples already have analysis results in output_R_Scale/.\n\n" +
        "Keep previous results:\n" +
        "  The existing output files are preserved. New results are saved under a\n" +
        "  version-suffixed name (e.g., SampleA -> SampleA_v2, SampleA_v3, ...).\n" +
        "  Both old and new versions remain in output_R_Scale/ side by side.\n" +
        "  Use this option when you want to compare results or keep a record.\n\n" +
        "Delete previous results:\n" +
        "  You can select which previous versions to delete before re-processing.\n" +
        "  The sample is then analyzed fresh under its original name.");
    Dialog.addRadioButtonGroup("",
        newArray("Keep previous results (new output saved as SampleA_v2, _v3, ...)",
                 "Delete previous results (select versions to delete)"),
        2, 1, "Keep previous results (new output saved as SampleA_v2, _v3, ...)");
    Dialog.show();
    modeLabel = Dialog.getRadioButton();
    if (indexOf(modeLabel, "Delete") >= 0) reanalysisMode = "delete";
}

// Delete mode: show per-sample version deletion dialog
if (reanalysisMode == "delete") {
    for (i = 0; i < nSamples; i++) {
        if (selectedFlags[i] == 0 || sampleHasPrev[i] == 0) continue;

        // Size 52 = base name (1) + up to 50 versions (_v2.._v51) + 1 safety margin.
        // Matches the loop range in getVersionNames (v = 2..50).
        verNames = newArray(52);
        nVers    = getVersionNames(sampleNames[i], verNames);
        if (nVers == 0) continue;

        Dialog.create("Delete Previous Results - " + sampleNames[i]);
        Dialog.addMessage(
            "Select versions to DELETE:\n" +
            "(default: none selected = keep all)");
        for (v = 0; v < nVers; v++) {
            // Read RunTimestamp from Summary.csv for verNames[v].
            // CSV column layout (0-based):
            //   0: FolderName, 1: TotalDetected, 2: TotalValid,
            //   3: ExcludedMajor, 4: ExcludedAR, 5: RunTimestamp, 6: Scale_repr
            // sumCols.length >= 6 guard ensures RunTimestamp column exists.
            verTS = "";
            summaryPathChk = outputDir + "Particle_R_Summary.csv";
            if (File.exists(summaryPathChk)) {
                sumContent = File.openAsString(summaryPathChk);
                sumLines   = split(sumContent, "\n");
                for (ll = 1; ll < sumLines.length; ll++) {
                    sumLine = replace(sumLines[ll], "\r", "");
                    if (sumLine == "") continue;
                    sumCols = split(sumLine, ",");
                    if (sumCols.length >= 6 && sumCols[0] == verNames[v]) {
                        verTS = sumCols[5];
                    }
                }
            }
            // Display label: version number + timestamp.
            // verNames[0] is the base name (no suffix) -> shown as "v1".
            // verNames[1..] are already suffixed as _v2, _v3, ... -> shown as-is.
            // Both append the RunTimestamp in brackets when available.
            if (v == 0) {
                label = verNames[v] + "  (v1)";
            } else {
                // Extract version number from suffix "_vN" for display.
                label = verNames[v];
            }
            if (verTS != "") label = label + "   [" + verTS + "]";
            Dialog.addCheckbox(label, 0);
        }
        Dialog.show();

        for (v = 0; v < nVers; v++) {
            if (Dialog.getCheckbox()) {
                deleteVersionOutput(verNames[v], nativeSep);
                print("Deleted previous run: " + verNames[v]);
            }
        }
    }
}

// Block 1.6: Store indices of selected samples
// Use a numeric index array to avoid string-array limitations of newArray().
// Output names are computed on demand in Block 3 (inlined logic).
selectedIndices = newArray(nSelected);
idx = 0;
for (i = 0; i < nSamples; i++) {
    if (selectedFlags[i] == 0) continue;
    selectedIndices[idx] = i;
    idx++;
}

// Block 1.7: Initialize statistics and runtime variables
// layerNames (string array) is replaced by summaryNewRows and layerLabelsList
// strings to avoid the "Numeric return value expected" issue with newArray().
summaryNewRows  = "";  // accumulates CSV rows for Block 9
layerLabelsList = "";  // "|"-separated labels for Block 10 log

totalValidGlobal    = 0;
totalDetectedGlobal = 0;

// Session loop variables.
// sessionDone     : 0 = continue (Redo pending), 1 = all done
// redoCount       : number of samples flagged for Re-process now in Block 10
// redoIndices     : "|"-separated selectedIndices values for Redo samples
// sampleStatsList     : per-sample stats string for Block 10 review dialog
//                       format: "label|detected|valid|exclMajor|exclAR\n" per sample
// reshootLaterList    : labels of samples deferred for re-shooting (shown at end)
// reshootLaterFileList: detailed file list for the Re-Analysis Required dialog.
//   Format per entry:
//     Phase 1 D (entire folder deferred):
//       "  <layerLabel>  (all images in folder)\n"
//     Phase 2 C (individual image deferred):
//       "  <layerLabel> / <imgFname>\n"
//     Block 10.1 Re-shoot later (post-session review):
//       "  <revLabel>  (all images in folder)\n"
sessionDone          = 0;
redoCount            = 0;
redoIndices          = "";
sampleStatsList      = "";
reshootLaterList     = "";
reshootLaterFileList = "";

// Set Measurements once here (not repeated per image)
run("Set Measurements...",
    "area perimeter shape fit feret's redirect=None decimal=6");

lastRefChoice   = "10 cm";
lastRefOtherStr = "";  // blank by default; value here overrides radio button

// Calibration of the last accepted image, shown for comparison on the
// Confirm Calibration screen (0 = no image has been calibrated yet).
prevPxPerMm   = 0;
prevScaleFile = "";

sievePhi = 0;  // per-sample phi value (fine-grained end); set in Block 3 when sieveMode == 1


// ========== Block 3: Sample loop ==========

// ---- Session loop ----
// Wraps Block 3-10 to support "Re-process now" from the Block 10 review dialog.
// On the first pass, processes all selected samples normally.
// On Redo passes, processes only the samples flagged for re-processing
// (selectedIndices is replaced with redoIndices for that pass).
//
// Loop exits when Block 10 produces no "Re-process now" selections
// (sessionDone is set to 1).

while (sessionDone == 0) {

// ---- Redo mode: reset per-session accumulators and update selectedIndices ----
// On Redo passes, replace selectedIndices with the Redo targets and reset
// all accumulators so the new results are not mixed with the previous pass.
// reshootLaterList is NOT reset: it accumulates across all passes.
if (redoCount > 0) {
    redoParts    = split(redoIndices, "|");
    nSelected    = redoParts.length;
    selectedIndices = newArray(nSelected);
    for (ri = 0; ri < nSelected; ri++) {
        selectedIndices[ri] = parseInt(redoParts[ri]);
    }
    redoCount       = 0;
    redoIndices     = "";
    summaryNewRows  = "";
    layerLabelsList = "";
    sampleStatsList = "";
    totalDetectedGlobal = 0;
    totalValidGlobal    = 0;
}

print("");
print("============================================================");
print("Block 3-8: Image Processing");
print("============================================================");

for (s = 0; s < nSelected; s++) {

    sIdx           = selectedIndices[s];          // index into sampleNames
    layerInputName = sampleNames[sIdx];           // folder name in input_R_Scale
    layerDir       = inputDir + layerInputName + nativeSep;

    // --- Pending re-analysis detection ---
    // If this sample has a PENDING_REANALYSIS.txt marker, it has deferred
    // images awaiting re-analysis. We must MERGE into the existing partial
    // output (same version label) rather than create a new _vN version.
    // pendingLabel holds the version-label that owns the marker (base name or
    // a _vN). pendingActive == 1 routes the sample to the partial-reanalysis
    // path (Block 4P) instead of the normal full-folder loop.
    pendingActive = 0;
    pendingLabel  = "";
    if (samplePending[sIdx] == 1) {
        if (hasPendingMarker(layerInputName, nativeSep) == 1) {
            pendingLabel  = layerInputName;
            pendingActive = 1;
        } else {
            for (pv = 2; pv <= 50; pv++) {
                pvName = layerInputName + "_v" + d2s(pv, 0);
                if (hasPendingMarker(pvName, nativeSep) == 1) {
                    pendingLabel  = pvName;
                    pendingActive = 1;
                    pv = 51;
                }
            }
        }
    }

    // Determine output name: use base name if no prior output exists,
    // otherwise find the next available versioned name (_v2, _v3, ...).
    // Must run ONCE per sample, OUTSIDE the while loop.
    //
    // BUG FIX (layerLabel versioning on re-analysis):
    //   Previously this block ran inside while (reshootDone == 0).
    //   When the user chose "Re-analyze as-is" (reshootDone = 0), the while
    //   loop restarted and this check ran again. By that point, the first pass
    //   had already created outputDir + layerLabel (the PNG subfolder) and
    //   Particle_R_<layerLabel>.csv, so File.isDirectory / File.exists returned
    //   true and the label was incorrectly incremented to _v2, _v3, etc.
    //   Moving the block here ensures the label is determined only once, before
    //   any output is created, and stays fixed for all re-analysis passes.
    //
    // Inlined here because IJM string assignments inside functions do not
    // propagate back to the outer scope reliably.
    //
    // Pending samples: reuse the marker's version label (merge into existing
    // partial output). Do NOT allocate a new _vN -- that would orphan the
    // accepted images' data already stored under pendingLabel.
    if (pendingActive == 1) {
        layerLabel = pendingLabel;
    } else {
        layerLabel = layerInputName;
        if (File.isDirectory(outputDir + layerLabel) ||
            File.exists(outputDir + "Particle_R_" + layerLabel + ".csv")) {
            layerLabelFound = 0;
            for (vn = 2; vn <= 100; vn++) {
                if (layerLabelFound == 0) {
                    vnCandidate = layerInputName + "_v" + d2s(vn, 0);
                    if (!File.isDirectory(outputDir + vnCandidate) &&
                        !File.exists(outputDir + "Particle_R_" + vnCandidate + ".csv")) {
                        layerLabel      = vnCandidate;
                        layerLabelFound = 1;
                        vn = 101;  // found; exit loop immediately
                    }
                }
            }
            if (layerLabelFound == 0) {
                layerLabel = layerInputName + "_v101";  // fallback; should never be reached
            }
        }
    }

    // reshootDone: flag controlling the while-loop for this sample
    //   0 = processing (while loop continues)
    //   1 = no reshoot required (completed normally)
    //   2 = stopped by user (deferred re-shoot; exits while loop)
    reshootDone = 0;

    // Per-sample tally of images the user declared as an empty sieve class
    // (no particles). Initialized here so it is available to BOTH the normal
    // flow and the partial re-analysis path (Block 4P), which branch below.
    emptyCount = 0;

    // ================================================================
    // Block 4P: Partial re-analysis path (pending samples only)
    // ================================================================
    // Triggered when this sample has a PENDING_REANALYSIS.txt marker.
    // Re-analyzes ONLY the deferred images listed in the marker, then merges
    // their results into the existing CSV (which already holds the accepted
    // images' data). On success the marker is cleared and the sample is
    // accumulated into Summary.csv like a normally-completed sample.
    //
    // This path does NOT open the CSV fresh (that would erase accepted data).
    // It appends to the existing CSV via File.append, mirroring Phase 1
    // option B's per-file re-analysis.
    if (pendingActive == 1) {
        print("");
        print("Sample '" + layerInputName +
              "': PARTIAL RE-ANALYSIS (pending images)");
        print("  Output label: " + layerLabel);
        print("------------------------------------------------------------");

        layerOutputDir = outputDir + layerLabel + nativeSep;
        layerCSVPath   = outputDir + "Particle_R_" + layerLabel + ".csv";

        // Guard: the CSV with accepted data must exist. If it is missing
        // (e.g. user deleted it), fall back to full re-analysis by clearing
        // the marker and letting the normal loop run.
        if (!File.exists(layerCSVPath)) {
            print("  WARNING: expected CSV not found (" + layerCSVPath + ").");
            print("           Clearing marker; sample will be analyzed fresh.");
            clearPendingMarker(layerLabel, nativeSep);
            pendingActive = 0;
        }
    }

    if (pendingActive == 1) {
        // --- Read deferred image list from the marker ---
        markerPath  = layerOutputDir + "PENDING_REANALYSIS.txt";
        markerText  = File.openAsString(markerPath);
        markerLines = split(markerText, "\n");
        pNumDeferred = 0;
        pDeferredNames = newArray(markerLines.length);
        for (pm = 0; pm < markerLines.length; pm++) {
            pmName = replace(markerLines[pm], "[\r\n]", "");
            pmName = replace(pmName, "^ +", "");
            pmName = replace(pmName, " +$", "");
            if (pmName != "") {
                pDeferredNames[pNumDeferred] = pmName;
                pNumDeferred++;
            }
        }
        print("  Deferred images to re-analyze: " + pNumDeferred);

        // --- Keep the grain type this sample was started with ---
        // One sample must be measured with one threshold. Samples started
        // with v2.0 have no Methods file and always used the standard one.
        opaqueGrains = loadMethods(layerLabel);
        print("  Grain type of this sample: " + grainTypeName(opaqueGrains));
        if (opaqueGrains != runGrainType) {
            showMessage("Grain Type",
                "Sample: " + layerLabel + "\n \n" +
                "This sample was started with the setting\n" +
                "'" + grainTypeName(opaqueGrains) + "'.\n" +
                "The same setting is used for its remaining images.");
        }

        // --- Recover layer counters from the existing CSV (accepted data) ---
        // The Summary.csv row was not written for a pending sample, so counters
        // are rebuilt here.
        // Valid    : number of accepted rows (one row per particle).
        // Excluded : taken from the image records in Methods_<sample>.txt
        //            (columns 6 and 7, see recordImage). Samples started with
        //            v2.0 have no records, so their earlier exclusions cannot
        //            be included.
        acceptedCsv   = File.openAsString(layerCSVPath);
        acceptedLines = split(acceptedCsv, "\n");
        layerTotalValid = 0;
        for (al = 1; al < acceptedLines.length; al++) {
            if (acceptedLines[al] != "") layerTotalValid++;
        }
        layerExcludedMajorCount = sumRecords(6);
        layerExcludedARCount    = sumRecords(7);
        layerTotalDetected      = layerTotalValid +
            layerExcludedMajorCount + layerExcludedARCount;
        print("  Accepted particles carried over: " + layerTotalValid);

        // Representative scale: read from existing Summary if present, else
        // it will be set by the first re-analyzed image below.
        layerRepScaleStr = "";
        layerRepScaleSet = 0;
        layerRepScaleFile = "";   // image that layerRepScaleStr was taken from

        // --- Re-analyze each deferred image ---
        // This mirrors Phase 1 option B's per-file pipeline, inlined with the
        // _p suffix to avoid clobbering outer-scope variables.
        pAllResolved = 1;  // becomes 0 if the user defers any image again
        pStillDeferred = "";  // re-collected marker contents (images deferred again)

        // pSievePhi is set from the dialog for each image (empty field at first).
        pSievePhi     = 0;
        pLastRefChoice = lastRefChoice;   // inherit last-used reference length
        pLastRefOtherStr = "";

        for (pd = 0; pd < pNumDeferred; pd++) {
            pFname = pDeferredNames[pd];
            pImgPath = layerDir + pFname;

            // Reset the empty-class flag for this deferred image.
            pIsEmpty = 0;

            // Guard: the (re-photographed) image must exist in input_R_Scale.
            if (!File.exists(pImgPath)) {
                print("    SKIP '" + pFname +
                      "': not found in input folder. Still pending.");
                pStillDeferred = pStillDeferred + pFname + "\n";
                pAllResolved = 0;
                continue;
            }

            pImgHeader = progressText(pd + 1, pNumDeferred, s + 1, nSelected, layerLabel, pFname);
            print("    Re-analyzing: [" + (pd + 1) + "/" + pNumDeferred + "] " + pFname);
            open(pImgPath);

            // ---- [P1] Sieve phi (sieveMode == 1 only) ----
            // Identical to the main flow (Block 4): same dialog title/body,
            // empty field at first, confirmation dialog with class bounds.
            if (sieveMode == 1) {
                pSievePhiOK = 0;
                while (pSievePhiOK == 0) {
                    Dialog.create("Sieve Class - " + pFname);
                    Dialog.addMessage(
                        pImgHeader + "\n\n" +
                        "From which sieve were the particles in this image collected?\n" +
                        "Enter the phi value of the sieve (fine-grained end = sieve_phi):\n" +
                        "(e.g. -3.00, 0.00, 2.50)");
                    Dialog.addString("sieve_phi", "", 8);
                    Dialog.show();
                    pSievePhi = readPhi(Dialog.getString());

                    pSievePhiStr = d2s(pSievePhi, 6);
                    if (indexOf(pSievePhiStr, "NaN") >= 0 ||
                        indexOf(pSievePhiStr, "Inf") >= 0) {
                        showMessage("Invalid Input",
                            "Please enter a valid number for phi.\n" +
                            "(e.g. -3.00, 0.00, 2.50)");
                        pSievePhi = 0;
                        continue;
                    }

                    pSieveLower = pSievePhi - sieveInterval;
                    pSieveMid   = pSievePhi - sieveInterval / 2;
                    Dialog.create("Confirm Sieve Class - " + pFname);
                    Dialog.addMessage(
                        pImgHeader + "\n\n" +
                        "Grain-size class: " + d2s(pSieveLower, 2) + " phi  to  " +
                                               d2s(pSievePhi, 2)   + " phi\n" +
                        "Median grain size in this bin: " + d2s(pSieveMid, 2) + " phi\n\n" +
                        "Is this correct?");
                    Dialog.addRadioButtonGroup("",
                        newArray("Yes", "Redo"),
                        2, 1, "Yes");
                    Dialog.show();
                    if (Dialog.getRadioButton() == "Yes") {
                        pSievePhiOK = 1;
                    }
                }
            }

            // ---- [P2] Scale calibration ----
            // Identical to the main flow (Block 5): same dialog title/body,
            // "Custom length in cm" overrides the radio button selection,
            // previous reference length choice is inherited as default.
            pCalibOK = 0;
            while (pCalibOK == 0) {
                Dialog.create("Scale Calibration - " + pFname);
                Dialog.addMessage(pImgHeader + "\n\n" +
                    "Check the image and select the reference length of the scale bar:");
                Dialog.addRadioButtonGroup("Reference length",
                    newArray("15 cm", "12 cm", "10 cm", "5 cm", "2 cm", "1 cm", "Other",
                             "No particles in this image (skip analysis)"),
                    8, 1, pLastRefChoice);
                Dialog.addString(
                    "Custom length in cm (overrides radio button; leave blank if not used):",
                    pLastRefOtherStr);
                Dialog.show();

                pChosenRef       = Dialog.getRadioButton();
                pLastRefOtherStr = Dialog.getString();

                // Empty-class branch: honored only when the custom length field
                // is blank (a custom length implies normal analysis).
                if (pLastRefOtherStr == "" &&
                    pChosenRef == "No particles in this image (skip analysis)") {
                    if (getBoolean("Record this image as an EMPTY sieve class (no particles)?\n\n" +
                                   "Binarization and particle analysis will be skipped,\n" +
                                   "and this image will be recorded with zero particles.")) {
                        pIsEmpty = 1;
                        pCalibOK = 1;   // exit the calibration loop
                        continue;       // while: pCalibOK == 1 -> loop exits
                    } else {
                        continue;       // declined: re-show the reference length dialog
                    }
                }

                // Commit the chosen reference length as the new default, but never
                // store the empty option as the carried-over default.
                if (pChosenRef != "No particles in this image (skip analysis)") {
                    pLastRefChoice = pChosenRef;
                }

                if (pLastRefOtherStr != "") {
                    pRefCm    = parseFloat(pLastRefOtherStr);
                    pRefCmStr = d2s(pRefCm, 6);
                    if (indexOf(pRefCmStr, "NaN") >= 0 ||
                        indexOf(pRefCmStr, "Inf") >= 0 || pRefCm <= 0) {
                        showMessage("Invalid Input",
                            "Custom length must be a positive number (e.g. 10.5).\n" +
                            "Entered: '" + pLastRefOtherStr + "'\n\n" +
                            "Please enter the length in cm and try again.");
                        pLastRefOtherStr = "";
                        continue;
                    }
                } else if (pLastRefChoice == "15 cm") { pRefCm = 15;
                } else if (pLastRefChoice == "12 cm") { pRefCm = 12;
                } else if (pLastRefChoice == "10 cm") { pRefCm = 10;
                } else if (pLastRefChoice == "5 cm")  { pRefCm = 5;
                } else if (pLastRefChoice == "2 cm")  { pRefCm = 2;
                } else if (pLastRefChoice == "1 cm")  { pRefCm = 1;
                } else { pRefCm = 10; }

                pLastRefOtherStr = "";
                pRefMm = pRefCm * 10;

                pLineOK = 0;
                while (pLineOK == 0) {
                    run("Select None");
                    setTool("line");
                    waitForUser(
                        "Scale Calibration  -  " + pRefCm + " cm (" + pRefMm + " mm)" +
                        "  ***  Do NOT click Cancel  ***",
                        ">>> " + pRefCm + " cm (" + pRefMm + " mm) <<<\n\n" +
                        "Please draw a straight line over the scale bar.\n\n" +
                        "1. Draw a line using the Line tool.\n" +
                        "2. Click OK when finished.\n" +
                        "   (To change reference length: click OK without drawing,\n" +
                        "    then select 'Change reference length' below.)\n\n" +
                        "*** WARNING: Clicking Cancel or pressing Escape will terminate the macro. ***\n" +
                        "*** To retry, click OK and select 'Redo' in the next dialog. ***\n\n" +
                        pImgHeader);

                    if (selectionType() != 5) {
                        Dialog.create("No Line Detected");
                        Dialog.addMessage(pImgHeader + "\n\n" +
                            "No straight line was detected.\n" +
                                          "Please choose an action:");
                        Dialog.addRadioButtonGroup("",
                            newArray("Retry - draw the line again",
                                     "Change reference length"),
                            2, 1, "Retry - draw the line again");
                        Dialog.show();
                        if (Dialog.getRadioButton() == "Retry - draw the line again") {
                            continue;
                        } else {
                            pLineOK = -1;
                            continue;
                        }
                    }

                    getLine(px1, py1, px2, py2, plw);
                    pPxLen   = sqrt(pow(px2 - px1, 2) + pow(py2 - py1, 2));
                    pPxPerMm = pPxLen / pRefMm;
                    pUmPerPx = 1000.0 / pPxPerMm;

                    Dialog.create("Confirm Calibration");
                    Dialog.addMessage(
                        pImgHeader + "\n\n" +
                        ">> " + pRefMm + " mm = " + d2s(pPxLen, 1) + " px\n" +
                        d2s(pPxPerMm, 3) + " px/mm\n" +
                        compareScaleText(pPxPerMm, prevPxPerMm, prevScaleFile) +
                        "(1 px = " + d2s(pUmPerPx, 2) + " um)\n" +
                        "100 px = " + d2s(100 / pPxPerMm, 3) + " mm  (excl. threshold: major < 100 px)\n\n" +
                        "Is this calibration acceptable?");
                    Dialog.addRadioButtonGroup("",
                        newArray("OK - proceed",
                                 "Redo - restart calibration from reference length"),
                        2, 1, "OK - proceed");
                    Dialog.show();
                    if (Dialog.getRadioButton() == "OK - proceed") {
                        pLineOK  = 1;
                        pCalibOK = 1;
                    } else {
                        pLineOK = -1;
                    }
                }  // end while (pLineOK == 0)
            }  // end while (pCalibOK == 0)

            // Empty-class short-circuit: skip scale logging, object removal,
            // binarization, PNG saving, and particle analysis. No CSV rows are
            // written (R_Stat detects the empty class from the absence of data).
            // The deferred image is treated as resolved: it is NOT added to
            // pStillDeferred. Counters receive zero contribution.
            if (pIsEmpty == 1) {
                print("    [Partial] Declared EMPTY (no particles): " + pFname);
                emptyCount++;
                close();
                continue;  // pd loop -> next deferred image
            }

            print("    [Partial] Scale: " + d2s(pRefCm, 4) + " cm = " +
                  d2s(pPxLen, 1) + " px");
            if (layerRepScaleSet == 0) {
                layerRepScaleStr =
                    d2s(pRefCm, 4) + " cm = " + d2s(pPxLen, 1) + " px" +
                    " (100 px = " + d2s(100.0 / pPxPerMm / 10.0, 4) + " cm)";
                layerRepScaleSet = 1;
                layerRepScaleFile = pFname;
            }

            // ---- [P3] Object removal (snapshot + Redo, same as Block 5) ----
            run("Select None");
            // Fill color = background gray (method A); see Block 5 for rationale.
            if (bitDepth() != 8) run("8-bit");
            getHistogram(pBgHistVals, pBgHistCounts, 256);
            pBgGray     = 200;   // fallback if no bright cluster is found
            pBgMaxCount = 0;
            for (pBgK = 128; pBgK < 256; pBgK++) {
                if (pBgHistCounts[pBgK] > pBgMaxCount) {
                    pBgMaxCount = pBgHistCounts[pBgK];
                    pBgGray     = pBgK;
                }
            }
            print("    [Partial] Fill color (background): " + pBgGray);
            setBackgroundColor(pBgGray, pBgGray, pBgGray);
            setForegroundColor(pBgGray, pBgGray, pBgGray);
            setTool("rectangle");
            pSelDone   = 0;
            pSelCount  = 0;
            pSnapIDs   = newArray(0);
            while (pSelDone == 0) {
                waitForUser(
                    "Remove Label and Scale Bar  -  " + pFname +
                    "  ***  Do NOT click Cancel  ***",
                    removalMessage(pImgHeader));
                pType = selectionType();
                if (pType != -1 && pType != 0 && pType != 2 && pType != 3) {
                    showMessage("Error",
                        "Invalid selection type.\n" +
                        "Please use Rectangle, Polygon, or Freehand tool.\n" +
                        "Try again.");
                    continue;
                }
                if (pType == 0 || pType == 2 || pType == 3) {
                    pCurID = getImageID();
                    run("Select None");
                    run("Duplicate...", "title=psnap_" + d2s(pSelCount + 1, 0));
                    pSnapID = getImageID();
                    setLocation(-9999, 0);
                    pSnapIDs = Array.concat(pSnapIDs, pSnapID);
                    selectImage(pCurID);
                    run("Restore Selection");
                    run("Fill", "slice");
                    run("Select None");
                    pSelCount++;
                    print("    [Partial] Filled selection " + pSelCount);
                    Dialog.create("Continue?");
                    Dialog.addMessage(pImgHeader + "\n\n" +
                        "Finish object exclusion and proceed to analysis?");
                    Dialog.addRadioButtonGroup("",
                        newArray("Yes - proceed to analysis",
                                 "No - select another object",
                                 "Redo - undo last fill and reselect"),
                        3, 1, "No - select another object");
                    Dialog.show();
                    pAns = Dialog.getRadioButton();
                    if (pAns == "Yes - proceed to analysis") {
                        pSelDone = 1;
                    } else if (pAns == "Redo - undo last fill and reselect") {
                        pLastSnap = pSnapIDs[pSnapIDs.length - 1];
                        if (!isOpen(pLastSnap)) {
                            showMessage("Redo unavailable",
                                "The snapshot image is no longer available.");
                            continue;
                        } else {
                            pCurTitle = getTitle();
                            pCurID2   = getImageID();
                            getLocationAndSize(pwx, pwy, pww, pwh);
                            selectImage(pLastSnap);
                            rename(pCurTitle);
                            selectImage(pCurID2);
                            close();
                            selectImage(pLastSnap);
                            setLocation(pwx, pwy);
                            pSnapIDs = Array.trim(pSnapIDs, pSnapIDs.length - 1);
                            pSelCount--;
                            print("    [Partial] Redo: restored before fill " + (pSelCount + 1));
                            continue;
                        }
                    }
                } else {
                    if (getBoolean(pImgHeader + "\n\n" + "No selection detected.\n\n" +
                        "Finish object exclusion and proceed to analysis?")) {
                        pSelDone = 1;
                    }
                }
            }  // end while (pSelDone == 0)
            for (pk = 0; pk < pSnapIDs.length; pk++) {
                if (isOpen(pSnapIDs[pk])) {
                    selectImage(pSnapIDs[pk]);
                    close();
                }
            }
            selectWindow(pFname);
            run("Select None");

            // ---- [P4] Binarization (same as Block 6) + save PNG ----
            if (bitDepth() != 8) run("8-bit");
            binarizeGrains(pBgGray, "    [Partial] ");
            pDotIdx  = lastIndexOf(pFname, ".");
            pBase    = substring(pFname, 0, pDotIdx);
            pPngPath = layerOutputDir + pBase + ".png";
            saveMask(pPngPath);
            print("    [Partial] Saved PNG: " + pBase + ".png");

            // ---- [P5] Analyze Particles ----
            run("Invert");
            setThreshold(1, 255);
            run("Analyze Particles...",
                "show=Nothing display clear exclude include");
            pN = nResults;

            // Size check (same as in Block 7).
            if (sieveMode == 1) {
                sizeWarning = sizeCheckWarning(pPxPerMm, pSievePhi, sieveInterval, "    [Partial] ");
                if (sizeWarning != "") {
                    if (askRedo(pImgHeader, sizeWarning) == 1) {
                        print("    [Partial] -> Redo: this image is processed again.");
                        close();
                        if (layerRepScaleFile == pFname) layerRepScaleSet = 0;
                        pd--;
                        continue;
                    }
                    print("    [Partial] -> Kept by the user.");
                }
            }
            prevPxPerMm   = pPxPerMm;   // reference for the next image
            prevScaleFile = pFname;
            layerTotalDetected += pN;
            print("    [Partial] Detected: " + pN + " particles");

            // ---- [P6] Per-particle filter + CSV append ----
            // R-value calculation MUST match the main flow (Block 4) and
            // option B exactly: Wadell roundness approximated from circularity
            // and aspect ratio via a 6th-order polynomial correction.
            pValid = 0;
            pExclMaj = 0;
            pExclAR = 0;
            for (pj = 0; pj < pN; pj++) {
                pMajor_px = getResult("Major",    pj);
                pMinor_px = getResult("Minor",    pj);
                pAri      = getResult("AR",       pj);
                pCi       = getResult("Circ.",    pj);
                pArea_px  = getResult("Area",     pj);
                pPerim_px = getResult("Perim.",   pj);
                pFeret    = getResult("Feret",    pj);
                pMinFeret = getResult("MinFeret", pj);

                if (pMajor_px < 100) { pExclMaj++; continue; }
                if (pAri > 10)       { pExclAR++;  continue; }

                pDarith = (pMajor_px + pMinor_px) / (2 * pPxPerMm);
                pDgeo   = sqrt(pMajor_px * pMinor_px) / pPxPerMm;
                pDFmin  = pMinFeret / pPxPerMm;
                pDFmax  = pFeret    / pPxPerMm;

                pCar = 0.826261     + 0.337479     * pAri
                     - 0.335455     * pow(pAri, 2)
                     + 0.103642     * pow(pAri, 3)
                     - 0.0155562    * pow(pAri, 4)
                     + 0.00114582   * pow(pAri, 5)
                     - 0.0000330834 * pow(pAri, 6);
                pRval = pCi + (0.913 - pCar);

                pValid++;
                if (sieveMode == 1) {
                    pRow = layerLabel + "," + pFname + "," + pValid + "," +
                        d2s(pSievePhi, 2) + "," + d2s(pPxPerMm, 4) + "," +
                        d2s(pArea_px, 2) + "," + d2s(pPerim_px, 4) + "," +
                        d2s(pMajor_px, 4) + "," + d2s(pMinor_px, 4) + "," +
                        d2s(pDarith, 4) + "," + d2s(pDgeo, 4) + "," +
                        d2s(pDFmin, 4) + "," + d2s(pDFmax, 4) + "," +
                        d2s(pCi, 6) + "," + d2s(pAri, 4) + "," + d2s(pRval, 6);
                } else {
                    pRow = layerLabel + "," + pFname + "," + pValid + "," +
                        d2s(pPxPerMm, 4) + "," +
                        d2s(pArea_px, 2) + "," + d2s(pPerim_px, 4) + "," +
                        d2s(pMajor_px, 4) + "," + d2s(pMinor_px, 4) + "," +
                        d2s(pDarith, 4) + "," + d2s(pDgeo, 4) + "," +
                        d2s(pDFmin, 4) + "," + d2s(pDFmax, 4) + "," +
                        d2s(pCi, 6) + "," + d2s(pAri, 4) + "," + d2s(pRval, 6);
                }
                File.append(pRow, layerCSVPath);
            }
            layerTotalValid         += pValid;
            layerExcludedMajorCount += pExclMaj;
            layerExcludedARCount    += pExclAR;
            recordImage(pFname, pN, pValid, pExclMaj, pExclAR, scaleRecord(pSievePhi, pPxPerMm));
            print("    [Partial] Valid: " + pValid +
                  ", Excl major<100: " + pExclMaj +
                  ", Excl AR>10: " + pExclAR);

            close();
        }  // end for (pd) deferred images

        // --- Finalize the pending sample ---
        // Manual zero-padding (IJ.pad and ternary operator are not reliably
        // available in IJM, per the main-flow timestamp code).
        getDateAndTime(p_yr, p_mo, p_dw, p_dm, p_hr, p_mi, p_se, p_ms);
        p_mm = p_mo + 1;
        if (p_mm < 10) { p_mm_s = "0" + d2s(p_mm, 0); } else { p_mm_s = d2s(p_mm, 0); }
        if (p_dm < 10) { p_dd_s = "0" + d2s(p_dm, 0); } else { p_dd_s = d2s(p_dm, 0); }
        if (p_hr < 10) { p_hh_s = "0" + d2s(p_hr, 0); } else { p_hh_s = d2s(p_hr, 0); }
        if (p_mi < 10) { p_mi_s = "0" + d2s(p_mi, 0); } else { p_mi_s = d2s(p_mi, 0); }
        layerTimestamp = d2s(p_yr, 0) + "/" + p_mm_s + "/" + p_dd_s +
                         " " + p_hh_s + ":" + p_mi_s;

        if (pAllResolved == 1) {
            // All deferred images re-analyzed: clear marker, mark complete.
            clearPendingMarker(layerLabel, nativeSep);
            reshootDone = 1;
            print("  -> Partial re-analysis complete. Marker cleared.");
        } else {
            // Some images still missing: rewrite marker with the leftovers.
            clearPendingMarker(layerLabel, nativeSep);
            pLeftLines = split(pStillDeferred, "\n");
            for (pl = 0; pl < pLeftLines.length; pl++) {
                if (pLeftLines[pl] != "") {
                    addPendingImage(layerLabel, pLeftLines[pl], nativeSep);
                }
            }
            reshootDone = 2;
            reshootLaterList     = reshootLaterList     + "  " + layerLabel + "\n";
            reshootLaterFileList = reshootLaterFileList +
                "  [" + layerLabel + "]\n" + pStillDeferred;
            print("  -> Some images still pending; marker updated.");
        }

        // Accumulate into Summary only when fully resolved (reshootDone == 1).
        if (reshootDone == 1) {
            totalDetectedGlobal += layerTotalDetected;
            totalValidGlobal    += layerTotalValid;
            summaryNewRows = summaryNewRows + layerLabel + "," +
                layerTotalDetected + "," + layerTotalValid + "," +
                layerExcludedMajorCount + "," + layerExcludedARCount + "," +
                layerTimestamp + "," +
                "\"" + layerRepScaleStr + "\"" + "\n";
            if (layerLabelsList == "") {
                layerLabelsList = layerLabel;
            } else {
                layerLabelsList = layerLabelsList + "|" + layerLabel;
            }
            sampleStatsList = sampleStatsList +
                layerLabel + "|" + sIdx + "|" +
                layerTotalDetected + "|" + layerTotalValid + "|" +
                layerExcludedMajorCount + "|" + layerExcludedARCount + "\n";
        }

        writeMethods(layerLabel, reshootDone);
        opaqueGrains = runGrainType;   // back to the setting of this run

        // Skip the normal full-folder while loop for this sample.
        continue;
    }  // end if (pendingActive == 1)  -- Block 4P

    while (reshootDone == 0) {

    print("");
    if (layerLabel != layerInputName) {
        print("Sample '" + layerInputName + "' -> output as '" + layerLabel + "':");
    } else {
        print("Sample '" + layerInputName + "':");
    }
    print("------------------------------------------------------------");

    // sievePhi is reset to 0 at the start of each sample.
    // The actual input dialog runs per image in Block 4 (after the image is opened),
    // so the user can see the image and filename before entering the value.
    // The field is empty for every image, so that a value left over from the
    // previous image cannot be accepted by mistake.
    sievePhi = 0;

    // Create layer output folder for PNG
    // All path separators use nativeSep (extracted from inputDir) to avoid
    // mixed-slash paths on Windows where File.makeDirectory() can fail silently.
    layerOutputDir = outputDir + layerLabel + nativeSep;
    if (!File.isDirectory(outputDir + layerLabel)) {
        File.makeDirectory(outputDir + layerLabel);
    }

    // Open layer-specific CSV
    layerCSVPath = outputDir + "Particle_R_" + layerLabel + ".csv";
    layerFileOut = File.open(layerCSVPath);
    // Column layout differs by mode:
    //   sieveMode == 0 (normal):  FolderName,FileName,ParticleID,Scale_pxPerMm,...
    //   sieveMode == 1 (sieve):   FolderName,FileName,ParticleID,sieve_phi,Scale_pxPerMm,...
    if (sieveMode == 1) {
        print(layerFileOut, "FolderName,FileName,ParticleID,sieve_phi," +
            "Scale_pxPerMm," +
            "Area_px2,Perimeter_px,Major_px,Minor_px," +
            "D_arith_mm,D_geo_mm,D_Feret_min_mm,D_Feret_max_mm," +
            "Circ_I,AR_I,R");
    } else {
        print(layerFileOut, "FolderName,FileName,ParticleID," +
            "Scale_pxPerMm," +
            "Area_px2,Perimeter_px,Major_px,Minor_px," +
            "D_arith_mm,D_geo_mm,D_Feret_min_mm,D_Feret_max_mm," +
            "Circ_I,AR_I,R");
    }

    imageRecords = "";   // new pass: start the image records again

    // Layer-level statistics
    layerTotalDetected = 0;
    layerTotalValid = 0;
    layerExcludedMajorCount = 0;
    layerExcludedARCount = 0;

    // Representative scale for Particle_R_Summary.csv.
    // Recorded from the first image in the folder (layerRepScaleSet flag).
    // Format stored: "X cm = Y px (100 px = Z cm)"
    layerRepScaleSet = 0;
    layerRepScaleFile = "";   // image that layerRepScaleStr was taken from
    layerRepScaleStr = "N/A";

    // Per-folder log capture: record log content length at folder start.
    // At folder end, take the substring after this position to obtain
    // a log snippet containing only this folder's messages.
    // getInfo("log") returns the full Log window content as a string.
    layerLogStart = lengthOf(getInfo("log"));

    // Per-folder reshoot recommendation list.
    // Filled inside the image loop when an image's major<100 exclusion rate
    // is at or above reshootThreshold. Used after the image loop to show a
    // dialog and to write Reshoot_<folder>.txt.
    //
    // Two parallel variables:
    //   reshootList        -- full list; written to Reshoot_*.txt (all files).
    //   reshootListDisplay -- capped at maxFilesInDialog; shown in Phase 1 dialog.
    //   reshootDisplayCount -- how many files have been added to the display list.
    reshootList         = "";
    reshootListDisplay  = "";
    reshootDisplayCount = 0;
    reshootCount        = 0;

    // Per-folder review list (Detected == 0 images).
    // Same dual-variable pattern as reshootList / reshootListDisplay.
    reviewList          = "";
    reviewListDisplay   = "";
    reviewDisplayCount  = 0;
    reviewCount         = 0;

    // Structured per-image data for the Phase 2 per-image review dialog.
    // One entry per flagged image (reshoot or review), format:
    //   "fname|detected|valid|exclMajor|exclAR|flagType\n"
    // flagType: "reshoot" (high major<100 rate) or "review" (Detected=0).
    // Populated in Block 7 (review) and the reshoot check in Block 8.
    // Reset here so each re-analysis pass starts with a clean list.
    // Note: pipe (|) is used as delimiter because commas are already
    // forbidden in filenames (security filter, Block 4).
    flaggedImageData = "";

    // Per-sample full-image record (all processed images, not just flagged).
    // Same field layout as flaggedImageData minus the flagType column:
    //   "fname|detected|valid|exclMajor|exclAR\n"
    // Used by Phase 1 option B (timestamp-based partial re-analysis) to look
    // up an image's previous contribution to layer counters when the user
    // replaces a file that was NOT originally flagged. Without this record,
    // the subtraction step before re-analysis would lose those counts.
    allImageData = "";


    // ========== Block 4: Image file loop ==========

    fileList = getFileList(layerDir);
    imageTotal = countImages(layerDir);   // for the progress display
    imageNo    = 0;
    for (i = 0; i < fileList.length; i++) {
        fname = fileList[i];
        flower = toLowerCase(fname);

        // Filter image files
        if (!endsWith(flower, ".jpg") && !endsWith(flower, ".jpeg") &&
            !endsWith(flower, ".tif") && !endsWith(flower, ".tiff") &&
            !endsWith(flower, ".bmp") && !endsWith(flower, ".png")) continue;

        // Security: reject file names that could cause CSV injection or path traversal.
        if (indexOf(fname, ",") >= 0) {
            print("  WARNING: Skipping '" + fname +
                  "': commas are not allowed in image file names.");
            continue;
        }
        if (indexOf(fname, "..") >= 0) {
            print("  WARNING: Skipping '" + fname +
                  "': '..' sequence is not allowed in image file names.");
            continue;
        }
        if (indexOf(fname, "|") >= 0) {
            print("  WARNING: Skipping '" + fname +
                  "': pipe character '|' is not allowed in image file names.");
            continue;
        }

        imageNo++;
        imgHeader = progressText(imageNo, imageTotal, s + 1, nSelected, layerLabel, fname);
        print("  Processing: [" + imageNo + "/" + imageTotal + "] " + fname);
        open(layerDir + fname);

        // Verify that the image was successfully opened
        if (nImages == 0) {
            print("  WARNING: Failed to open " + fname + " - skipping.");
            continue;
        }

        // ========== Block 4 (sieve_phi): Per-image sieve class input ==========
        // Runs after the image is open so the user can see it on screen.
        // The filename is shown in the dialog title and body to prevent entry errors.
        // The field is always empty at first: a value left over from the previous
        // image could be accepted by mistake.
        if (sieveMode == 1) {
            sievePhiOK = 0;
            while (sievePhiOK == 0) {
                Dialog.create("Sieve Class - " + fname);
                Dialog.addMessage(
                    imgHeader + "\n\n" +
                    "From which sieve were the particles in this image collected?\n" +
                    "Enter the phi value of the sieve (fine-grained end = sieve_phi):\n" +
                    "(e.g. -3.00, 0.00, 2.50)");
                Dialog.addString("sieve_phi", "", 8);
                Dialog.show();
                sievePhi = readPhi(Dialog.getString());

                // Validate: must be a finite number.
                // d2s() converts NaN/Infinity to string for reliable detection
                // (same pattern as scale calibration below).
                sievePhiStr = d2s(sievePhi, 6);
                if (indexOf(sievePhiStr, "NaN") >= 0 ||
                    indexOf(sievePhiStr, "Inf") >= 0) {
                    showMessage("Invalid Input",
                        "Please enter a valid number for phi.\n" +
                        "(e.g. -3.00, 0.00, 2.50)");
                    sievePhi = 0;
                    continue;  // -> while: retry dialog
                }

                // Confirm: show derived grain-size class boundaries
                sieveLower = sievePhi - sieveInterval;
                sieveMid   = sievePhi - sieveInterval / 2;
                Dialog.create("Confirm Sieve Class - " + fname);
                Dialog.addMessage(
                    imgHeader + "\n\n" +
                    "Grain-size class: " + d2s(sieveLower, 2) + " phi  to  " +
                                           d2s(sievePhi, 2)   + " phi\n" +
                    "Median grain size in this bin: " + d2s(sieveMid, 2)   + " phi\n\n" +
                    "Is this correct?");
                Dialog.addRadioButtonGroup("",
                    newArray("Yes", "Redo"),
                    2, 1, "Yes");
                Dialog.show();
                sieveConfirmLabel = Dialog.getRadioButton();
                if (sieveConfirmLabel == "Yes") {
                    sievePhiOK = 1;
                }
            }
        }

        // ========== NEW Block: Per-Image Scale Calibration ==========
        // Two-level loop structure:
        //   Outer loop (calibrationOK): reference length selection
        //   Inner loop (lineOK):        line drawing and confirmation only
        // This allows retrying the line without repeating reference length selection.
        //
        // Note: waitForUser's Cancel button terminates the macro (ImageJ spec).
        //       This cannot be controlled from within the macro.
        isEmptyImage  = 0;
        calibrationOK = 0;
        pxPerMm = 0;
        pixelLength = 0;
        micronPerPx = 0;

        while (calibrationOK == 0) {
            // --- Outer loop: reference length selection ---
            Dialog.create("Scale Calibration - " + fname);
            Dialog.addMessage(imgHeader + "\n\n" +
                "Check the image and select the reference length of the scale bar:");
            Dialog.addRadioButtonGroup("Reference length",
                newArray("15 cm", "12 cm", "10 cm", "5 cm", "2 cm", "1 cm", "Other",
                         "No particles in this image (skip analysis)"), 8, 1, lastRefChoice);
            Dialog.addString("Custom length in cm (overrides radio button; leave blank if not used):",
                lastRefOtherStr);
            Dialog.show();

            chosenRef       = Dialog.getRadioButton();
            lastRefOtherStr = Dialog.getString();

            // Empty-class branch: the user declares this image contains no
            // particles. Honored only when the custom length field is blank
            // (a custom length implies normal analysis).
            if (lastRefOtherStr == "" &&
                chosenRef == "No particles in this image (skip analysis)") {
                if (getBoolean("Record this image as an EMPTY sieve class (no particles)?\n\n" +
                               "Binarization and particle analysis will be skipped,\n" +
                               "and this image will be recorded with zero particles.")) {
                    isEmptyImage  = 1;
                    calibrationOK = 1;   // exit the calibration loop
                    continue;            // while: calibrationOK == 1 -> loop exits
                } else {
                    continue;            // declined: re-show the reference length dialog
                }
            }

            // Commit the chosen reference length as the new default, but never
            // store the empty option as the carried-over default (otherwise the
            // next image would default to "empty").
            if (chosenRef != "No particles in this image (skip analysis)") {
                lastRefChoice = chosenRef;
            }

            // If a value is entered, it overrides the radio button selection.
            if (lastRefOtherStr != "") {
                refLengthCm = parseFloat(lastRefOtherStr);
                // Validate: must be a positive finite number.
                // d2s() converts NaN/Infinity to string for reliable detection
                // in IJM, where NaN arithmetic behavior is not guaranteed.
                refLengthCmStr = d2s(refLengthCm, 6);
                if (indexOf(refLengthCmStr, "NaN") >= 0 ||
                    indexOf(refLengthCmStr, "Inf") >= 0 ||
                    refLengthCm <= 0) {
                    showMessage("Invalid Input",
                        "Custom length must be a positive number (e.g. 10.5).\n" +
                        "Entered: '" + lastRefOtherStr + "'\n\n" +
                        "Please enter the length in cm and try again.");
                    lastRefOtherStr = "";  // clear invalid input before retrying
                    continue;  // -> outer loop: back to reference length selection
                }
            } else if (lastRefChoice == "15 cm") {
                refLengthCm = 15;
            } else if (lastRefChoice == "12 cm") {
                refLengthCm = 12;
            } else if (lastRefChoice == "10 cm") {
                refLengthCm = 10;
            } else if (lastRefChoice == "5 cm") {
                refLengthCm = 5;
            } else if (lastRefChoice == "2 cm") {
                refLengthCm = 2;
            } else if (lastRefChoice == "1 cm") {
                refLengthCm = 1;
            } else {
                refLengthCm = 10;  // fallback: should not reach here
            }

            refLengthMm = refLengthCm * 10;

            // --- Inner loop: line drawing and confirmation ---
            // "continue" here returns to waitForUser, not to reference length selection.
            lineOK = 0;
            while (lineOK == 0) {
                run("Select None");  // Clear any previous line before user draws
                setTool("line");
                // waitForUser uses JTextArea (plain text); HTML is not rendered.
                // Target length is shown in the title bar (visually distinct)
                // and repeated with >>> <<< emphasis in the body.
                waitForUser(
                    "Scale Calibration  -  " + refLengthCm + " cm (" + refLengthMm + " mm)" +
                    "  ***  Do NOT click Cancel  ***",
                    ">>> " + refLengthCm + " cm (" + refLengthMm + " mm) <<<\n\n" +
                    "Please draw a straight line over the scale bar.\n\n" +
                    "1. Draw a line using the Line tool.\n" +
                    "2. Click OK when finished.\n" +
                    "   (To change reference length: click OK without drawing,\n" +
                    "    then select 'Change reference length' below.)\n\n" +
                    "*** WARNING: Clicking Cancel or pressing Escape will terminate the macro. ***\n" +
                    "*** To retry, click OK and select 'Redo' in the next dialog. ***\n\n" +
                    imgHeader);

                // Validate: must be a straight line (type 5)
                if (selectionType() != 5) {
                    // No line drawn -> ask whether to retry or change reference length
                    Dialog.create("No Line Detected");
                    Dialog.addMessage(imgHeader + "\n\n" +
                        "No straight line was detected.\n" +
                                      "Please choose an action:");
                    Dialog.addRadioButtonGroup("",
                        newArray("Retry - draw the line again",
                                 "Change reference length"),
                        2, 1, "Retry - draw the line again");
                    Dialog.show();
                    action = Dialog.getRadioButton();

                    if (action == "Retry - draw the line again") {
                        continue;  // -> inner loop: back to waitForUser
                    } else {
                        lineOK = -1;  // signal to exit inner loop without confirming
                        continue;    // skip getLine() and Confirm dialog below;
                                     // inner loop re-checks lineOK==0 (false) and exits
                    }
                }

                // Get line endpoints (Method A)
                getLine(x1, y1, x2, y2, lineWidth);
                pixelLength = sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));

                pxPerMm = pixelLength / refLengthMm;
                micronPerPx = 1000.0 / pxPerMm;

                // Confirmation dialog
                // Redo returns 2 levels back to reference length selection,
                // because changing the reference length is often the actual fix
                // for a mis-drawn line (e.g., line drawn across wrong tick marks).
                Dialog.create("Confirm Calibration");
                // 100 px threshold is shown explicitly as it is the exclusion criterion in the paper.
                Dialog.addMessage(
                    imgHeader + "\n\n" +
                    ">> " + refLengthMm + " mm = " + d2s(pixelLength, 1) + " px\n" +
                    d2s(pxPerMm, 3) + " px/mm\n" +
                    compareScaleText(pxPerMm, prevPxPerMm, prevScaleFile) +
                    "(1 px = " + d2s(micronPerPx, 2) + " um)\n" +
                    "100 px = " + d2s(100 / pxPerMm, 3) + " mm  (excl. threshold: major < 100 px)\n\n" +
                    "Is this calibration acceptable?");
                Dialog.addRadioButtonGroup("",
                    newArray("OK - proceed",
                             "Redo - restart calibration from reference length"),
                    2, 1, "OK - proceed");
                Dialog.show();

                confirm = Dialog.getRadioButton();
                if (confirm == "OK - proceed") {
                    lineOK = 1;        // exit inner loop
                    calibrationOK = 1; // exit outer loop
                } else {
                    // Redo: exit inner loop without setting calibrationOK,
                    // so outer loop returns to reference length selection.
                    lineOK = -1;
                }
            }
        }

        // Empty-class short-circuit: the user declared this image has no
        // particles. Skip scale logging, label/scale removal (Block 5),
        // binarization + PNG save (Block 6), and particle analysis (Block 7/8).
        // No particle rows are written; R_Stat detects the empty class from the
        // absence of particle data (phi_with_particles). This is kept separate
        // from the Detected==0 review flag, so genuine failures are still caught.
        if (isEmptyImage == 1) {
            print("    Declared EMPTY (no particles): " + fname);
            emptyCount++;
            // Record a zero contribution for this image so the timestamp-based
            // partial re-analysis (Phase 1 option B) can subtract it correctly.
            allImageData = allImageData + fname + "|0|0|0|0\n";
            close();
            continue;  // image loop -> next file
        }

        // Reset custom length field to blank after each image
        // to prevent accidental carryover to the next image.
        lastRefOtherStr = "";

        // Log scale calibration result.
        // "100 px = X cm" is shown explicitly because 100 px is the major-axis
        // exclusion threshold: if this value is large, particles smaller than
        // that physical size are excluded from analysis.
        print("    Scale: " + d2s(refLengthCm, 6) + " cm = " +
              d2s(pixelLength, 1) + " px" +
              "  |  100 px = " + d2s(100.0 / pxPerMm / 10.0, 4) + " cm");

        // Record the first image's scale as the folder representative.
        // All images in a folder are normally photographed at the same zoom,
        // so the first image's calibration is representative of the folder.
        if (layerRepScaleSet == 0) {
            layerRepScaleStr =
                d2s(refLengthCm, 4) + " cm = " +
                d2s(pixelLength, 1) + " px" +
                " (100 px = " + d2s(100.0 / pxPerMm / 10.0, 4) + " cm)";
            layerRepScaleSet = 1;
            layerRepScaleFile = fname;
        }


        // ========== Block 5: Label/scale bar removal ==========
        // Clear the line selection left over from scale calibration.
        run("Select None");

        // --- Fill color = background gray (method A) ---
        // Filling removed regions with pure white (255) creates an artificial
        // bright cluster. On images whose background is medium-gray (not
        // blown-out white), this pulls the global Otsu threshold upward so that
        // the dark grains end up on the same side as the background and vanish from
        // the mask. Filling with the background's own representative gray keeps the
        // cleared regions indistinguishable from the background, so Otsu
        // separates only the dark grains.
        //
        // 8-bit conversion is moved here (before removal) so the histogram
        // measurement and the fill both operate on the same 8-bit data.
        // bgGray = most frequent value among the BRIGHT pixels (>= 128),
        // which excludes the dark grains and label/scale-bar ink.
        if (bitDepth() != 8) run("8-bit");
        getHistogram(bgHistVals, bgHistCounts, 256);
        bgGray     = 200;   // fallback if no bright cluster is found
        bgMaxCount = 0;
        for (bgK = 128; bgK < 256; bgK++) {
            if (bgHistCounts[bgK] > bgMaxCount) {
                bgMaxCount = bgHistCounts[bgK];
                bgGray     = bgK;
            }
        }
        print("    Fill color (background): " + bgGray);

        // Set both background and foreground to the background gray once per image,
        // so "Fill" and "Clear" both produce the background color regardless of how
        // the operation is interpreted.
        setBackgroundColor(bgGray, bgGray, bgGray);
        setForegroundColor(bgGray, bgGray, bgGray);
        setTool("rectangle");

        selectionDone = 0;
        selectionCount = 0;
        // Snapshot stack: stores image IDs of pre-fill duplicates.
        // Allows multiple-level Undo (one Redo per fill).
        snapshotIDs = newArray(0);

        while (selectionDone == 0) {
            waitForUser(
                "Remove Label and Scale Bar  -  " + fname +
                "  ***  Do NOT click Cancel  ***",
                removalMessage(imgHeader));

            type = selectionType();
            // Valid types: 0=Rectangle, 2=Polygon, 3=Freehand
            // (Oval excluded intentionally)

            // Pattern C: Invalid selection tool used
            // -> show error and loop back to waitForUser (no "Continue?" dialog)
            if (type != -1 && type != 0 && type != 2 && type != 3) {
                showMessage("Error",
                    "Invalid selection type.\n" +
                    "Please use Rectangle, Polygon, or Freehand tool.\n" +
                    "Try again.");
                continue;
            }

            // Pattern A: Valid selection -> erase it
            if (type == 0 || type == 2 || type == 3) {
                // Save snapshot BEFORE fill (for multi-level Redo).
                // "Select None" is called first so that Duplicate copies
                // the ENTIRE image, not just the selected region.
                // "Restore Selection" then recovers the selection for Fill.
                currentID = getImageID();
                run("Select None");
                run("Duplicate...", "title=snap_" + d2s(selectionCount + 1, 0));
                snapID = getImageID();
                setLocation(-9999, 0);  // Move snapshot window off-screen (avoids workspace clutter)
                snapshotIDs = Array.concat(snapshotIDs, snapID);
                selectImage(currentID);

                // Restore the selection and fill
                run("Restore Selection");
                run("Fill", "slice");
                run("Select None");
                selectionCount++;
                print("    Filled selection " + selectionCount);

                // Pattern A: 3-choice dialog (Redo available after fill)
                Dialog.create("Continue?");
                Dialog.addMessage(imgHeader + "\n\n" +
                    "Finish object exclusion and proceed to binarization?");
                Dialog.addRadioButtonGroup("",
                    newArray("Yes - proceed to binarization",
                             "No - select another object",
                             "Redo - undo last fill and reselect"),
                    3, 1, "No - select another object");
                Dialog.show();
                ans = Dialog.getRadioButton();

                if (ans == "Yes - proceed to binarization") {
                    selectionDone = 1;
                } else if (ans == "Redo - undo last fill and reselect") {
                    lastSnapID = snapshotIDs[snapshotIDs.length - 1];

                    // Guard: verify snapshot still exists
                    if (!isOpen(lastSnapID)) {
                        showMessage("Redo unavailable",
                            "The snapshot image is no longer available.\n" +
                            "Redo cannot be performed.");
                        continue;  // -> waitForUser: notify user and let them re-select
                    } else {
                        currentTitle = getTitle();
                        currentID = getImageID();

                        // Save working window position before closing
                        // so the restored snapshot can appear in the same place.
                        getLocationAndSize(wrkX, wrkY, wrkW, wrkH);

                        // Step 1: Rename snapshot FIRST (before closing working image)
                        //         to ensure an active image always exists.
                        selectImage(lastSnapID);
                        rename(currentTitle);

                        // Step 2: Close the current (filled) working image
                        selectImage(currentID);
                        close();

                        // Step 3: Bring the snapshot (now working image) to front
                        //         and move it on-screen to the saved position.
                        selectImage(lastSnapID);
                        setLocation(wrkX, wrkY);

                        // Remove from snapshot stack
                        snapshotIDs = Array.trim(snapshotIDs, snapshotIDs.length - 1);
                        selectionCount--;
                        print("    Redo: restored to state before fill " +
                              (selectionCount + 1));
                        continue;  // -> back to waitForUser
                    }
                }
                // "No" -> selectionDone remains 0 -> loop continues

            } else {
                // Pattern B: No selection (type == -1) -> ask proceed or continue
                // getBoolean produces a Yes/No dialog with no Cancel button.
                if (getBoolean(imgHeader + "\n\n" + "No selection detected.\n\nFinish object exclusion and proceed to binarization?")) {
                    selectionDone = 1;
                }
                // "No" -> selectionDone remains 0 -> loop continues
            }
        }

        // Clean up any remaining snapshots (no longer needed after Block 5)
        for (k = 0; k < snapshotIDs.length; k++) {
            if (isOpen(snapshotIDs[k])) {
                selectImage(snapshotIDs[k]);
                close();
            }
        }


        // ========== Block 6: Binarization + PNG save ==========

        // Convert to 8-bit if needed
        if (bitDepth() != 8) {
            run("8-bit");
        }

        // Midpoint threshold + 3 x 3 median (see binarizeGrains)
        binarizeGrains(bgGray, "    ");

        // Save as PNG
        dotIndex = lastIndexOf(fname, ".");
        baseName = substring(fname, 0, dotIndex);
        pngName = baseName + ".png";
        pngPath = layerOutputDir + pngName;
        saveMask(pngPath);
        print("    Saved PNG: " + pngName);


        // ========== Block 7: Analyze Particles ==========

        run("Invert");
        setThreshold(1, 255);

        run("Analyze Particles...",
            "show=Nothing display clear exclude include");
        n = nResults;

        // Compare the grain size with the sieve class before anything is
        // recorded. "Redo" closes the image and repeats the same file.
        if (sieveMode == 1) {
            sizeWarning = sizeCheckWarning(pxPerMm, sievePhi, sieveInterval, "    ");
            if (sizeWarning != "") {
                if (askRedo(imgHeader, sizeWarning) == 1) {
                    print("    -> Redo: this image is processed again.");
                    close();
                    if (layerRepScaleFile == fname) layerRepScaleSet = 0;
                    i--;
                    imageNo--;
                    continue;
                }
                print("    -> Kept by the user.");
            }
        }
        // Accepted: the next image is compared with this calibration.
        // An image that is redone never becomes the reference.
        prevPxPerMm   = pxPerMm;
        prevScaleFile = fname;
        layerTotalDetected += n;
        print("    Detected: " + n + " particles");

        // Review check: if no particles were detected, flag for review.
        // This may indicate a failure in particle acquisition
        // (e.g., incorrect thresholding, blank image, or wrong folder).
        if (n == 0) {
            reviewList = reviewList +
                "  " + fname + "  (Detected=0, Valid=0)\n";
            reviewCount++;
            if (reviewDisplayCount < maxFilesInDialog) {
                reviewListDisplay = reviewListDisplay +
                    "  " + fname + "  (Detected=0, Valid=0)\n";
                reviewDisplayCount++;
            }
            // flaggedImageData format (extended with exclAR field):
            //   "fname|detected|valid|exclMajor|exclAR|flagType\n"
            // For review entries, all numeric fields are 0.
            flaggedImageData = flaggedImageData + fname + "|0|0|0|0|review\n";
            print("    ** Review required: no particles detected (Detected=0, Valid=0)");
        }


        // ========== Block 8: Per-particle processing ==========

        validInFile = 0;
        // Per-image counters for excluded particles.
        //   imgExcludedMajor: major<100 exclusions (resolution-related; drives reshoot flag).
        //   imgExcludedAR   : AR>10 exclusions    (shape-related; informational only).
        // Both are written to logs, dialogs (Phase 1/Phase 2), and flaggedImageData
        // so downstream re-analysis can recover the per-image counts exactly.
        imgExcludedMajor = 0;
        imgExcludedAR    = 0;
        for (j = 0; j < n; j++) {
            major = getResult("Major", j);
            minor = getResult("Minor", j);
            ari = getResult("AR", j);
            ci = getResult("Circ.", j);
            area = getResult("Area", j);
            perim = getResult("Perim.", j);
            feret = getResult("Feret", j);
            minFeret = getResult("MinFeret", j);

            // Filtering (consistent with R_calculator.ijm)
            if (major < 100) {
                layerExcludedMajorCount++;
                imgExcludedMajor++;
                continue;
            }
            if (ari > 10) {
                layerExcludedARCount++;
                imgExcludedAR++;
                continue;
            }

            // Diameter calculation (mm unit)
            D_arith_mm = (major + minor) / (2 * pxPerMm);
            D_geo_mm = sqrt(major * minor) / pxPerMm;
            D_Feret_min_mm = minFeret / pxPerMm;
            D_Feret_max_mm = feret / pxPerMm;

            // R value calculation
            car = 0.826261 + 0.337479*ari - 0.335455*pow(ari,2) +
                  0.103642*pow(ari,3) - 0.0155562*pow(ari,4) +
                  0.00114582*pow(ari,5) - 0.0000330834*pow(ari,6);
            r = ci + (0.913 - car);

            validInFile++;
            layerTotalValid++;
            // totalValidGlobal is accumulated in Block 8.3, after the while loop completes.
            // Adding it here would cause double-counting on re-process passes (reshootDone == 0).

            // Write to CSV
            // All numeric values formatted with d2s() for consistency.
            // sieve_phi column (col 4) is present only when sieveMode == 1.
            if (sieveMode == 1) {
                print(layerFileOut,
                    layerLabel + "," + fname + "," + validInFile + "," +
                    d2s(sievePhi, 2) + "," +
                    d2s(pxPerMm, 4) + "," +
                    d2s(area, 2) + "," + d2s(perim, 4) + "," +
                    d2s(major, 4) + "," + d2s(minor, 4) + "," +
                    d2s(D_arith_mm, 4) + "," + d2s(D_geo_mm, 4) + "," +
                    d2s(D_Feret_min_mm, 4) + "," + d2s(D_Feret_max_mm, 4) + "," +
                    d2s(ci, 6) + "," + d2s(ari, 4) + "," + d2s(r, 6)
                );
            } else {
                print(layerFileOut,
                    layerLabel + "," + fname + "," + validInFile + "," +
                    d2s(pxPerMm, 4) + "," +
                    d2s(area, 2) + "," + d2s(perim, 4) + "," +
                    d2s(major, 4) + "," + d2s(minor, 4) + "," +
                    d2s(D_arith_mm, 4) + "," + d2s(D_geo_mm, 4) + "," +
                    d2s(D_Feret_min_mm, 4) + "," + d2s(D_Feret_max_mm, 4) + "," +
                    d2s(ci, 6) + "," + d2s(ari, 4) + "," + d2s(r, 6)
                );
            }
        }

        print("    Valid: " + validInFile + " particles");
        recordImage(fname, n, validInFile, imgExcludedMajor, imgExcludedAR,
                    scaleRecord(sievePhi, pxPerMm));

        // Per-image breakdown of excluded particles (major<100, AR>10).
        // Shown with both count and percentage of detected particles.
        // n > 0 guard avoids division by zero for review images (Detected=0).
        if (n > 0) {
            print("    Excl (major<100): " + imgExcludedMajor +
                  "  (" + d2s(100.0 * imgExcludedMajor / n, 1) + "%)");
            print("    Excl (AR>10)    : " + imgExcludedAR +
                  "  (" + d2s(100.0 * imgExcludedAR / n, 1) + "%)");
        }

        // Reshoot recommendation check (per image).
        // Rate is based on major<100 exclusions only, since that criterion
        // reflects lens zoom adequacy (resolution-related).
        // AR>10 exclusions are shape-related and not addressable by re-shooting.
        if (n > 0) {
            imgExcRate = 100 * imgExcludedMajor / n;
            if (imgExcRate >= reshootThreshold) {
                imgARRate = 100.0 * imgExcludedAR / n;
                reshootList = reshootList +
                    "  " + fname + "\n" +
                    "      detected=" + n + ",  valid=" + validInFile + "\n" +
                    "      excl major<100=" + imgExcludedMajor +
                    "  (" + d2s(imgExcRate, 1) + "%)," +
                    "  excl AR>10=" + imgExcludedAR +
                    "  (" + d2s(imgARRate, 1) + "%)\n";
                reshootCount++;
                // Dialog display: compact one-line format (fits screen height).
                //   "fname  det=N valid=N excl=N(XX.X%)"
                // The full multi-line breakdown stays in reshootList (Log window
                // + Reshoot_*.txt).
                if (reshootDisplayCount < maxFilesInDialog) {
                    reshootListDisplay = reshootListDisplay +
                        "  " + fname +
                        "   det=" + n +
                        "  valid=" + validInFile +
                        "  excl=" + imgExcludedMajor +
                        " (" + d2s(imgExcRate, 1) + "%)\n";
                    reshootDisplayCount++;
                }
                // flaggedImageData format (extended with exclAR field):
                //   "fname|detected|valid|exclMajor|exclAR|flagType\n"
                // The exclAR field allows Phase 2 to display AR>10 stats and
                // to subtract the exact contribution during re-analysis,
                // rather than computing it from the identity
                //   detected = exclMajor + exclAR + valid
                // (which fails when re-analysis changes those counts).
                flaggedImageData = flaggedImageData +
                    fname + "|" + n + "|" + validInFile + "|" +
                    imgExcludedMajor + "|" + imgExcludedAR + "|reshoot\n";
                print("    Flagged for reshoot (major<100 rate = " +
                      d2s(imgExcRate, 1) + "%)");
            }
        }

        // Append this image's per-image contribution to allImageData.
        // Recorded for EVERY processed image (flagged or not) so that Phase 1
        // option B's timestamp-based partial re-analysis can correctly subtract
        // an image's contribution from layer counters, even when the user
        // replaces a file that was not flagged.
        allImageData = allImageData +
            fname + "|" + n + "|" + validInFile + "|" +
            imgExcludedMajor + "|" + imgExcludedAR + "\n";

        close();
    }

    // Close layer CSV
    File.close(layerFileOut);

    // totalDetectedGlobal / totalValidGlobal are accumulated in Block 8.3 (reshootDone == 1 only).
    // Adding them here would cause double-counting on re-process passes (reshootDone == 0).

    // Record end-of-sample timestamp (computed here so each sample gets its own
    // completion time, not the macro start time).
    // Note: getDateAndTime() returns month as 0-based (Jan=0), so +1 is required.
    // Zero-padding uses if/else; IJ.pad() and ternary operator (?:) are not reliably
    // available in macro language.
    getDateAndTime(ts_year, ts_month, ts_dow, ts_day, ts_hour, ts_min, ts_sec, ts_msec);
    ts_mm  = ts_month + 1;
    if (ts_mm < 10) { ts_mm_s = "0" + d2s(ts_mm, 0); } else { ts_mm_s = d2s(ts_mm, 0); }
    if (ts_day < 10) { ts_dd_s = "0" + d2s(ts_day, 0); } else { ts_dd_s = d2s(ts_day, 0); }
    if (ts_hour < 10) { ts_hh_s = "0" + d2s(ts_hour, 0); } else { ts_hh_s = d2s(ts_hour, 0); }
    if (ts_min < 10) { ts_mi_s = "0" + d2s(ts_min, 0); } else { ts_mi_s = d2s(ts_min, 0); }
    layerTimestamp = d2s(ts_year, 0) + "/" + ts_mm_s + "/" + ts_dd_s + " " + ts_hh_s + ":" + ts_mi_s;

    // Layer summary.
    // Each excluded row also shows its percentage of detected particles
    // (matches the per-image breakdown above for visual consistency).
    // If layerTotalDetected is 0, the percentages are omitted.
    print("");
    print("Summary for '" + layerLabel + "':");
    print("  Detected        : " + layerTotalDetected);
    if (layerTotalDetected > 0) {
        layerValidPct  = 100.0 * layerTotalValid          / layerTotalDetected;
        layerMajorPct  = 100.0 * layerExcludedMajorCount  / layerTotalDetected;
        layerARPct     = 100.0 * layerExcludedARCount     / layerTotalDetected;
        print("  Valid           : " + layerTotalValid +
              "  (" + d2s(layerValidPct, 1) + "%)");
        print("  Excl (major<100): " + layerExcludedMajorCount +
              "  (" + d2s(layerMajorPct, 1) + "%)");
        print("  Excl (AR>10)    : " + layerExcludedARCount +
              "  (" + d2s(layerARPct, 1) + "%)");
    } else {
        print("  Valid           : " + layerTotalValid);
        print("  Excl (major<100): " + layerExcludedMajorCount);
        print("  Excl (AR>10)    : " + layerExcludedARCount);
    }
    if (reshootCount > 0) {
        print("  Reshoot flagged : " + reshootCount + " image(s)");
    }
    if (emptyCount > 0) {
        print("  Declared empty (no particles): " + emptyCount + " image(s)");
    }
    print("");

    // ----- Block 8.1: Per-folder log text file -----
    // Capture the log content added during this folder by taking the substring
    // from layerLogStart to the current end of the log.
    // Saved as Log_<folderName>.txt in output_R_Scale/.
    fullLog = getInfo("log");
    folderLogText = substring(fullLog, layerLogStart, lengthOf(fullLog));
    logFilePath = outputDir + "Log_" + layerLabel + ".txt";
    File.saveString(folderLogText, logFilePath);
    print("Log saved: Log_" + layerLabel + ".txt");

    // ----- Block 8.2: Reshoot / Review dialog (Two-phase design) -----
    //
    // PHASE 1: Folder-level summary + action selection
    //   Displays all flagged images (reshoot and/or review) with overall stats,
    //   then asks the user to choose one of three folder-level actions:
    //     A. Review each flagged image individually  -> Phase 2
    //     B. Re-analyze folder now
    //        -> waitForUser (threshold adjustment) + reshootDone = 0
    //     C. Stop here - re-photograph later
    //        -> reshootDone = 2, added to reshootLaterList; all flagged images
    //           are deferred (same as choosing C for each of them in Phase 2)
    //
    // Note: "Replace image(s) and re-analyze now" (former option B) has been
    // removed. That workflow is now covered by startup partial re-analysis
    // (Block 4P): replace the image, then re-run R_Scale to pick it up.
    //
    // PHASE 2: Per-image OK / defer decision (one image at a time)
    //   Iterates through flaggedImageData (populated in Blocks 7 and 8).
    //   For each flagged image:
    //     "OK - Accept as-is"               -> image accepted, loop continues
    //     "Re-photograph later"             -> anyDeferred = 1, loop continues
    //   After all images are reviewed:
    //     anyDeferred == 1 -> reshootDone = 2, add to reshootLaterList
    //     anyDeferred == 0 -> reshootDone = 1 (normal completion)
    //
    //   Rationale for continuing the loop even after anyDeferred == 1:
    //   The user can see all flagged images before the folder is deferred.
    //   A note is shown on subsequent images if deferral has already been triggered.
    //
    // Reshoot_<folderName>.txt is saved before both phases (common to all paths).
    //
    // Note: "Re-analyze" and "Replace" are kept at the folder level (Phase 1)
    // because re-analysis always re-processes the entire folder, not individual
    // images. Per-image decisions (Phase 2) are therefore limited to OK vs defer.

    if (reshootCount > 0 || reviewCount > 0) {

        // Save Reshoot_<folderName>.txt (common to all choices)
        reshootFileContent =
            "=== Reshoot / Review List - " + layerLabel + " ===\n";
        if (reshootCount > 0) {
            reshootFileContent = reshootFileContent +
                "\n--- Reshoot Recommended (major<100 rate >= " + reshootThreshold + "%) ---\n" +
                "Reason         : insufficient zoom during photography\n" +
                "Flagged images : " + reshootCount + "\n\n" +
                "Files:\n" + reshootList;
        }
        if (reviewCount > 0) {
            reshootFileContent = reshootFileContent +
                "\n--- Review Required (Detected=0, Valid=0) ---\n" +
                "Reason         : no particles detected; possible acquisition failure\n" +
                "                 (check thresholding, image content, or folder placement)\n" +
                "Flagged images : " + reviewCount + "\n\n" +
                "Files:\n" + reviewList;
        }
        reshootFileContent = reshootFileContent +
            "\n=== Folder Log ===\n" + folderLogText;
        reshootFilePath = outputDir + "Reshoot_" + layerLabel + ".txt";
        File.saveString(reshootFileContent, reshootFilePath);
        print("Reshoot/Review list saved: Reshoot_" + layerLabel + ".txt");

        // ============================================================
        // Phase 1 dispatcher
        // ============================================================
        // Two nested while loops control re-display behaviour:
        //
        //   Outer: while (phase1ReDisplay == 1)
        //     Re-shows the Phase 1 dialog when option B detects no
        //     replaced files via timestamp comparison, or when option
        //     B's partial re-analysis completes but some issues remain.
        //     The p1Msg is rebuilt each iteration so updated statistics
        //     are reflected when the dialog re-appears.
        //
        //   Inner: while (p1DialogDone == 0)
        //     Handles option E (Exit) with a confirmation prompt.
        //     Selecting E and declining the confirmation re-shows the
        //     dialog without setting phase1ReDisplay = 1.
        //
        // LIMITATION (ImageJ Macro Language):
        //   Clicking the dialog's Cancel button or the window close button (X)
        //   immediately aborts the macro without any confirmation. This cannot
        //   be intercepted in IJM. To exit with a confirmation prompt, always
        //   use option "E. Exit R_Scale" below instead of Cancel / X.
        phase1ReDisplay = 1;
        while (phase1ReDisplay == 1) {
        phase1ReDisplay = 0;

        // ---- Phase 1: Folder-level summary dialog (p1Msg) ----
        // Rebuilt inside the phase1ReDisplay loop so option B's partial
        // re-analysis can update layer counters / reshootList / reviewList
        // and have those changes reflected when the dialog re-appears.
        //
        // Overall section: detected -> valid -> excl (major<100) -> excl (AR>10),
        // each with absolute count and (when detected > 0) percentage.
        // Multi-line format mirrors the per-image breakdown for visual consistency.
        p1Msg = "Folder: " + layerLabel + "\n\n";
        p1Msg = p1Msg +
            "Overall:\n" +
            "  Detected        : " + layerTotalDetected + "\n";
        if (layerTotalDetected > 0) {
            p1ValidPct = 100.0 * layerTotalValid         / layerTotalDetected;
            p1MajorPct = 100.0 * layerExcludedMajorCount / layerTotalDetected;
            p1ARPct    = 100.0 * layerExcludedARCount    / layerTotalDetected;
            p1Msg = p1Msg +
                "  Valid           : " + layerTotalValid +
                "  (" + d2s(p1ValidPct, 1) + "%)\n" +
                "  Excl (major<100): " + layerExcludedMajorCount +
                "  (" + d2s(p1MajorPct, 1) + "%)\n" +
                "  Excl (AR>10)    : " + layerExcludedARCount +
                "  (" + d2s(p1ARPct, 1) + "%)\n";
        } else {
            p1Msg = p1Msg +
                "  Valid           : " + layerTotalValid + "\n" +
                "  Excl (major<100): " + layerExcludedMajorCount + "\n" +
                "  Excl (AR>10)    : " + layerExcludedARCount + "\n";
        }
        if (reshootCount > 0) {
            p1Msg = p1Msg +
                "\n[High major<100 exclusion - " + reshootCount + " image(s)]\n" +
                "Files:\n" + reshootListDisplay;
            if (reshootCount > maxFilesInDialog) {
                p1Msg = p1Msg +
                    "  ... and " + (reshootCount - maxFilesInDialog) +
                    " more -- see Log window (full list) \n";
            }
        }
        if (reviewCount > 0) {
            p1Msg = p1Msg +
                "\n[No particles detected - " + reviewCount + " image(s)]\n" +
                "Files:\n" + reviewListDisplay;
            if (reviewCount > maxFilesInDialog) {
                p1Msg = p1Msg +
                    "  ... and " + (reviewCount - maxFilesInDialog) +
                    " more -- see Log window (full list) \n";
            }
        }
        p1Msg = p1Msg + "\nFull list saved: Reshoot_" + layerLabel + ".txt";

        // Bring the Log window to the front so the user can review the full
        // per-image breakdown (all flagged files, with detected/valid/excl).
        // The Phase 1 dialog shows only the top maxFilesInDialog files inline
        // to stay within screen height; the Log holds the complete list.
        // isOpen("Log") guards against the rare case the Log was closed.
        if (isOpen("Log")) {
            selectWindow("Log");
        }

        p1DialogDone = 0;
        while (p1DialogDone == 0) {

        // ----------------------------------------------------------------
        // Phase 1 dialog layout (design 3: action buttons at the top)
        //
        // Component order:
        //   1. Exit warning + "Enter to confirm" hint  [header message]
        //   2. "How to proceed?" radio buttons         [always visible]
        //   3. Folder statistics + file list           [scrollable below]
        //
        // Putting the buttons near the top ensures they remain selectable
        // even when the statistics section pushes the dialog below the
        // screen edge. Press Enter (or click OK) to confirm the selection.
        // ----------------------------------------------------------------
        Dialog.create("Issues Found - " + layerLabel);

        Dialog.addMessage(
            "After selecting, click OK  or  press Enter to confirm.\n" +
            "(To exit R_Scale: click Cancel or press Escape.)");

        Dialog.addRadioButtonGroup("How would you like to proceed?",
            newArray(
                "A. Review each flagged image individually",
                "B. Re-analyze folder now  (adjust threshold first)",
                "C. Stop here - re-photograph later  (add to re-analysis list)"),
            3, 1, "A. Review each flagged image individually");

        Dialog.addMessage("\n" + p1Msg);

        Dialog.show();
        phase1Choice = Dialog.getRadioButton();
        p1DialogDone = 1;

        }  // end while (p1DialogDone == 0)

        if (phase1Choice == "B. Re-analyze folder now  (adjust threshold first)") {
            waitForUser(
                "Re-analyze Folder  ***  Do NOT click Cancel  ***",
                "The same images will be re-analyzed.\n\n" +
                "You may adjust ImageJ settings (e.g. threshold)\n" +
                "before the next run begins.\n\n" +
                "Click OK when ready to re-process.");
            // reshootDone remains 0 -> while loop continues
            print("  -> Re-analyzing folder as-is: '" + layerInputName + "'.");

        } else if (phase1Choice == "C. Stop here - re-photograph later  (add to re-analysis list)") {
            // Defer ALL flagged images (reshoot and review alike), exactly as if
            // "C" had been chosen for each of them in Phase 2. Images that were
            // not flagged keep their data. reshootDone = 2 keeps this incomplete
            // sample out of Summary.csv until the images are re-analyzed.
            reshootDone = 2;
            deferredFilesList = "";
            flaggedLines = split(flaggedImageData, "\n");
            for (k = 0; k < flaggedLines.length; k++) {
                if (flaggedLines[k] != "") {
                    parts = split(flaggedLines[k], "|");
                    deferredFilesList = deferredFilesList + "  " + parts[0] + "\n";
                }
            }
            reshootLaterList     = reshootLaterList     + "  " + layerLabel + "\n";
            reshootLaterFileList = reshootLaterFileList +
                "  [" + layerLabel + "]\n" + deferredFilesList;
            deferImages(layerLabel, deferredFilesList, nativeSep);
            print("  -> Stopped. Added to re-analysis list: " + layerLabel);

        } else {
            // "A. Review each flagged image individually" -> Phase 2
            //
            // Parse flaggedImageData into individual entries.
            // Format per entry: "fname|detected|valid|exclMajor|exclAR|flagType"
            // split() in IJM treats each character in the delimiter string
            // as a separate delimiter; "\n" splits on newline only.
            flaggedLines = split(flaggedImageData, "\n");
            nFlagged = 0;
            for (k = 0; k < flaggedLines.length; k++) {
                if (flaggedLines[k] != "") nFlagged++;
            }

            anyDeferred      = 0;
            deferredFilesList = "";  // collects individual file names deferred via C
            imgCounter       = 0;

            for (k = 0; k < flaggedLines.length; k++) {
                if (flaggedLines[k] == "") continue;
                imgCounter++;

                parts       = split(flaggedLines[k], "|");
                imgFname    = parts[0];
                imgDetected = parseInt(parts[1]);
                imgValid    = parseInt(parts[2]);
                imgExclMaj  = parseInt(parts[3]);
                imgExclAR   = parseInt(parts[4]);
                imgFlagType = parts[5];

                // Build per-image dialog message
                p2Msg =
                    "Flagged image " + imgCounter + " of " + nFlagged +
                    "    (Sample: " + layerLabel + ")\n\n" +
                    "File: " + imgFname + "\n\n";

                if (imgFlagType == "review") {
                    p2Msg = p2Msg +
                        "  Detected : 0\n" +
                        "  Valid    : 0";
                } else {
                    // reshoot: imgDetected > 0 is guaranteed
                    imgExcRate2   = 100.0 * imgExclMaj / imgDetected;
                    imgValidPct   = 100.0 * imgValid    / imgDetected;
                    imgExcARRate2 = 100.0 * imgExclAR  / imgDetected;
                    p2Msg = p2Msg +
                        "  Detected          : " + imgDetected + "\n" +
                        "  Valid             : " + imgValid +
                        "  (" + d2s(imgValidPct, 1) + "%)\n" +
                        "  Excl (major<100)  : " + imgExclMaj +
                        "  (" + d2s(imgExcRate2, 1) + "% of detected)\n" +
                        "  Excl (AR>10)      : " + imgExclAR +
                        "  (" + d2s(imgExcARRate2, 1) + "% of detected)";
                }

                if (anyDeferred == 1) {
                    p2Msg = p2Msg +
                        "\n\n(Note: a previous image in this sample was already\n" +
                        "marked for re-photography. This sample will be deferred\n" +
                        "regardless of this choice.)";
                }

                // Wrapped in a while loop: if "Exit R_Scale" is selected but
                // the user declines confirmation, the dialog re-appears.
                imgDialogDone = 0;
                while (imgDialogDone == 0) {

                // Option B (Re-analyze now) is available for all flagged image types:
                //   review  (Detected=0): re-analysis may detect particles missed
                //                         due to incorrect threshold or object masking.
                //   reshoot (high excl.): re-analysis with corrected scale calibration
                //                         or cleaner object removal may reduce exclusions.
                // Before re-analysis, the image's existing CSV rows are removed and
                // its contribution to layer counters is subtracted, so the new results
                // replace rather than add to the original data.
                // After B: dialog always re-shows with updated stats (imgDialogDone
                // is never set inside B). The user then picks A/B/C/D.
                Dialog.create(
                    "Image Review " + imgCounter + "/" + nFlagged +
                    " - " + layerLabel +
                    "   ***  Do NOT click Cancel  ***");
                Dialog.addMessage(p2Msg);
                Dialog.addRadioButtonGroup("Decision for this image:",
                    newArray(
                        "A. OK - Accept as-is",
                        "B. Re-analyze now  (redo scale + removal)",
                        "C. Re-photograph later  (add to re-analysis list)",
                        "D. Exit R_Scale"),
                    4, 1, "A. OK - Accept as-is");
                Dialog.show();
                imgChoice = Dialog.getRadioButton();

                if (imgChoice == "D. Exit R_Scale") {
                    if (getBoolean("Are you sure you want to quit R_Scale?\n\n" +
                                   "The current sample will not be saved to the summary.")) {
                        exit("R_Scale terminated by user.");
                    }
                    // Declined: imgDialogDone remains 0 -> dialog re-shown

                } else if (imgChoice ==
                        "B. Re-analyze now  (redo scale + removal)") {
                    // ================================================================
                    // Single-image re-analysis  (Block 8.2 Phase 2, Option B)
                    // ================================================================
                    // Re-opens the original image and runs:
                    //   [1] Scale calibration  (full reference-length + line loop)
                    //   [2] Object removal     (snapshot + Redo, same as Block 5)
                    //   [3] Binarization       (same as Block 6)
                    //   [4] Particle analysis  (same as Block 7)
                    //   [5] CSV append         (File.append to existing CSV)
                    //   [6] Counter update     (layerTotalDetected/Valid/Excl*)
                    //
                    // Variable suffix _r avoids overwriting outer-scope variables
                    // still referenced later (pxPerMm, sievePhi, j, n, etc.).
                    //
                    // Post-condition (v2):
                    //   Always: p2Msg updated with re-analysis results.
                    //           imgDialogDone remains 0 (dialog ALWAYS re-shown).
                    //           User then picks A/B/C/D for final decision.
                    // ================================================================

                    imgReanalysisPath = layerDir + imgFname;

                    if (!File.exists(imgReanalysisPath)) {
                        showMessage("Re-analysis Error",
                            "Original image not found:\n" + imgReanalysisPath +
                            "\n\nVerify the file is still in:\n" +
                            "input_R_Scale/" + layerInputName + "/");
                        // imgDialogDone remains 0 -> dialog re-shown

                    } else {

                        // ---- Pre-analysis: remove old data ----
                        // Subtract this image's original contribution from layer counters
                        // so re-analysis results replace rather than add to them.
                        // For review images (imgDetected == 0): all subtractions are 0.
                        //
                        // Previously imgExclAR_old was reconstructed via the identity
                        //   imgDetected = imgExclMaj + imgExclAR_old + imgValid
                        // but it is now stored directly as parts[4] (imgExclAR), so the
                        // subtraction uses that value exactly.
                        layerTotalDetected      -= imgDetected;
                        layerTotalValid         -= imgValid;
                        layerExcludedMajorCount -= imgExclMaj;
                        layerExcludedARCount    -= imgExclAR;

                        // Remove existing CSV rows for this image.
                        // Each row has the format: layerLabel,fname,particleID,...
                        // Commas are forbidden in filenames (Block 4 security filter),
                        // so "," + imgFname + "," is an unambiguous match.
                        // For review images, no rows exist; the filter is a no-op.
                        oldCsvContent = File.openAsString(layerCSVPath);
                        oldCsvLines   = split(oldCsvContent, "\n");
                        filteredCsv   = "";
                        for (li = 0; li < oldCsvLines.length; li++) {
                            if (oldCsvLines[li] == "") continue;
                            if (li == 0 ||
                                indexOf(oldCsvLines[li], "," + imgFname + ",") < 0) {
                                filteredCsv = filteredCsv + oldCsvLines[li] + "\n";
                            }
                        }
                        File.saveString(filteredCsv, layerCSVPath);
                        print("    [Re-analysis] Old data removed for: " + imgFname);

                        open(imgReanalysisPath);
                        reHeader = "Flagged image " + imgCounter + " of " + nFlagged +
                                   "   (Sample: " + layerLabel + ")\n" +
                                   "File: " + imgFname;

                        // ---- [1a] Sieve phi (sieveMode == 1 only) ----
                        // Identical to main flow (Block 4): same title/body,
                        // empty field at first, confirmation dialog with class bounds.
                        if (sieveMode == 1) {
                            sievePhiOK_r = 0;
                            sievePhiNew  = 0;  // set from the dialog below
                            while (sievePhiOK_r == 0) {
                                Dialog.create("Sieve Class - " + imgFname);
                                Dialog.addMessage(
                                    reHeader + "\n\n" +
                                    "From which sieve were the particles in this image collected?\n" +
                                    "Enter the phi value of the sieve (fine-grained end = sieve_phi):\n" +
                                    "(e.g. -3.00, 0.00, 2.50)");
                                Dialog.addString("sieve_phi", "", 8);
                                Dialog.show();
                                sievePhiNew = readPhi(Dialog.getString());

                                sievePhiStr_r = d2s(sievePhiNew, 6);
                                if (indexOf(sievePhiStr_r, "NaN") >= 0 ||
                                    indexOf(sievePhiStr_r, "Inf") >= 0) {
                                    showMessage("Invalid Input",
                                        "Please enter a valid number for phi.\n" +
                                        "(e.g. -3.00, 0.00, 2.50)");
                                    sievePhiNew = 0;
                                    continue;
                                }

                                sieveLower_r = sievePhiNew - sieveInterval;
                                sieveMid_r   = sievePhiNew - sieveInterval / 2;
                                Dialog.create("Confirm Sieve Class - " + imgFname);
                                Dialog.addMessage(
                                    reHeader + "\n\n" +
                                    "Grain-size class: " + d2s(sieveLower_r, 2) + " phi  to  " +
                                                           d2s(sievePhiNew, 2)   + " phi\n" +
                                    "Median grain size in this bin: " + d2s(sieveMid_r, 2) + " phi\n\n" +
                                    "Is this correct?");
                                Dialog.addRadioButtonGroup("",
                                    newArray("Yes", "Redo"),
                                    2, 1, "Yes");
                                Dialog.show();
                                if (Dialog.getRadioButton() == "Yes") {
                                    sievePhiOK_r = 1;
                                }
                            }
                        } else {
                            sievePhiNew = 0;
                        }

                        // ---- [1b] Scale calibration ----
                        // Identical to main flow (Block 5): same title/body,
                        // "Custom length in cm" overrides the radio button,
                        // previous reference length choice is inherited as default.
                        calibrationOK_r   = 0;
                        isEmpty_r         = 0;
                        lastRefChoice_r   = lastRefChoice;  // inherit last-used choice
                        lastRefOtherStr_r = "";

                        while (calibrationOK_r == 0) {

                            Dialog.create("Scale Calibration - " + imgFname);
                            Dialog.addMessage(
                                reHeader + "\n\n" +
                                "Check the image and select the reference length of the scale bar:");
                            Dialog.addRadioButtonGroup("Reference length",
                                newArray("15 cm","12 cm","10 cm",
                                         "5 cm", "2 cm", "1 cm","Other",
                                         "No particles in this image (skip analysis)"),
                                8, 1, lastRefChoice_r);
                            Dialog.addString(
                                "Custom length in cm (overrides radio button; leave blank if not used):",
                                lastRefOtherStr_r);
                            Dialog.show();
                            chosenRef_r       = Dialog.getRadioButton();
                            lastRefOtherStr_r = Dialog.getString();

                            // Empty-class branch: honored only when the custom
                            // length field is blank.
                            if (lastRefOtherStr_r == "" &&
                                chosenRef_r == "No particles in this image (skip analysis)") {
                                if (getBoolean("Record this image as an EMPTY sieve class (no particles)?\n\n" +
                                               "Binarization and particle analysis will be skipped,\n" +
                                               "and this image will be recorded with zero particles.")) {
                                    isEmpty_r       = 1;
                                    calibrationOK_r = 1;   // exit the calibration loop
                                    continue;              // while: calibrationOK_r == 1 -> exits
                                } else {
                                    continue;              // declined: re-show dialog
                                }
                            }

                            // Commit the chosen reference length, but never store
                            // the empty option as the carried-over default.
                            if (chosenRef_r != "No particles in this image (skip analysis)") {
                                lastRefChoice_r = chosenRef_r;
                            }

                            if (lastRefOtherStr_r != "") {
                                refLengthCm_r    = parseFloat(lastRefOtherStr_r);
                                refLengthCmStr_r = d2s(refLengthCm_r, 6);
                                if (indexOf(refLengthCmStr_r, "NaN") >= 0 ||
                                    indexOf(refLengthCmStr_r, "Inf") >= 0 ||
                                    refLengthCm_r <= 0) {
                                    showMessage("Invalid Input",
                                        "Custom length must be a positive number (e.g. 10.5).\n" +
                                        "Entered: '" + lastRefOtherStr_r + "'\n\n" +
                                        "Please enter the length in cm and try again.");
                                    lastRefOtherStr_r = "";
                                    continue;
                                }
                            } else if (lastRefChoice_r == "15 cm") { refLengthCm_r = 15;
                            } else if (lastRefChoice_r == "12 cm") { refLengthCm_r = 12;
                            } else if (lastRefChoice_r == "10 cm") { refLengthCm_r = 10;
                            } else if (lastRefChoice_r == "5 cm")  { refLengthCm_r = 5;
                            } else if (lastRefChoice_r == "2 cm")  { refLengthCm_r = 2;
                            } else if (lastRefChoice_r == "1 cm")  { refLengthCm_r = 1;
                            } else                                  { refLengthCm_r = 10; }

                            refLengthMm_r    = refLengthCm_r * 10;
                            lastRefOtherStr_r = "";  // reset for next outer iteration

                            lineOK_r = 0;
                            while (lineOK_r == 0) {
                                run("Select None");
                                setTool("line");
                                waitForUser(
                                    "Scale Calibration  -  " +
                                    refLengthCm_r + " cm (" + refLengthMm_r + " mm)" +
                                    "  ***  Do NOT click Cancel  ***",
                                    ">>> " + refLengthCm_r + " cm (" +
                                    refLengthMm_r + " mm) <<<\n\n" +
                                    "Draw a straight line over the scale bar.\n\n" +
                                    "1. Use the Line tool to draw the line.\n" +
                                    "2. Click OK when finished.\n" +
                                    "   (To change reference length: click OK without\n" +
                                    "    drawing, then select Change reference length.)\n\n" +
                                    "*** WARNING: Cancel/Escape terminates the macro. ***\n\n" +
                                    reHeader);

                                if (selectionType() != 5) {
                                    Dialog.create("No Line Detected");
                                    Dialog.addMessage(
                                        reHeader + "\n\n" +
                                        "No straight line was detected.\n" +
                                        "Please choose an action:");
                                    Dialog.addRadioButtonGroup("",
                                        newArray(
                                            "Retry - draw the line again",
                                            "Change reference length"),
                                        2, 1, "Retry - draw the line again");
                                    Dialog.show();
                                    action_r = Dialog.getRadioButton();
                                    if (action_r == "Retry - draw the line again") {
                                        continue;
                                    } else {
                                        lineOK_r = -1;
                                        continue;
                                    }
                                }

                                getLine(x1_r, y1_r, x2_r, y2_r, lw_r);
                                pixelLength_r = sqrt(
                                    pow(x2_r - x1_r, 2) + pow(y2_r - y1_r, 2));
                                pxPerMm_r     = pixelLength_r / refLengthMm_r;
                                micronPerPx_r = 1000.0 / pxPerMm_r;

                                Dialog.create("Confirm Calibration");
                                Dialog.addMessage(
                                    reHeader + "\n\n" +
                                    ">> " + refLengthMm_r + " mm = " +
                                    d2s(pixelLength_r, 1) + " px\n" +
                                    d2s(pxPerMm_r, 3) + " px/mm\n" +
                                    compareScaleText(pxPerMm_r, prevPxPerMm, prevScaleFile) +
                                    "(1 px = " + d2s(micronPerPx_r, 2) + " um)\n" +
                                    "100 px = " + d2s(100 / pxPerMm_r, 3) +
                                    " mm  (excl. threshold)\n\n" +
                                    "Is this calibration acceptable?");
                                Dialog.addRadioButtonGroup("",
                                    newArray(
                                        "OK - proceed",
                                        "Redo - restart from reference length"),
                                    2, 1, "OK - proceed");
                                Dialog.show();
                                confirm_r = Dialog.getRadioButton();
                                if (confirm_r == "OK - proceed") {
                                    lineOK_r       = 1;
                                    calibrationOK_r = 1;
                                } else {
                                    lineOK_r = -1;
                                }
                            }  // end while (lineOK_r == 0)

                        }  // end while (calibrationOK_r == 0)

                        // Empty-class branch for re-analysis: the user declared
                        // this image has no particles. The image's prior data was
                        // already removed and its counter contribution subtracted
                        // in the pre-analysis step above, so nothing is added back.
                        // Skip object removal, binarization, PNG save, and analysis.
                        if (isEmpty_r == 1) {
                            print("    [Re-analysis] Declared EMPTY (no particles): " + imgFname);
                            emptyCount++;

                            nNew         = 0;
                            validNew     = 0;
                            exclMajorNew = 0;
                            exclARNew    = 0;

                            // Update per-image tracking so a subsequent B pass
                            // subtracts the correct (zero) contribution.
                            imgDetected = 0;
                            imgValid    = 0;
                            imgExclMaj  = 0;
                            imgExclAR   = 0;

                            close();  // close the re-analyzed image

                            // Rebuild the dialog message to reflect the empty
                            // declaration, then let the dialog re-show for the
                            // final A/B/C/D decision (imgDialogDone stays 0).
                            p2Msg =
                                "Flagged image " + imgCounter + " of " + nFlagged +
                                "    (Sample: " + layerLabel + ")\n\n" +
                                "File: " + imgFname + "  [Declared EMPTY - no particles]\n\n" +
                                "  Detected : 0\n" +
                                "  Valid    : 0";
                            if (anyDeferred == 1) {
                                p2Msg = p2Msg +
                                    "\n\n(Note: a previous image in this sample was\n" +
                                    "already marked for re-photography. This sample\n" +
                                    "will be deferred regardless of this choice.)";
                            }
                            print("  -> Image '" + imgFname +
                                  "': declared empty (0 detected, 0 valid)." +
                                  " Dialog re-shown for final decision.");
                            // imgDialogDone remains 0 -> dialog re-shown

                        } else {

                        print("    [Re-analysis] Scale: " +
                              d2s(refLengthCm_r, 4) + " cm = " +
                              d2s(pixelLength_r, 1) + " px  |  100 px = " +
                              d2s(100.0 / pxPerMm_r / 10.0, 4) + " cm");
                        // Keep the summary's representative scale up to date.
                        if (layerRepScaleFile == imgFname) {
                            layerRepScaleStr =
                                d2s(refLengthCm_r, 4) + " cm = " +
                                d2s(pixelLength_r, 1) + " px" +
                                " (100 px = " + d2s(100.0 / pxPerMm_r / 10.0, 4) + " cm)";
                        }

                        // ---- [2] Object removal ----
                        // IDENTICAL behaviour to the main flow (Block 5):
                        //   - user encloses a region; clicking OK fills it white
                        //     via run("Fill", "slice")
                        //   - a snapshot is saved before each fill for multi-level Redo
                        //   - after each fill: 3-choice dialog (Yes / No / Redo)
                        //   - no selection: getBoolean (Yes / No, no Cancel)
                        // Variable prefix rRm_ avoids collisions with outer scope.
                        run("Select None");
                        // Fill color = background gray (method A); see Block 5.
                        if (bitDepth() != 8) run("8-bit");
                        getHistogram(bgHistVals_r, bgHistCounts_r, 256);
                        bgGray_r     = 200;   // fallback if no bright cluster
                        bgMaxCount_r = 0;
                        for (bgK_r = 128; bgK_r < 256; bgK_r++) {
                            if (bgHistCounts_r[bgK_r] > bgMaxCount_r) {
                                bgMaxCount_r = bgHistCounts_r[bgK_r];
                                bgGray_r     = bgK_r;
                            }
                        }
                        print("    [Re-analysis] Fill color (background): " + bgGray_r);
                        setBackgroundColor(bgGray_r, bgGray_r, bgGray_r);
                        setForegroundColor(bgGray_r, bgGray_r, bgGray_r);
                        setTool("rectangle");

                        selectionDone_r = 0;
                        rRm_selCount    = 0;
                        rRm_snapshotIDs = newArray(0);

                        while (selectionDone_r == 0) {
                            waitForUser(
                                "Remove Label and Scale Bar  -  " + imgFname +
                                "  ***  Do NOT click Cancel  ***",
                                removalMessage(reHeader));

                            type_r = selectionType();
                            // Valid types: 0=Rectangle, 2=Polygon, 3=Freehand.

                            // Pattern C: Invalid selection tool used -> error, loop back.
                            if (type_r != -1 && type_r != 0 &&
                                type_r != 2 && type_r != 3) {
                                showMessage("Error",
                                    "Invalid selection type.\n" +
                                    "Please use Rectangle, Polygon, or Freehand tool.\n" +
                                    "Try again.");
                                continue;
                            }

                            // Pattern A: Valid selection -> erase it.
                            if (type_r == 0 || type_r == 2 || type_r == 3) {
                                // Save snapshot BEFORE fill (for multi-level Redo).
                                rRm_curID = getImageID();
                                run("Select None");
                                run("Duplicate...", "title=rsnap_" +
                                    d2s(rRm_selCount + 1, 0));
                                rRm_snapID = getImageID();
                                setLocation(-9999, 0);  // off-screen
                                rRm_snapshotIDs = Array.concat(rRm_snapshotIDs, rRm_snapID);
                                selectImage(rRm_curID);

                                run("Restore Selection");
                                run("Fill", "slice");
                                run("Select None");
                                rRm_selCount++;
                                print("    [Re-analysis] Filled selection " + rRm_selCount);

                                // Pattern A: 3-choice dialog (Redo available after fill)
                                Dialog.create("Continue?");
                                Dialog.addMessage(
                                    reHeader + "\n\n" +
                                    "Finish object exclusion and proceed to analysis?");
                                Dialog.addRadioButtonGroup("",
                                    newArray("Yes - proceed to analysis",
                                             "No - select another object",
                                             "Redo - undo last fill and reselect"),
                                    3, 1, "No - select another object");
                                Dialog.show();
                                rRm_ans = Dialog.getRadioButton();

                                if (rRm_ans == "Yes - proceed to analysis") {
                                    selectionDone_r = 1;
                                } else if (rRm_ans == "Redo - undo last fill and reselect") {
                                    rRm_lastSnap = rRm_snapshotIDs[rRm_snapshotIDs.length - 1];
                                    if (!isOpen(rRm_lastSnap)) {
                                        showMessage("Redo unavailable",
                                            "The snapshot image is no longer available.\n" +
                                            "Redo cannot be performed.");
                                        continue;
                                    } else {
                                        rRm_curTitle = getTitle();
                                        rRm_curID2   = getImageID();
                                        getLocationAndSize(rRm_wx, rRm_wy, rRm_ww, rRm_wh);

                                        selectImage(rRm_lastSnap);
                                        rename(rRm_curTitle);
                                        selectImage(rRm_curID2);
                                        close();
                                        selectImage(rRm_lastSnap);
                                        setLocation(rRm_wx, rRm_wy);

                                        rRm_snapshotIDs = Array.trim(rRm_snapshotIDs,
                                            rRm_snapshotIDs.length - 1);
                                        rRm_selCount--;
                                        print("    [Re-analysis] Redo: restored to state before fill " +
                                              (rRm_selCount + 1));
                                        continue;
                                    }
                                }
                                // "No" -> selectionDone_r remains 0 -> loop continues

                            } else {
                                // Pattern B: No selection (type == -1)
                                // getBoolean: Yes/No dialog with no Cancel button.
                                if (getBoolean(reHeader + "\n\n" + "No selection detected.\n\n" +
                                    "Finish object exclusion and proceed to analysis?")) {
                                    selectionDone_r = 1;
                                }
                            }
                        }  // end while (selectionDone_r == 0)

                        // Clean up any remaining snapshots.
                        for (rRm_k = 0; rRm_k < rRm_snapshotIDs.length; rRm_k++) {
                            if (isOpen(rRm_snapshotIDs[rRm_k])) {
                                selectImage(rRm_snapshotIDs[rRm_k]);
                                close();
                            }
                        }
                        // Re-select the working image (front-most non-snapshot).
                        selectWindow(imgFname);
                        run("Select None");

                        // ---- [3] Binarization (same as Block 6) ----
                        if (bitDepth() != 8) run("8-bit");
                        binarizeGrains(bgGray_r, "    [Re-analysis] ");

                        // Save PNG (overwrites the first-pass file for this image)
                        dotIndex_r = lastIndexOf(imgFname, ".");
                        baseName_r = substring(imgFname, 0, dotIndex_r);
                        pngPath_r  = layerOutputDir + baseName_r + ".png";
                        saveMask(pngPath_r);
                        print("    [Re-analysis] Saved PNG: " + baseName_r + ".png");

                        // ---- [4] Particle analysis ----
                        run("Invert");
                        setThreshold(1, 255);
                        run("Analyze Particles...",
                            "show=Nothing display clear exclude include");
                        nNew = nResults;

                        // Size check: the next screen offers "B" again, so a
                        // message is enough here.
                        if (sieveMode == 1) {
                            sizeWarning = sizeCheckWarning(pxPerMm_r, sievePhiNew,
                                sieveInterval, "    [Re-analysis] ");
                            if (sizeWarning != "") {
                                showMessage("Check Scale and Sieve Class",
                                    "File: " + imgFname + "\n \n" + sizeWarning + "\n \n" +
                                    "To correct it, select B again on the next screen.");
                            }
                        }
                        layerTotalDetected += nNew;
                        print("    [Re-analysis] Detected: " + nNew + " particles");

                        // ---- [5] Per-particle filtering and CSV append ----
                        // File.append(string, path) appends one line to the already-
                        // closed Particle_R_*.csv without reopening it via File.open.
                        // "
" at the end of each string writes the line terminator.
                        validNew     = 0;
                        exclMajorNew = 0;
                        exclARNew    = 0;

                        for (jj = 0; jj < nNew; jj++) {
                            major_r    = getResult("Major",    jj);
                            minor_r    = getResult("Minor",    jj);
                            ari_r      = getResult("AR",       jj);
                            ci_r       = getResult("Circ.",    jj);
                            area_r     = getResult("Area",     jj);
                            perim_r    = getResult("Perim.",   jj);
                            feret_r    = getResult("Feret",    jj);
                            minFeret_r = getResult("MinFeret", jj);

                            if (major_r < 100) { exclMajorNew++; continue; }
                            if (ari_r   > 10)  { exclARNew++;    continue; }

                            D_arith_mm_r     = (major_r + minor_r) / (2 * pxPerMm_r);
                            D_geo_mm_r       = sqrt(major_r * minor_r) / pxPerMm_r;
                            D_Feret_min_mm_r = minFeret_r / pxPerMm_r;
                            D_Feret_max_mm_r = feret_r    / pxPerMm_r;

                            car_r = 0.826261     + 0.337479     * ari_r
                                  - 0.335455     * pow(ari_r, 2)
                                  + 0.103642     * pow(ari_r, 3)
                                  - 0.0155562    * pow(ari_r, 4)
                                  + 0.00114582   * pow(ari_r, 5)
                                  - 0.0000330834 * pow(ari_r, 6);
                            r_r = ci_r + (0.913 - car_r);

                            validNew++;

                            if (sieveMode == 1) {
                                File.append(
                                    layerLabel + "," + imgFname + "," +
                                    validNew + "," +
                                    d2s(sievePhiNew,      2) + "," +
                                    d2s(pxPerMm_r,        4) + "," +
                                    d2s(area_r,           2) + "," +
                                    d2s(perim_r,          4) + "," +
                                    d2s(major_r,          4) + "," +
                                    d2s(minor_r,          4) + "," +
                                    d2s(D_arith_mm_r,     4) + "," +
                                    d2s(D_geo_mm_r,       4) + "," +
                                    d2s(D_Feret_min_mm_r, 4) + "," +
                                    d2s(D_Feret_max_mm_r, 4) + "," +
                                    d2s(ci_r,             6) + "," +
                                    d2s(ari_r,            4) + "," +
                                    d2s(r_r,              6) + "\n",
                                    layerCSVPath);
                            } else {
                                File.append(
                                    layerLabel + "," + imgFname + "," +
                                    validNew + "," +
                                    d2s(pxPerMm_r,        4) + "," +
                                    d2s(area_r,           2) + "," +
                                    d2s(perim_r,          4) + "," +
                                    d2s(major_r,          4) + "," +
                                    d2s(minor_r,          4) + "," +
                                    d2s(D_arith_mm_r,     4) + "," +
                                    d2s(D_geo_mm_r,       4) + "," +
                                    d2s(D_Feret_min_mm_r, 4) + "," +
                                    d2s(D_Feret_max_mm_r, 4) + "," +
                                    d2s(ci_r,             6) + "," +
                                    d2s(ari_r,            4) + "," +
                                    d2s(r_r,              6) + "\n",
                                    layerCSVPath);
                            }
                        }  // end for (jj)

                        // ---- [6] Update layer-level counters ----
                        layerTotalValid         += validNew;
                        layerExcludedMajorCount += exclMajorNew;
                        layerExcludedARCount    += exclARNew;

                        recordImage(imgFname, nNew, validNew, exclMajorNew, exclARNew,
                                    scaleRecord(sievePhiNew, pxPerMm_r));
                        print("    [Re-analysis] Valid: " + validNew +
                              "  (excl major<100: " + exclMajorNew +
                              ",  excl AR>10: "     + exclARNew + ")");

                        close();  // close the re-analyzed image

                        // Update per-image tracking variables to reflect this
                        // re-analysis result.
                        // If the user selects D again, the pre-analysis subtraction
                        //   layerTotalDetected      -= imgDetected
                        //   layerTotalValid         -= imgValid
                        //   layerExcludedMajorCount -= imgExclMaj
                        //   layerExcludedARCount    -= imgExclAR
                        // must use the counts that were ADDED in this pass, not the
                        // original values from flaggedImageData (which remain in
                        // parts[] and are never refreshed automatically).
                        // Without this update, each additional D pass would subtract 0
                        // while adding new counts, causing cumulative over-counting.
                        imgDetected = nNew;
                        imgValid    = validNew;
                        imgExclMaj  = exclMajorNew;
                        imgExclAR   = exclARNew;

                        // Rebuild p2Msg with re-analysis results and re-show dialog.
                        // imgDialogDone is NOT set here regardless of nNew.
                        // The user chooses the final action (A/B/C/D) after seeing
                        // the updated stats.
                        if (nNew > 0) {
                            imgExcRate_r   = 100.0 * exclMajorNew / nNew;
                            imgValidPct_r  = 100.0 * validNew     / nNew;
                            imgExcARRate_r = 100.0 * exclARNew    / nNew;
                            p2Msg =
                                "Flagged image " + imgCounter + " of " + nFlagged +
                                "    (Sample: " + layerLabel + ")\n\n" +
                                "File: " + imgFname + "  [Re-analyzed]\n\n" +
                                "  Detected          : " + nNew + "\n" +
                                "  Valid             : " + validNew +
                                "  (" + d2s(imgValidPct_r, 1) + "%)\n" +
                                "  Excl (major<100)  : " + exclMajorNew +
                                "  (" + d2s(imgExcRate_r, 1) + "% of detected)\n" +
                                "  Excl (AR>10)      : " + exclARNew +
                                "  (" + d2s(imgExcARRate_r, 1) + "% of detected)";
                        } else {
                            p2Msg =
                                "Flagged image " + imgCounter + " of " + nFlagged +
                                "    (Sample: " + layerLabel + ")\n\n" +
                                "File: " + imgFname + "  [Re-analyzed]\n\n" +
                                "  Detected : 0\n" +
                                "  Valid    : 0";
                        }
                        if (anyDeferred == 1) {
                            p2Msg = p2Msg +
                                "\n\n(Note: a previous image in this sample was\n" +
                                "already marked for re-photography. This sample\n" +
                                "will be deferred regardless of this choice.)";
                        }
                        print("  -> Image '" + imgFname + "': re-analyzed (" +
                              nNew + " detected, " + validNew + " valid)." +
                              " Dialog re-shown for final decision.");
                        // imgDialogDone remains 0 -> dialog re-shown

                        }  // end else (isEmpty_r == 0): normal re-analysis

                    }  // end if (File.exists(imgReanalysisPath))

                } else {
                    // A. OK - Accept as-is  or  C. Re-photograph later
                    imgDialogDone = 1;
                }

                }  // end while (imgDialogDone == 0)

                if (imgChoice == "C. Re-photograph later  (add to re-analysis list)") {
                    anyDeferred = 1;
                    // Record the specific file name for the detailed dialog at session end.
                    deferredFilesList = deferredFilesList + "  " + imgFname + "\n";
                    print("  -> Image '" + imgFname + "': deferred for re-photography.");
                } else if (imgChoice ==
                        "B. Re-analyze now  (redo scale + removal)") {
                    // Should not reach here: B never sets imgDialogDone = 1.
                    // The while loop only exits via A (OK) or C (Re-photograph).
                    // Guard: treat as accepted if somehow reached.
                    print("  -> Image '" + imgFname + "': accepted after re-analysis.");
                } else {
                    // A. OK - Accept as-is
                    print("  -> Image '" + imgFname + "': accepted as-is.");
                }
            }

            // Apply folder-level result based on per-image decisions
            if (anyDeferred == 1) {
                // PARTIAL DEFER (v3):
                // Instead of discarding the whole sample, keep the accepted
                // images' data and remove only the deferred images' rows/PNGs.
                // A PENDING_REANALYSIS.txt marker records the deferred filenames
                // so next session can re-analyze only those and merge with the
                // preserved data.
                //
                // reshootDone is set to 2 so Block 8.3 does NOT write this sample
                // to Summary.csv yet (the dataset is still incomplete).
                reshootDone = 2;
                reshootLaterList     = reshootLaterList     + "  " + layerLabel + "\n";
                reshootLaterFileList = reshootLaterFileList +
                    "  [" + layerLabel + "]\n" + deferredFilesList;

                // For each deferred image: remove its CSV rows + PNG, and add it
                // to the marker. deferredFilesList holds entries as "  <fname>\n".
                deferImages(layerLabel, deferredFilesList, nativeSep);
                print("  -> Partial defer: accepted images kept, " +
                      "deferred images marked for re-analysis: " + layerLabel);
            } else {
                reshootDone = 1;
                print("  -> All flagged images accepted as-is." +
                      " Sample treated as complete.");
            }
        }

        }  // end while (phase1ReDisplay == 1)

    } else {
        // No reshoot and no review issues: normal completion
        reshootDone = 1;
    }

    // ----- Block 8.2 post-processing: Re-save Log_*.txt -----
    // Block 8.1 saved the log before Phase 2 ran.
    // If the user chose Phase 2 option B (single-image re-analysis), the
    // "[Re-analysis] Detected/Valid/..." print statements were added to the
    // Log window AFTER Block 8.1 saved the file, so they were missing from
    // Log_*.txt.
    // Re-saving here ensures the complete per-folder log -- including all
    // Phase 2 B output -- is written to disk regardless of which path was taken.
    // For reshootDone == 0 (Phase 1 A re-analysis), the while loop continues
    // and Block 8.1 will save the log again on the next pass, so this extra
    // save is harmless in that case as well.
    fullLog = getInfo("log");
    folderLogText = substring(fullLog, layerLogStart, lengthOf(fullLog));
    File.saveString(folderLogText, logFilePath);

    // Settings and counts for the Methods section (1 = complete, 2 = deferred).
    if (reshootDone > 0) writeMethods(layerLabel, reshootDone);

    // ----- Block 8.3: Accumulate summary row -----
    // Accumulate into summaryNewRows only when reshootDone == 1 (normal completion).
    // reshootDone == 0 (re-process pass): result not yet final; do not accumulate.
    // reshootDone == 2 (stopped by user): incomplete data; do not accumulate.
    if (reshootDone == 1) {
        totalDetectedGlobal += layerTotalDetected;
        totalValidGlobal    += layerTotalValid;
        summaryNewRows = summaryNewRows + layerLabel + "," +
            layerTotalDetected + "," + layerTotalValid + "," +
            layerExcludedMajorCount + "," + layerExcludedARCount + "," +
            layerTimestamp + "," +
            "\"" + layerRepScaleStr + "\"" + "\n";
        if (layerLabelsList == "") {
            layerLabelsList = layerLabel;
        } else {
            layerLabelsList = layerLabelsList + "|" + layerLabel;
        }
        // sampleStatsList: used in Block 10 to show per-sample stats in review dialog.
        // Format: "label|sIdx|detected|valid|exclMajor|exclAR\n"
        // sIdx is stored so Redo mode can rebuild selectedIndices correctly.
        sampleStatsList = sampleStatsList +
            layerLabel + "|" + sIdx + "|" +
            layerTotalDetected + "|" + layerTotalValid + "|" +
            layerExcludedMajorCount + "|" + layerExcludedARCount + "\n";
    }

    print("");

    }  // end while (reshootDone == 0)
}  // end for (s = 0; s < nSelected; s++)


// ========== Block 9: Summary CSV ==========
// Append mode: preserve rows from previous runs.
// Header is written only when the file does not yet exist.
// File.saveString() overwrites the file in one shot with all accumulated content.
//
// On Redo passes, the Redo sample's old row was already removed from the CSV
// in Block 10.1 (deleteVersionOutput + row removal). summaryNewRows here
// contains only the freshly processed rows for this pass.

summaryPath   = outputDir + "Particle_R_Summary.csv";
summaryExists = File.exists(summaryPath);

if (summaryExists == 0) {
    finalContent = "FolderName,TotalDetected,TotalValid,ExcludedMajor,ExcludedAR,RunTimestamp,Scale_repr\n" +
                   summaryNewRows;
} else {
    existingContent = File.openAsString(summaryPath);
    finalContent = existingContent + summaryNewRows;
}

File.saveString(finalContent, summaryPath);


// ========== Block 10: Per-sample review and session control ==========

if (totalDetectedGlobal > 0) {
    globalExcRate = 100 * (totalDetectedGlobal - totalValidGlobal) / totalDetectedGlobal;
} else {
    globalExcRate = 0;
}

print("");
print("============================================================");
print("R_Scale Analysis Complete");
print("============================================================");
print("  Total detected : " + totalDetectedGlobal);
print("  Total valid    : " + totalValidGlobal);
print("  Exclusion rate : " + d2s(globalExcRate, 1) + "%");
print("");
print("Output files:");
labelParts = split(layerLabelsList, "|");
for (i = 0; i < labelParts.length; i++) {
    print("  Particle_R_" + labelParts[i] + ".csv");
}
print("  Particle_R_Summary.csv  (excluded particle counts per folder)");
print("  Location: " + outputDir);
print("============================================================");

// ---- Block 10.0: Session summary dialog ----
// Shows the overall result. User clicks OK to proceed to per-sample review.
//
// Three display cases:
//   (a) Normal: at least one sample completed (reshootDone == 1).
//       Show global totals + optional [Note] if some were also deferred.
//   (b) All deferred: every sample exited with reshootDone == 2.
//       totalDetectedGlobal == 0 because Block 8.3 skips deferred samples.
//       Do NOT show "0" totals (misleading); show deferred-only message instead.
//   (c) No samples completed and no defers (edge case): same as (b).

if (totalDetectedGlobal == 0 && lengthOf(reshootLaterList) > 0) {
    // Case (b): all samples were deferred.
    // The Re-Analysis Required dialog (Block 10.4) shows the full details,
    // so only a brief note is needed here.
    summaryDialogMsg =
        "Re-photography is scheduled for one or more images.\n\n" +
        "Analysis results will not be shown at this time.\n" +
        "Results will be output after all images have been\n" +
        "re-photographed and re-analyzed.";
} else {
    // Case (a): at least one sample completed normally.
    summaryDialogMsg =
        "Total detected : " + totalDetectedGlobal + "\n" +
        "Total valid    : " + totalValidGlobal + "\n" +
        "Exclusion rate : " + d2s(globalExcRate, 1) + "%";

    if (lengthOf(reshootLaterList) > 0) {
        // Some samples were also deferred.
        // Details are shown in the Re-Analysis Required dialog (Block 10.4).
        summaryDialogMsg = summaryDialogMsg +
            "\n\n[Note] One or more samples were deferred for re-photography.\n" +
            "The counts above reflect only samples that completed normally.";
    }
}

summaryDialogMsg = summaryDialogMsg + "\n\nClick OK to review each sample result.";

Dialog.create("R_Scale Analysis Complete");
Dialog.addMessage(summaryDialogMsg);
Dialog.show();

// ---- Block 10.1: Per-sample review loop ----
// Shows each sample's stats one at a time.
// User selects: OK / Re-process now / Re-shoot later.
//
// "Re-process now":
//   - deleteVersionOutput() removes the CSV and PNG folder.
//   - The row is also removed from Particle_R_Summary.csv so the
//     re-processed result (written in the next session pass) replaces it cleanly.
//   - sIdx is recorded in redoIndices for the next session pass.
//
// "Re-shoot later":
//   - deleteVersionOutput() removes the CSV and PNG folder.
//   - The row is removed from Particle_R_Summary.csv.
//   - layerLabel is added to reshootLaterList (shown at the very end).
//   - The sample is NOT added to redoIndices (no re-processing this session).

statLines = split(sampleStatsList, "\n");
for (sl = 0; sl < statLines.length; sl++) {
    if (lengthOf(statLines[sl]) == 0) continue;  // skip trailing empty line

    statFields = split(statLines[sl], "|");
    // statFields: [0]=label, [1]=sIdx, [2]=detected, [3]=valid, [4]=exclMajor, [5]=exclAR
    revLabel    = statFields[0];
    revSIdx     = statFields[1];
    revDetected = statFields[2];
    revValid    = statFields[3];
    revExclMaj  = statFields[4];
    revExclAR   = statFields[5];

    if (parseInt(revDetected) > 0) {
        revExcRate = 100.0 * (parseInt(revDetected) - parseInt(revValid)) /
                    parseInt(revDetected);
    } else {
        revExcRate = 0;
    }

    // Results are deleted only after a second confirmation. "Go back" returns
    // to this screen with all results kept.
    reviewDone = 0;
    while (reviewDone == 0) {
        Dialog.create("Review Sample - " + revLabel);
        Dialog.addMessage(
            "Sample   : " + revLabel + "\n" +
            "Detected : " + revDetected + "\n" +
            "Valid    : " + revValid + "\n" +
            "Excl (major<100) : " + revExclMaj + "\n" +
            "Excl (AR>10)     : " + revExclAR + "\n" +
            "Exclusion rate   : " + d2s(revExcRate, 1) + "%\n\n" +
            "How would you like to proceed?\n\n" +
            "Re-process now : Re-measure with the same images this session.\n" +
            "                 (e.g. calibration or object removal)\n" +
            "                 Result is deleted first.\n" +
            "Re-shoot later : The images need to be re-photographed.\n" +
            "                 Result is deleted; sample added to re-shoot list.");
        Dialog.addRadioButtonGroup("",
            newArray(
                "OK - no problem",
                "Re-process now  (re-measure with same images this session)",
                "Re-shoot later  (delete result, re-photograph before next run)"),
            3, 1, "OK - no problem");
        Dialog.show();
        reviewChoice = Dialog.getRadioButton();

        if (reviewChoice == "OK - no problem") {
            reviewDone = 1;
        } else {
            reviewDone = confirmDeletion(revLabel);
        }
    }

    if (reviewChoice == "Re-process now  (re-measure with same images this session)") {
        // Delete output files
        deleteVersionOutput(revLabel, nativeSep);
        print("Deleted output for re-processing: " + revLabel);

        // Remove the corresponding row from Particle_R_Summary.csv
        if (File.exists(summaryPath)) {
            csvContent = File.openAsString(summaryPath);
            csvLines   = split(csvContent, "\n");
            newCsv     = "";
            for (cl = 0; cl < csvLines.length; cl++) {
                // Remove lines whose first field (FolderName) matches revLabel.
                // Always retain the header line (starts with "FolderName,").
                if (startsWith(csvLines[cl], "FolderName,") ||
                    (!startsWith(csvLines[cl], revLabel + ",") &&
                     lengthOf(csvLines[cl]) > 0)) {
                    newCsv = newCsv + csvLines[cl] + "\n";
                }
            }
            File.saveString(newCsv, summaryPath);
        }

        // Add sIdx to redoIndices and continue the session loop
        if (redoIndices == "") {
            redoIndices = revSIdx;
        } else {
            redoIndices = redoIndices + "|" + revSIdx;
        }
        redoCount++;
        print("  -> Queued for re-processing (sIdx=" + revSIdx + ")");

    } else if (reviewChoice == "Re-shoot later  (delete result, re-photograph before next run)") {
        // Delete output files
        deleteVersionOutput(revLabel, nativeSep);
        print("Deleted output for re-shooting: " + revLabel);

        // Remove the corresponding row from Particle_R_Summary.csv
        if (File.exists(summaryPath)) {
            csvContent = File.openAsString(summaryPath);
            csvLines   = split(csvContent, "\n");
            newCsv     = "";
            for (cl = 0; cl < csvLines.length; cl++) {
                if (startsWith(csvLines[cl], "FolderName,") ||
                    (!startsWith(csvLines[cl], revLabel + ",") &&
                     lengthOf(csvLines[cl]) > 0)) {
                    newCsv = newCsv + csvLines[cl] + "\n";
                }
            }
            File.saveString(newCsv, summaryPath);
        }

        // Add to reshootLaterList (displayed at end of session)
        reshootLaterList     = reshootLaterList     + "  " + revLabel + "\n";
        // Block 10.1 defers the entire sample (all images); no individual
        // file names are available at this stage, so record folder-level only.
        reshootLaterFileList = reshootLaterFileList +
            "  [" + revLabel + "]  (all images in folder)\n";
        print("  -> Added to re-shoot later list: " + revLabel);

    }
    // else "OK - no problem": no action needed
}

// ---- Block 10.2: Session loop control ----
// If redoCount > 0, loop back to Block 3 to re-process the flagged samples.
// Otherwise, exit the session loop.
if (redoCount > 0) {
    print("");
    print("Re-processing " + redoCount + " sample(s) in next pass...");
    print("");
    // sessionDone remains 0 -> session loop continues
} else {
    sessionDone = 1;  // no Redo pending -> exit session loop
}

}  // end while (sessionDone == 0)  [session loop]


// ========== Block 10.3: Copy guidance (sieveMode == 1 only) ==========
// Shown only when ALL samples completed normally (reshootLaterList is empty).
// When defer samples exist, R_Stat guidance is included in Block 10.4 instead.
if (sieveMode == 1 && lengthOf(reshootLaterList) == 0) {
    parentDirTrim = substring(parentDir, 0, lengthOf(parentDir) - 1);
    lastSepIdx = lastIndexOf(parentDirTrim, "/");
    if (lastSepIdx == -1) lastSepIdx = lastIndexOf(parentDirTrim, "\\");
    rToolkitName = substring(parentDirTrim, lastSepIdx + 1);

    copyFileList = "";
    labelPartsGuid = split(layerLabelsList, "|");
    for (i = 0; i < labelPartsGuid.length; i++) {
        copyFileList = copyFileList + "  Particle_R_" + labelPartsGuid[i] + ".csv\n";
    }

    showMessage("Prepare for R_Stat",
        "To run R_Stat, please copy the following files\n\n" +
        "  from:  " + rToolkitName + nativeSep + "output_R_Scale" + nativeSep + "\n\n" +
        "  to:    " + rToolkitName + nativeSep + "input_R_Stat" + nativeSep + "\n\n" +
        "Files to copy:\n" +
        copyFileList + "\n" +
        "Once copied, run R_Stat.");
}


// ========== Block 10.4: Re-shoot later list ==========
// Unified dialog: combines the "re-photography required" notice,
// the specific file list, and the "do not run R_Stat yet" instruction.
// This replaces the previous three separate dialogs (Block 10.0 case(b),
// Block 10.3 R_Stat not ready, and the old Re-Analysis Required dialog).
if (lengthOf(reshootLaterList) > 0) {
    reanalysisPath = outputDir + "ReAnalysis_Required.txt";
    reanalysisContent =
        "=== Re-Analysis Required ===\n" +
        "The following images were flagged for re-shooting\n" +
        "and their output files have been deleted.\n\n" +
        "Steps:\n" +
        "  1. Re-photograph the images listed below.\n" +
        "  2. Replace the images in input_R_Scale/<folder>/.\n" +
        "  3. Re-run R_Scale and select the affected samples.\n" +
        "  4. Run R_Stat only after all samples are complete.\n\n" +
        "Images to re-photograph:\n" +
        reshootLaterFileList;
    File.saveString(reanalysisContent, reanalysisPath);

    showMessage("Re-Analysis Required",
        "The following image(s) require re-shooting.\n" +
        "Their output files have been deleted.\n\n" +
        reshootLaterFileList + "\n" +
        "Re-photograph, replace images in input_R_Scale/,\n" +
        "then re-run R_Scale.\n\n" +
        "Run R_Stat only after all samples have been\n" +
        "fully re-analyzed.\n\n" +
        "List saved as: ReAnalysis_Required.txt");
}


// ============================================================
// Helper functions
// ============================================================



// Populates verNames[] with all existing version names for sampleLabel.
// Checks base name, then _v2, _v3, ... sequentially (breaks on first gap).
// Returns the count of versions found.
function getVersionNames(sampleLabel, verNames) {
    count = 0;
    if (File.isDirectory(outputDir + sampleLabel) ||
        File.exists(outputDir + "Particle_R_" + sampleLabel + ".csv")) {
        verNames[count] = sampleLabel;
        count++;
    }
    for (v = 2; v <= 50; v++) {
        // Guard: stop if count would exceed array bounds.
        // verNames.length is set by the caller (52); leave last slot as safety margin.
        if (count >= verNames.length - 1) {
            v = 51;  // exit loop
        } else {
            vName = sampleLabel + "_v" + d2s(v, 0);
            if (File.isDirectory(outputDir + vName) ||
                File.exists(outputDir + "Particle_R_" + vName + ".csv")) {
                verNames[count] = vName;
                count++;
            } else {
                v = 51;  // no more versions; exit loop
            }
        }
    }
    return count;
}



// Deletes the PNG subfolder and per-sample CSV for a given version name.
// sep: native path separator (passed explicitly because nativeSep is a
//      global variable that may not be reliably accessible inside functions).
function deleteVersionOutput(versionName, sep) {
    folderPath = outputDir + versionName + sep;
    if (File.isDirectory(folderPath)) {
        files = getFileList(folderPath);
        for (f = 0; f < files.length; f++) {
            File.delete(folderPath + files[f]);
        }
        File.delete(folderPath);
    }
    csvPath = outputDir + "Particle_R_" + versionName + ".csv";
    if (File.exists(csvPath)) {
        File.delete(csvPath);
    }
    methodsPath = outputDir + "Methods_" + versionName + ".txt";
    if (File.exists(methodsPath)) {
        File.delete(methodsPath);
    }
}


// Removes rows for ONE image (imgFile) from a sample's Particle_R_*.csv,
// keeping the header and all other images' rows intact.
// Used by Re-shoot later (partial defer): the accepted images' data must
// survive so that only the deferred image is re-analyzed next session.
// Row match: ",imgFile," is unambiguous because commas are forbidden in
// filenames (Block 4 security filter). The header line (index 0) is always kept.
function removeImageRowsFromCSV(versionName, imgFile) {
    csvPath = outputDir + "Particle_R_" + versionName + ".csv";
    if (!File.exists(csvPath)) return;
    oldCsv   = File.openAsString(csvPath);
    oldLines = split(oldCsv, "\n");
    newCsv   = "";
    for (rc = 0; rc < oldLines.length; rc++) {
        if (oldLines[rc] == "") continue;
        if (rc == 0 || indexOf(oldLines[rc], "," + imgFile + ",") < 0) {
            newCsv = newCsv + oldLines[rc] + "\n";
        }
    }
    File.saveString(newCsv, csvPath);
}


// Deletes the binarized PNG for ONE image from a sample's output subfolder,
// keeping all other images' PNGs intact. The PNG filename is the image's
// base name (extension replaced with .png), matching how it was saved.
// sep: native path separator (see deleteVersionOutput).
function deleteImagePNG(versionName, imgFile, sep) {
    dotIdx = lastIndexOf(imgFile, ".");
    if (dotIdx < 0) {
        baseName = imgFile;
    } else {
        baseName = substring(imgFile, 0, dotIdx);
    }
    pngPath = outputDir + versionName + sep + baseName + ".png";
    if (File.exists(pngPath)) {
        File.delete(pngPath);
    }
}


// ============================================================
// PENDING_REANALYSIS marker management
// ============================================================
// A sample folder is "pending re-analysis" when it contains deferred images
// (Re-shoot later) whose data has been removed from the CSV but whose accepted
// images' data is preserved. The marker file makes this state unambiguous:
//   - Its EXISTENCE means the sample is incomplete (not yet in Summary.csv).
//   - Its CONTENTS list the deferred image filenames (one per line) that must
//     be re-analyzed next session.
// The marker is stored inside the sample's output subfolder so it travels with
// the partial results. It is removed once all deferred images are re-analyzed.
//
// File location: output_R_Scale/<versionName>/PENDING_REANALYSIS.txt
// sep: native path separator (see deleteVersionOutput).

// Appends one deferred image filename to the sample's marker file, creating it
// if necessary. Each filename occupies one line. Duplicate guarding is not
// needed because each image is deferred at most once per session.
function addPendingImage(versionName, imgFile, sep) {
    folderPath = outputDir + versionName + sep;
    // The output subfolder normally exists (PNGs were saved there). If the
    // sample had no subfolder yet, create it so the marker has a home.
    if (!File.isDirectory(folderPath)) {
        File.makeDirectory(folderPath);
    }
    markerPath = folderPath + "PENDING_REANALYSIS.txt";
    File.append(imgFile, markerPath);
}

// Defers every image named in imageNames (one filename per line; leading and
// trailing spaces are ignored). For each image: its CSV rows and PNG are
// removed, and its name is added to the marker file. All other images of the
// sample keep their data. Used by Phase 1 option C and by Phase 2.
function deferImages(versionName, imageNames, sep) {
    nameLines = split(imageNames, "\n");
    for (dn = 0; dn < nameLines.length; dn++) {
        oneName = replace(nameLines[dn], "^ +", "");
        oneName = replace(oneName, " +$", "");
        if (oneName != "") {
            removeImageRowsFromCSV(versionName, oneName);
            dropImageRecord(oneName);
            deleteImagePNG(versionName, oneName, sep);
            addPendingImage(versionName, oneName, sep);
            print("    Deferred image '" + oneName +
                  "': CSV rows + PNG removed, marker updated.");
        }
    }
}

// Returns 1 if the sample has a pending-reanalysis marker, 0 otherwise.
function hasPendingMarker(versionName, sep) {
    markerPath = outputDir + versionName + sep + "PENDING_REANALYSIS.txt";
    if (File.exists(markerPath)) return 1;
    return 0;
}

// Removes the marker file once all deferred images have been re-analyzed.
function clearPendingMarker(versionName, sep) {
    markerPath = outputDir + versionName + sep + "PENDING_REANALYSIS.txt";
    if (File.exists(markerPath)) {
        File.delete(markerPath);
    }
}

// ============================================================
// Record for the Methods section (Methods_<sample>.txt)
// ============================================================
// The file has three parts:
//   [Record] settings and totals of the sample
//   [Images] one line per image
//   [Draft text] English text that can be edited and used in a paper
// The text is built from the values that were really used, so that it always
// agrees with the analysis. Folder paths are not recorded, because they can
// contain a user name.

// Name of a grain type (0 = standard, 1 = opaque grains only).
function grainTypeName(opaque) {
    if (opaque == 1) return "Opaque grains only";
    return "Standard";
}

// Removes the record of one image. File names never contain a comma.
function dropImageRecord(fileName) {
    recLines = split(imageRecords, "\n");
    kept = "";
    for (rl = 0; rl < recLines.length; rl++) {
        if (recLines[rl] != "" && startsWith(recLines[rl], fileName + ",") == 0) {
            kept = kept + recLines[rl] + "\n";
        }
    }
    imageRecords = kept;
}

// Adds the record of one image. An older record of the same image is replaced,
// so an image that is analyzed again is counted once.
//   extra : additional columns, starting with a comma ("" if none)
function recordImage(fileName, detected, valid, exclMajor, exclAR, extra) {
    dropImageRecord(fileName);
    imageRecords = imageRecords + fileName + "," +
        lastCut + "," + lastOtsu + "," + lastBackground + "," +
        detected + "," + valid + "," + exclMajor + "," + exclAR + extra + "\n";
}

// ------------------------------------------------------------
// readPhi(phiText)
//   Converts the text typed for sieve_phi into a number.
//   phiText : text from the dialog, e.g. "-1.0"
//   Returns NaN if the field is empty or is not a plain number, so that the
//   caller shows "Invalid Input" and asks again.
// ------------------------------------------------------------
function readPhi(phiText) {
    phiText = replace(phiText, " ", "");
    if (matches(phiText, "[-+]?([0-9]+[.]?[0-9]*|[.][0-9]+)")) {
        return parseFloat(phiText);
    }
    return NaN;
}

// Additional columns of R_Scale: sieve class (phi) and scale (px per mm).
// The sieve class is NA when no sieve analysis is used.
function scaleRecord(phi, scale) {
    if (sieveMode == 1) return "," + d2s(phi, 2) + "," + d2s(scale, 4);
    return ",NA," + d2s(scale, 4);
}

// Reads Methods_<sample>.txt of a pending sample: restores imageRecords and
// returns the grain type used so far. Returns 0 (standard) without a file.
function loadMethods(versionName) {
    imageRecords = "";
    savedType    = 0;
    methodsPath  = outputDir + "Methods_" + versionName + ".txt";
    if (File.exists(methodsPath)) {
        metLines = split(File.openAsString(methodsPath), "\n");
        inImages = 0;
        for (ml = 0; ml < metLines.length; ml++) {
            oneLine = replace(metLines[ml], "\r", "");
            if (startsWith(oneLine, "Grain type") &&
                indexOf(oneLine, "Opaque") >= 0) savedType = 1;
            if (startsWith(oneLine, "[")) inImages = 0;
            if (inImages == 1 && indexOf(oneLine, ",") > 0) {
                imageRecords = imageRecords + oneLine + "\n";
            }
            // The header line is skipped: reading starts on the next line.
            if (startsWith(oneLine, "FileName,")) inImages = 1;
        }
    }
    return savedType;
}

// Adds up one column of the image records.
//   column : 4 = detected, 5 = valid, 6 = excluded (major), 7 = excluded (AR)
function sumRecords(column) {
    total    = 0;
    recLines = split(imageRecords, "\n");
    for (rl = 0; rl < recLines.length; rl++) {
        if (recLines[rl] != "") {
            col   = split(recLines[rl], ",");
            total = total + parseInt(col[column]);
        }
    }
    return total;
}

// Writes Methods_<sample>.txt.
//   status : 1 = complete, 2 = some images are still to be re-photographed
function writeMethods(versionName, status) {
    // Totals over all images
    nImg = 0; sumDet = 0; sumVal = 0; sumMaj = 0; sumAR = 0;
    minCut = 256; maxCut = -1; minScale = 1e30; maxScale = -1;
    recLines = split(imageRecords, "\n");
    for (rl = 0; rl < recLines.length; rl++) {
        if (recLines[rl] != "") {
            col = split(recLines[rl], ",");
            nImg++;
            minCut = minOf(minCut, parseInt(col[1]));
            maxCut = maxOf(maxCut, parseInt(col[1]));
            sumDet += parseInt(col[4]);
            sumVal += parseInt(col[5]);
            sumMaj += parseInt(col[6]);
            sumAR  += parseInt(col[7]);
            if (col.length > 9) {
                minScale = minOf(minScale, parseFloat(col[9]));
                maxScale = maxOf(maxScale, parseFloat(col[9]));
            }
        }
    }

    // Particles in the CSV file: the number that is used for the statistics
    nCsv = 0;
    csvPath = outputDir + "Particle_R_" + versionName + ".csv";
    if (File.exists(csvPath)) {
        csvRows = split(File.openAsString(csvPath), "\n");
        for (cr = 1; cr < csvRows.length; cr++) {
            if (indexOf(csvRows[cr], ",") > 0) nCsv++;
        }
    }

    // Date
    getDateAndTime(mYear, mMonth, mDow, mDay, mHour, mMin, mSec, mMsec);
    mMonth++;
    mmStr = d2s(mMonth, 0); if (mMonth < 10) mmStr = "0" + mmStr;
    ddStr = d2s(mDay, 0);   if (mDay   < 10) ddStr = "0" + ddStr;

    // Wording of the threshold
    if (opaqueGrains == 1) {
        thrName = "Otsu level";
        thrText = "Images were binarized at the Otsu threshold (Otsu, 1979)\n" +
                  "and smoothed with a 3 x 3 median filter.";
    } else {
        thrName = "midpoint of the Otsu level and the background gray level";
        thrText = "Images were binarized at the midpoint between the Otsu threshold\n" +
                  "(Otsu, 1979) and the gray level of the background, and smoothed with a\n" +
                  "3 x 3 median filter.";
    }
    thrRange = "";
    if (nImg > 0) {
        thrRange = ", " + minCut;
        if (maxCut > minCut) thrRange = thrRange + " to " + maxCut;
    }

    imgWord = "" + nImg + " images";
    if (nImg == 1) imgWord = "one image";

    // ---- [Record] ----
    txt = "Methods record of R_Toolkit (" + toolName + ")\n\n[Record]\n" +
        "Sample                : " + versionName + "\n" +
        "Software              : R_Toolkit " + toolVersion + " (" + toolName + ".ijm)\n" +
        "ImageJ, Java          : " + getVersion() + ", " + getInfo("java.version") + "\n" +
        "Date                  : " + d2s(mYear, 0) + "/" + mmStr + "/" + ddStr + "\n" +
        "Grain type            : " + grainTypeName(opaqueGrains) + "\n" +
        "Threshold (gray level): " + thrName + thrRange + "\n" +
        "Filter                : 3 x 3 median\n";
    intervalName = "1";
    if (sieveInterval == 0.5)  intervalName = "1/2";
    if (sieveInterval == 0.25) intervalName = "1/4";
    scaleRange = "not recorded";
    if (maxScale > 0) {
        scaleRange = d2s(minScale, 2);
        if (maxScale > minScale) scaleRange = scaleRange + " to " + d2s(maxScale, 2);
    }
    txt = txt + "Scale (px per mm)     : " + scaleRange + "\n";
    if (sieveMode == 1) {
        txt = txt + "Sieve interval        : " + intervalName + " phi\n";
    } else {
        txt = txt + "Sieve analysis        : not used\n";
    }
    txt = txt +
        "Not measured          : particles touching the image edge\n" +
        "Images                : " + nImg + "\n" +
        "Detected particles    : " + sumDet + "\n" +
        "Excluded, major<100 px: " + sumMaj + "\n" +
        "Excluded, AR>10       : " + sumAR + "\n" +
        "Valid particles       : " + nCsv + "\n";
    if (status != 1) {
        txt = txt + "Status                : INCOMPLETE - some images are to be re-photographed\n";
    }
    if (sumVal != nCsv) {
        txt = txt + "Note                  : the particles of some images are not listed below\n" +
            "                        (processed before version 2.1, or the CSV was edited)\n";
    }

    // ---- [Images] ----
    extraHeader = ",Sieve_phi,Scale_pxPerMm";
    txt = txt + "\n[Images]\n" +
        "FileName,Threshold,Otsu,Background,Detected,Valid,Excl_major,Excl_AR" +
        extraHeader + "\n" + imageRecords;

    // ---- [Draft text] ----
    txt = txt + "\n[Draft text]  Check the text, fill in the brackets, and edit it before use.\n" +
        "Set the roundness parameter R in italics (this text file cannot show italics).\n\n" +
        "The roundness parameter R (Takashimizu & Iiyoshi, 2016) was measured with\n" +
        "R_Toolkit version " + toolVersion + " (" + toolName + "; Takashimizu, 2026) in ImageJ " + getVersion() + ".\n" +
        "Photographs of the particles were taken with [camera] using [lighting].\n";
    txt = txt + "The scale of each photograph was calibrated with [a ruler in the photograph].\n";
    if (sieveMode == 1) {
        txt = txt + "The sample was sieved at " + intervalName +
            " phi intervals, and each sieve class was photographed\nseparately.\n";
    }
    txt = txt +
        "Labels and other unwanted objects were erased manually.\n" + thrText + "\n" +
        "Particles touching the image edge, particles with a major axis shorter than\n" +
        "100 pixels, and particles with an aspect ratio above 10 were excluded.\n" +
        "R was calculated for " + nCsv + " particles in " + imgWord + " as\n" +
        "R = circularity + (0.913 - C_AR), where C_AR is a sixth-order polynomial of\n" +
        "the aspect ratio (Takashimizu & Iiyoshi, 2016).\n";
    if (opaqueGrains == 1) {
        txt = txt + "All particles were opaque.\n";
    }

    txt = txt + "\n[References]\n" +
        "Otsu, N., 1979, IEEE Transactions on Systems, Man, and Cybernetics, 9(1), 62-66.\n" +
        "Takashimizu, Y., 2026, R_Toolkit, Zenodo, https://doi.org/10.5281/zenodo.20316299\n" +
        "Takashimizu, Y. & Iiyoshi, M., 2016, Progress in Earth and Planetary Science,\n" +
        "  3, 2, https://doi.org/10.1186/s40645-015-0078-x\n";

    File.saveString(txt, outputDir + "Methods_" + versionName + ".txt");
    print("Methods record saved: Methods_" + versionName + ".txt");
}


// ------------------------------------------------------------
// binarizeGrains(backgroundGray, logTag)
// ------------------------------------------------------------
// Turns the active 8-bit image into the binary mask used for R.
// Called from all three paths (Block 6, Block 4P [P4], Phase 2 [3]),
// so every image is binarized in exactly the same way.
//
// Parameters:
//   backgroundGray : gray level of the background (0-255), already
//                    measured before object removal (bgGray etc.)
//   logTag         : text placed in front of the log line
//
// Values:
//   otsuGray  : highest gray level Otsu assigns to the grains
//   cutGray   : highest gray level assigned to the grains here
//
// Why not plain Otsu: Otsu settles about midway between the dark grains
// and the background. The bright rims of translucent grains are above that
// level, so they were cut away; the outline became jagged, the perimeter
// too long, and R too low. The midpoint of otsuGray and backgroundGray keeps
// the rims. A 3 x 3 median filter then removes one-pixel roughness.
// ------------------------------------------------------------
function binarizeGrains(backgroundGray, logTag) {
    // [a] Otsu level. With "dark", the thresholded range is the background side,
    //     so the grains are the pixels below the lower limit.
    setAutoThreshold("Otsu dark");
    getThreshold(backgroundLower, backgroundUpper);
    otsuGray = backgroundLower - 1;
    resetThreshold();

    // [b] Midpoint between the Otsu level and the background gray.
    cutGray = round((otsuGray + backgroundGray) / 2);

    //     Opaque grains have no bright rims, so the Otsu level itself is used.
    //     It lies farther from the background gray, so dark parts of an uneven
    //     background (such as clouds) are not detected as grains.
    if (opaqueGrains == 1) {
        cutGray = otsuGray;
    }

    // Safeguard: if Otsu is not below the background gray (e.g. an image with
    // no grains), the midpoint is meaningless; keep the Otsu level.
    if (cutGray >= backgroundGray) {
        cutGray = otsuGray;
    }

    // [c] Binarize: background = 255, grains = 0 (same polarity as before).
    setThreshold(cutGray + 1, 255);
    run("Convert to Mask");

    // [d] Smooth one-pixel roughness of the outline (radius 1 = 3 x 3).
    run("Median...", "radius=1");

    // [e] Show the mask in normal grayscale (0 = black, 255 = white), without
    //     the red threshold color. Pixel values are not changed.
    resetThreshold();
    run("Grays");

    print(logTag + "Threshold: " + cutGray +
          "  (Otsu " + otsuGray + ", background " + backgroundGray + ")");

    // [f] Keep the levels for the record in Methods_<sample>.txt.
    lastCut        = cutGray;
    lastOtsu       = otsuGray;
    lastBackground = backgroundGray;
}

// ------------------------------------------------------------
// saveMask(pngPath)
// ------------------------------------------------------------
// Saves the active binary mask as a PNG with a white background (255) and
// black grains (0). ImageJ writes the PNG from its display image. If the
// screen is redrawn at that moment, an outdated display image (reversed, or
// with the red threshold color) could be saved. Here a copy is made in batch
// mode, so it is never drawn on screen, and the PNG is written from it.
// The mask itself is not changed and stays the active image.
// ------------------------------------------------------------
function saveMask(pngPath) {
    maskID = getImageID();
    setBatchMode(1);               // new images are not shown from here on
    run("Duplicate...", "title=mask_to_save");
    resetThreshold();
    run("Grays");                  // 0 = black, 255 = white
    saveAs("PNG", pngPath);
    close();                       // close the copy only
    setBatchMode(0);
    selectImage(maskID);           // return to the mask for the analysis
}

// ------------------------------------------------------------
// Texts shown on the per-image screens
// ------------------------------------------------------------

// Counts the image files in a folder that Block 4 will process. The
// conditions must stay the same as the file checks at the top of Block 4.
function countImages(folder) {
    names = getFileList(folder);
    total = 0;
    for (ci = 0; ci < names.length; ci++) {
        low = toLowerCase(names[ci]);
        if (endsWith(low, ".jpg") || endsWith(low, ".jpeg") ||
            endsWith(low, ".tif") || endsWith(low, ".tiff") ||
            endsWith(low, ".bmp") || endsWith(low, ".png")) {
            if (indexOf(names[ci], ",") < 0 && indexOf(names[ci], "..") < 0 &&
                indexOf(names[ci], "|") < 0) total++;
        }
    }
    return total;
}

// Returns the first lines of a per-image screen, for example:
//   Image 3 of 18   (Sample: Be1)
//   File: photo.jpg
// When several samples are processed: (Sample 2 of 4: Be1)
function progressText(imgNo, imgTotal, smpNo, smpTotal, smpLabel, imgFile) {
    if (smpTotal > 1) {
        smpText = "Sample " + smpNo + " of " + smpTotal + ": " + smpLabel;
    } else {
        smpText = "Sample: " + smpLabel;
    }
    return "Image " + imgNo + " of " + imgTotal + "   (" + smpText + ")\n" +
           "File: " + imgFile;
}

// Returns the text of the object-removal screen (used by all three paths).
// header: the lines that identify the image.
// The blank lines hold one space, because ImageJ skips empty lines here.
function removalMessage(header) {
    return header + "\n \n" +
        "Remove unnecessary objects (label, scale bar, debris, etc.).\n \n" +
        "1. On the photo, enclose ONE object with the Rectangle,\n" +
        "   Polygon, or Freehand tool. Do not touch any grains.\n" +
        "2. Click OK to erase it (filled to match the background).\n" +
        "   You can select another object in the next step.\n \n" +
        "*** Do NOT click Cancel: it terminates the macro. ***";
}

// ------------------------------------------------------------
// Size check against the sieve class (sieve mode only)
// ------------------------------------------------------------
// Grains retained on a sieve are about as wide as its opening. If the median
// width is far from it, the reference length or sieve_phi was probably wrong.
//
//   ratio      = median minor axis (mm) / sieve opening (mm)
//   opening    = 2^(-sieve_phi) mm   (fine-grained end of the class)
//   lowest OK  = 0.85
//   highest OK = 1.25 x 2^(sieve interval)   (1.77 for 1/2 phi)
//
// These limits are practical values, not a standard. In 35 photos with a
// correct scale (samples Be1 and T1, 1/2 phi), the ratio was 1.07 to 1.48.
// A reference length that is wrong by a factor of 2 is always outside.
//
// Reads the Results table and uses the same grains as the R calculation
// (Major >= 100 px and AR <= 10). Returns "" if the size is plausible or if
// there are no valid grains; otherwise returns the text of the warning.
// ------------------------------------------------------------
function sizeCheckWarning(scalePxPerMm, phi, interval, logTag) {
    nValid = 0;
    widths = newArray(nResults);
    for (sc = 0; sc < nResults; sc++) {
        if (getResult("Major", sc) >= 100 && getResult("AR", sc) <= 10) {
            widths[nValid] = getResult("Minor", sc) / scalePxPerMm;
            nValid++;
        }
    }
    if (nValid == 0) return "";

    widths = Array.trim(widths, nValid);
    Array.sort(widths);
    mid = floor(nValid / 2);
    medianWidth = widths[mid];
    if (nValid % 2 == 0) medianWidth = (widths[mid - 1] + widths[mid]) / 2;

    opening = pow(2, -phi);
    ratio   = medianWidth / opening;
    lowest  = 0.85;
    highest = 1.25 * pow(2, interval);
    rangeText = d2s(lowest, 2) + " to " + d2s(highest, 2);
    print(logTag + "Size check: width / sieve opening = " + d2s(ratio, 2) +
          "  (expected " + rangeText + ")");
    if (ratio >= lowest && ratio <= highest) return "";

    print(logTag + "** WARNING: grain size does not match the sieve class.");
    return "The grain size does not match the sieve class.\n \n" +
        "  Sieve opening           : " + d2s(opening, 2) + " mm  (" + d2s(phi, 2) + " phi)\n" +
        "  Median grain width  : " + d2s(medianWidth, 2) + " mm\n" +
        "  Width / opening         : " + d2s(ratio, 2) + "  (expected " + rangeText + ")\n \n" +
        "Please check:\n" +
        "  - Reference length: were the marks of the scale bar counted correctly?\n" +
        "    (e.g. marks every 5 mm counted as 1 cm)\n" +
        "  - sieve_phi: does it match the label?";
}

// Shows the warning and asks what to do.
// Returns 1 to redo the image, 0 to keep the result.
function askRedo(header, warningText) {
    Dialog.create("Check Scale and Sieve Class");
    Dialog.addMessage(header + "\n \n" + warningText);
    Dialog.addRadioButtonGroup("What would you like to do?",
        newArray("Redo this image", "Keep - the values are correct"),
        2, 1, "Redo this image");
    Dialog.show();
    if (Dialog.getRadioButton() == "Redo this image") return 1;
    return 0;
}


// ---- Compare a calibration with that of the previous image ----
// Returns the text shown on the Confirm Calibration screen.
//   currentScale : px/mm just measured
//   lastScale    : px/mm of the last accepted image (0 = none yet)
//   lastFile     : file name of that image
// Images taken at the same zoom should agree within about 1%. Images taken
// at different zooms differ, so this is a hint, not an automatic decision.
function compareScaleText(currentScale, lastScale, lastFile) {
    if (lastScale == 0) {
        return "Previous image: none\n" +
               "   Check that the numbers on the scale match the reference length.\n";
    }
    diffPercent = 100 * abs(currentScale - lastScale) / lastScale;
    text = "Previous image: " + d2s(lastScale, 3) + " px/mm  (difference: " +
           d2s(diffPercent, 1) + "%)  " + lastFile + "\n";
    if (diffPercent > 1) {
        text = text + "   *** Over 1%. If the zoom is the same, choose Redo. ***\n";
    }
    return text;
}


// ---- Ask before all results of one sample are deleted ----
// Returns 1 to delete, 0 to go back (default).
function confirmDeletion(sampleLabel) {
    Dialog.create("Delete results? - " + sampleLabel);
    Dialog.addMessage(
        "All results of this sample will be deleted:\n" +
        "   CSV, binarized PNGs, and its row in Particle_R_Summary.csv\n\n" +
        "The original photos are kept.");
    Dialog.addRadioButtonGroup("",
        newArray("Go back (keep the results)", "Delete and continue"),
        2, 1, "Go back (keep the results)");
    Dialog.show();
    if (Dialog.getRadioButton() == "Delete and continue") return 1;
    return 0;
}
