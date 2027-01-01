// ============================================================
// R_Eye.ijm
// ------------------------------------------------------------
// Description:
//   Simplified macro for particle R calculation without scale
//   calibration. Outputs R values in pixel units.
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
//     With "Standard", measurements are identical to v2.0.
//   2026-12-29 (review screen wording):
//     "Image 1 of 15" on the Image Review screen now reads "Flagged image
//     1 of 15": it counts only the images that need a review, whereas
//     "Image 1 of 18" on the other screens counts all images of the sample.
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
//   2026-06-04 (fill color, method A):
//     Object-removal fill color changed from pure white (255) to the
//     paper background gray, matching the same fix in R_Scale.ijm.
//     Root cause: on images whose paper is medium-gray (NOT blown-out
//     white), filling the cleared label/debris regions with 255 creates
//     an artificial bright cluster that pulls the global Otsu threshold
//     up so far that the dark grains fall on the same side as the paper
//     and disappear from the mask (an image with N grains can yield 0
//     detected particles). Fix: just before the first fill, the image is
//     converted to 8-bit and the paper gray is measured as the most
//     frequent value among bright pixels (value >= 128) via getHistogram
//     (dark grains and ink are thereby excluded). The cleared regions are
//     filled with that gray, so they no longer distort Otsu and the
//     grains are separated correctly. The 8-bit conversion is moved ahead
//     of object removal so the histogram measurement and the fill share
//     the same 8-bit data; the later 8-bit step is already guarded by
//     bitDepth() and becomes a no-op. Applied to all three paths
//     (Block 5, Block 4P [P3], Phase 2 [2]).
//     Note: R_Eye has no sieve/empty-class concept (no scale, no sieve;
//     unweighted), so the "empty sieve class" path added to R_Scale is
//     intentionally NOT included here.
// ============================================================

// ---- Global variables (can be changed inside functions) ----
// opaqueGrains   : 0 = standard threshold (translucent grains may be included)
//                  1 = Otsu threshold     (opaque grains only)
// imageRecords   : one line per image of the current sample; written to
//                  Methods_<sample>.txt (see recordImage)
// lastCut, lastOtsu, lastBackground : gray levels used for the latest image
var toolName       = "R_Eye";
var toolVersion    = "2.1";
var opaqueGrains   = 0;
var imageRecords   = "";
var lastCut        = 0;
var lastOtsu       = 0;
var lastBackground = 0;


// ========== Block 0: Splash screen ==========

Dialog.create("R_Eye");
Dialog.addMessage("R_Eye - Roundness Calculator (no scale)\n" +
    "TAKASHIMIZU, Yasuhiro, Niigata University (2026)");
Dialog.addMessage("We appreciate your use of this tool.");
Dialog.addMessage(
    "------------------------------------------------------------\n" +
    "When to use R_Eye:\n" +
    "  R_Eye is intended for samples with little grain-size\n" +
    "  variation -- for example, industrial products, or deposits\n" +
    "  well sorted by a transport process. It computes UNWEIGHTED\n" +
    "  roundness (R) statistics only; no grain-size analysis.\n\n" +
    "When to use sieving + R_Scale instead:\n" +
    "  For samples with a wide grain-size range, sieve the sample\n" +
    "  and use R_Scale, which weights R by the grain-size\n" +
    "  distribution and reports full grain-size statistics.\n" +
    "------------------------------------------------------------");
Dialog.addMessage("If you use this tool in published work, please cite:\n" +
    "  Takashimizu & Iiyoshi (2016)\n" +
    "  Progress in Earth and Planetary Science, 3, 2\n" +
    "  DOI: 10.1186/s40645-015-0078-x");
Dialog.show();


// ========== Block 1: Initialization ==========

// Block 1.1: Select and validate input_R_Eye folder
inputDir = getDirectory("Select the 'input_R_Eye' folder");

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

if (inputFolderName != "input_R_Eye") {
    exit("Error: The selected folder must be named 'input_R_Eye'.\n" +
         "Selected: '" + inputFolderName + "'\n\n" +
         "Please re-run the macro and select the correct folder.");
}
print("input_R_Eye : " + inputDir);

// Block 1.2: Create output_R_Eye (sibling of input_R_Eye)
outputDir = parentDir + "output_R_Eye" + nativeSep;
if (!File.isDirectory(outputDir)) {
    File.makeDirectory(outputDir);
    print("Created output folder: " + outputDir);
} else {
    print("Using existing output folder: " + outputDir);
}

// Block 1.3: Scan input_R_Eye for sample subfolders
// sampleHasPrev: 0 = new (no previous output), 1 = previous run found
//
// Wrapped in a retry loop: if no sample subfolders are found, the user can
// add subfolders manually to input_R_Eye and click Retry, instead of having
// to restart the macro from scratch.
maxSamples    = 100;
sampleNames   = newArray(maxSamples);
sampleHasPrev = newArray(maxSamples);
// samplePending[i] == 1 when sample i has a PENDING_REANALYSIS.txt marker
// (deferred images awaiting re-analysis); routes to Block 4P.
samplePending = newArray(maxSamples);

samplesFoundOK = 0;
while (samplesFoundOK == 0) {
    // Reset counter before each scan attempt.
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
    // version), since the deferred output may live under any version label.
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
            "You can place one or more sample subfolders into input_R_Eye\n" +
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

// Dialog 1: Quick select
Dialog.create("Select Samples to Analyze");
Dialog.addMessage("input_R_Eye: " + inputDir);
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
    // [new] samples need first analysis; [PENDING re-analysis] samples need
    // completion. Skip fully-completed [previous run found] samples.
    for (i = 0; i < nSamples; i++) {
        if (sampleHasPrev[i] == 0 || samplePending[i] == 1) {
            selectedFlags[i] = 1;
        } else {
            selectedFlags[i] = 0;
        }
    }

} else {
    // Individual: Dialog 2 - checkbox per sample.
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
        // Default-check [new] (first analysis) and [PENDING] (completion).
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
    exit("No samples selected. Macro terminated.");
}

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
anyPrevSelected = 0;
for (i = 0; i < nSamples; i++) {
    if (selectedFlags[i] == 1 && sampleHasPrev[i] == 1) anyPrevSelected = 1;
}

reanalysisMode = "keep";
if (anyPrevSelected == 1) {
    Dialog.create("Re-analysis Mode");
    Dialog.addMessage(
        "One or more selected samples have previous analysis results.");
    Dialog.addRadioButtonGroup("",
        newArray("Keep previous results (versioned re-run)",
                 "Delete previous results (select versions to delete)"),
        2, 1, "Keep previous results (versioned re-run)");
    Dialog.show();
    modeLabel = Dialog.getRadioButton();
    if (indexOf(modeLabel, "Delete") >= 0) reanalysisMode = "delete";
}

if (reanalysisMode == "delete") {
    for (i = 0; i < nSamples; i++) {
        if (selectedFlags[i] == 0 || sampleHasPrev[i] == 0) continue;

        verNames = newArray(52);
        nVers    = getVersionNames(sampleNames[i], verNames);
        if (nVers == 0) continue;

        Dialog.create("Delete Previous Results - " + sampleNames[i]);
        Dialog.addMessage(
            "Select versions to DELETE:\n" +
            "(default: none selected = keep all)");
        for (v = 0; v < nVers; v++) {
            verTS = "";
            summaryPathChk = outputDir + "Particle_R_Summary.csv";
            if (File.exists(summaryPathChk)) {
                sumContent = File.openAsString(summaryPathChk);
                sumLines   = split(sumContent, "\n");
                for (ll = 1; ll < sumLines.length; ll++) {
                    sumLine = replace(sumLines[ll], "\r", "");
                    if (sumLine == "") continue;
                    sumCols = split(sumLine, ",");
                    if (sumCols.length >= 4 && sumCols[0] == verNames[v]) {
                        verTS = sumCols[3];
                    }
                }
            }
            label = verNames[v];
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
selectedIndices = newArray(nSelected);
idx = 0;
for (i = 0; i < nSamples; i++) {
    if (selectedFlags[i] == 0) continue;
    selectedIndices[idx] = i;
    idx++;
}

// Block 1.7: Initialize statistics and runtime variables
summaryNewRows  = "";
layerLabelsList = "";

totalValidGlobal    = 0;
totalDetectedGlobal = 0;

// User-tunable thresholds (same as R_Scale).
// reshootThreshold: per-image major<100 exclusion rate (%) above which the
//   image is flagged as a re-photography candidate (resolution-related).
reshootThreshold = 10;
// maxFilesInDialog: max flagged files shown inline in the Phase 1 dialog.
//   The full list is always kept in the Log window.
maxFilesInDialog = 3;

// Deferred-sample tracking (Phase 1 C / Phase 2 partial defer).
//   reshootLaterList     -- sample labels deferred for re-photography.
//   reshootLaterFileList -- per-sample list of the specific deferred files.
// Both are shown in the final dialog (Block 10).
reshootLaterList     = "";
reshootLaterFileList = "";

// Set Measurements once here (not repeated per image)
run("Set Measurements...",
    "area perimeter shape fit feret's redirect=None decimal=6");


// ========== Block 3: Sample loop ==========

print("");
print("============================================================");
print("Block 3-8: Image Processing");
print("============================================================");

for (s = 0; s < nSelected; s++) {
    sIdx           = selectedIndices[s];
    layerInputName = sampleNames[sIdx];

    // --- Pending re-analysis detection ---
    // If this sample has a PENDING_REANALYSIS.txt marker, it has deferred
    // images awaiting re-analysis. We MERGE into the existing partial output
    // (same version label) rather than create a new _vN. pendingLabel holds
    // the version-label that owns the marker; pendingActive == 1 routes the
    // sample to the partial-reanalysis path (Block 4P).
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

    // Determine output name. Pending samples reuse the marker's version label
    // (merge into existing partial output); do NOT allocate a new _vN, which
    // would orphan the accepted images' data. Otherwise use the base name, or
    // the next available _vN if previous output exists.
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
                        vn = 101;
                    }
                }
            }
            if (layerLabelFound == 0) {
                layerLabel = layerInputName + "_v101";
            }
        }
    }

    layerDir = inputDir + layerInputName + nativeSep;

    print("");
    if (layerLabel != layerInputName) {
        print("Sample '" + layerInputName + "' -> output as '" + layerLabel + "':");
    } else {
        print("Sample '" + layerInputName + "':");
    }
    print("------------------------------------------------------------");

    // Create layer output folder for PNG
    layerOutputDir = outputDir + layerLabel + nativeSep;
    if (!File.isDirectory(outputDir + layerLabel)) {
        File.makeDirectory(outputDir + layerLabel);
    }

    // CSV path (opened inside the session loop so re-analysis re-creates it).
    layerCSVPath = outputDir + "Particle_R_" + layerLabel + ".csv";

    // reshootDone: session-loop flag for this sample.
    //   0 = re-process the whole folder (Phase 1 B); loop continues.
    //   1 = normal completion; accumulate into Summary (Block 8.3).
    //   2 = deferred by user (Phase 1 C / Phase 2 partial); not accumulated.
    // The while-loop body is kept at 4-space indent (same convention as R_Scale).
    reshootDone = 0;

    // ================================================================
    // Block 4P: Partial re-analysis path (pending samples only)
    // ================================================================
    // Triggered when this sample has a PENDING_REANALYSIS.txt marker.
    // Re-analyzes ONLY the deferred images listed in the marker, then merges
    // their results into the existing CSV (which already holds the accepted
    // images' data). On success the marker is cleared and the sample is
    // accumulated into Summary.csv like a normally-completed sample.
    // This path does NOT open the CSV fresh (that would erase accepted data);
    // it appends via File.append, mirroring Phase 2 option B.
    if (pendingActive == 1) {
        print("");
        print("Sample '" + layerInputName +
              "': PARTIAL RE-ANALYSIS (pending images)");
        print("  Output label: " + layerLabel);
        print("------------------------------------------------------------");

        layerOutputDir = outputDir + layerLabel + nativeSep;
        layerCSVPath   = outputDir + "Particle_R_" + layerLabel + ".csv";

        // Guard: the CSV with accepted data must exist. If missing (e.g. user
        // deleted it), clear the marker and fall back to a fresh full analysis.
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
        pNumDeferred   = 0;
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
        // The Summary row was not written for a pending sample, so counters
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

        // --- Re-analyze each deferred image ---
        // Mirrors Phase 2 option B's per-file pipeline, inlined with the p*
        // prefix to avoid clobbering outer-scope variables.
        pAllResolved   = 1;   // becomes 0 if any image is still missing
        pStillDeferred = "";  // re-collected marker contents (still-missing files)

        for (pd = 0; pd < pNumDeferred; pd++) {
            pFname   = pDeferredNames[pd];
            pImgPath = layerDir + pFname;

            // Guard: the (re-photographed) image must exist in input_R_Eye.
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
            pSelDone  = 0;
            pSelCount = 0;
            pSnapIDs  = newArray(0);
            while (pSelDone == 0) {
                waitForUser(
                    "Remove Unwanted Objects  -  " + pFname +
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
                        "Finish object removal and proceed to binarization?");
                    Dialog.addRadioButtonGroup("",
                        newArray("Yes - proceed to binarization",
                                 "No - select another object",
                                 "Redo - undo last fill and reselect"),
                        3, 1, "No - select another object");
                    Dialog.show();
                    pAns = Dialog.getRadioButton();
                    if (pAns == "Yes - proceed to binarization") {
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
                    // "No" -> pSelDone remains 0 -> loop continues.
                } else {
                    if (getBoolean(pImgHeader + "\n\n" + "No selection detected.\n\n" +
                        "Finish object removal and proceed to binarization?")) {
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
            layerTotalDetected += pN;
            print("    [Partial] Detected: " + pN + " particles");

            // ---- [P6] Per-particle filter + CSV append ----
            // Column order matches Block 8 (no scale, no sieve).
            pValid   = 0;
            pExclMaj = 0;
            pExclAR  = 0;
            for (pj = 0; pj < pN; pj++) {
                pMajor_px = getResult("Major",  pj);
                pMinor_px = getResult("Minor",  pj);
                pAri      = getResult("AR",     pj);
                pCi       = getResult("Circ.",  pj);
                pArea_px  = getResult("Area",   pj);
                pPerim_px = getResult("Perim.", pj);

                if (pMajor_px < 100) { pExclMaj++; continue; }
                if (pAri > 10)       { pExclAR++;  continue; }

                pCar = 0.826261 + 0.337479*pAri - 0.335455*pow(pAri,2) +
                       0.103642*pow(pAri,3) - 0.0155562*pow(pAri,4) +
                       0.00114582*pow(pAri,5) - 0.0000330834*pow(pAri,6);
                pRval = pCi + (0.913 - pCar);

                pValid++;
                pRow = layerLabel + "," + pFname + "," + pValid + "," +
                    d2s(pArea_px, 2) + "," + d2s(pPerim_px, 4) + "," +
                    d2s(pMajor_px, 4) + "," + d2s(pMinor_px, 4) + "," +
                    d2s(pCi, 6) + "," + d2s(pAri, 4) + "," + d2s(pRval, 6);
                File.append(pRow, layerCSVPath);
            }
            layerTotalValid         += pValid;
            layerExcludedMajorCount += pExclMaj;
            layerExcludedARCount    += pExclAR;
            recordImage(pFname, pN, pValid, pExclMaj, pExclAR, "");
            print("    [Partial] Valid: " + pValid +
                  ", Excl major<100: " + pExclMaj +
                  ", Excl AR>10: " + pExclAR);

            close();
        }  // end for (pd) deferred images

        // --- Finalize the pending sample ---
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
        // Same format as Block 8.3 (no scale column).
        if (reshootDone == 1) {
            totalDetectedGlobal += layerTotalDetected;
            totalValidGlobal    += layerTotalValid;
            summaryNewRows = summaryNewRows + layerLabel + "," +
                layerTotalDetected + "," + layerTotalValid + "," +
                layerExcludedMajorCount + "," + layerExcludedARCount + "," +
                layerTimestamp + "\n";
            if (layerLabelsList == "") {
                layerLabelsList = layerLabel;
            } else {
                layerLabelsList = layerLabelsList + "|" + layerLabel;
            }
        }

        writeMethods(layerLabel, reshootDone);
        opaqueGrains = runGrainType;   // back to the setting of this run

        // Skip the normal full-folder while loop for this sample.
        continue;
    }  // end if (pendingActive == 1)  -- Block 4P

    while (reshootDone == 0) {

    // Open layer-specific CSV (truncates on each pass).
    layerFileOut = File.open(layerCSVPath);
    print(layerFileOut, "FolderName,FileName,ParticleID," +
        "Area_px2,Perimeter_px,Major_px,Minor_px," +
        "Circ_I,AR_I,R");

    imageRecords = "";   // new pass: start the image records again

    // Layer-level statistics
    layerTotalDetected   = 0;
    layerTotalValid      = 0;
    layerExcludedMajorCount = 0;
    layerExcludedARCount    = 0;

    // Per-folder reshoot list (major<100 rate >= reshootThreshold).
    //   reshootList        -- full list (Log window / future Reshoot_*.txt).
    //   reshootListDisplay -- capped at maxFilesInDialog (Phase 1 dialog).
    reshootList         = "";
    reshootListDisplay  = "";
    reshootDisplayCount = 0;
    reshootCount        = 0;

    // Per-folder review list (Detected == 0 images). Same dual-variable pattern.
    reviewList          = "";
    reviewListDisplay   = "";
    reviewDisplayCount  = 0;
    reviewCount         = 0;

    // Structured per-image data for the Phase 2 per-image review dialog.
    //   "fname|detected|valid|exclMajor|exclAR|flagType"  (flagType: reshoot/review)
    // Pipe delimiter is safe: commas are forbidden in filenames (Block 4 filter).
    flaggedImageData = "";

    // Full record of EVERY processed image (flagged or not), same layout minus
    // flagType: "fname|detected|valid|exclMajor|exclAR". Used by partial
    // re-analysis to subtract a replaced image's previous contribution.
    allImageData = "";

    // Block 8.1 prep: record log length at folder start so the per-folder
    // log snippet can be extracted at folder end (getInfo("log") = full Log).
    layerLogStart = lengthOf(getInfo("log"));


    // ========== Block 4: Image file loop ==========

    fileList = getFileList(layerDir);
    imageTotal = countImages(layerDir);   // for the progress display
    imageNo    = 0;
    for (i = 0; i < fileList.length; i++) {
        fname  = fileList[i];
        flower = toLowerCase(fname);

        // Filter image files
        if (!endsWith(flower, ".jpg") && !endsWith(flower, ".jpeg") &&
            !endsWith(flower, ".tif") && !endsWith(flower, ".tiff") &&
            !endsWith(flower, ".bmp") && !endsWith(flower, ".png")) continue;

        // Security: reject file names with commas (CSV injection) or
        // path-traversal sequences.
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

        imageNo++;
        imgHeader = progressText(imageNo, imageTotal, s + 1, nSelected, layerLabel, fname);
        print("  Processing: [" + imageNo + "/" + imageTotal + "] " + fname);
        open(layerDir + fname);

        if (nImages == 0) {
            print("  WARNING: Failed to open " + fname + " - skipping.");
            continue;
        }


        // ========== Block 5: Label/object removal ==========
        // Remove unwanted objects (labels, debris, etc.) by painting them out.
        run("Select None");

        // --- Fill color = background gray (method A) ---
        // Filling removed regions with pure white (255) creates an artificial
        // bright cluster. On images whose background is medium-gray (not
        // blown-out white), this pulls the global Otsu threshold upward so the
        // dark grains end up on the same side as the background and vanish from the
        // mask. Filling with the background's own representative gray keeps the
        // cleared regions indistinguishable from the background, so Otsu
        // separates only the dark grains.
        //
        // 8-bit conversion is moved here (before removal) so the histogram
        // measurement and the fill both operate on the same 8-bit data.
        // bgGray = most frequent value among the BRIGHT pixels (>= 128),
        // which excludes the dark grains and label ink.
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
        setBackgroundColor(bgGray, bgGray, bgGray);
        setForegroundColor(bgGray, bgGray, bgGray);
        setTool("rectangle");

        selectionDone  = 0;
        selectionCount = 0;
        snapshotIDs    = newArray(0);

        while (selectionDone == 0) {
            waitForUser("Remove Unwanted Objects",
                removalMessage(imgHeader));

            type = selectionType();

            // Pattern C: Invalid selection tool
            if (type != -1 && type != 0 && type != 2 && type != 3) {
                showMessage("Error",
                    "Invalid selection type.\n" +
                    "Please use Rectangle, Polygon, or Freehand tool.\n" +
                    "Try again.");
                continue;
            }

            // Pattern A: Valid selection -> erase it
            if (type == 0 || type == 2 || type == 3) {
                currentID = getImageID();
                run("Select None");
                run("Duplicate...", "title=snap_" + d2s(selectionCount + 1, 0));
                snapID = getImageID();
                setLocation(-9999, 0);
                snapshotIDs = Array.concat(snapshotIDs, snapID);
                selectImage(currentID);

                run("Restore Selection");
                run("Fill", "slice");
                run("Select None");
                selectionCount++;
                print("    Filled selection " + selectionCount);

                Dialog.create("Continue?");
                Dialog.addMessage(imgHeader + "\n\n" +
                    "Finish object removal and proceed to binarization?");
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

                    if (!isOpen(lastSnapID)) {
                        showMessage("Redo unavailable",
                            "The snapshot image is no longer available.\n" +
                            "Redo cannot be performed.");
                        continue;
                    } else {
                        currentTitle = getTitle();
                        currentID    = getImageID();
                        getLocationAndSize(wrkX, wrkY, wrkW, wrkH);

                        selectImage(lastSnapID);
                        rename(currentTitle);

                        selectImage(currentID);
                        close();

                        selectImage(lastSnapID);
                        setLocation(wrkX, wrkY);

                        snapshotIDs = Array.trim(snapshotIDs, snapshotIDs.length - 1);
                        selectionCount--;
                        print("    Redo: restored to state before fill " +
                              (selectionCount + 1));
                        continue;
                    }
                }
                // "No" -> selectionDone remains 0 -> loop continues

            } else {
                // Pattern B: No selection
                Dialog.create("Continue?");
                Dialog.addMessage(imgHeader + "\n\n" +
                    "Finish object removal and proceed to binarization?");
                Dialog.addRadioButtonGroup("",
                    newArray("Yes - proceed to binarization",
                             "No - select another object"),
                    2, 1, "No - select another object");
                Dialog.show();
                ans = Dialog.getRadioButton();

                if (ans == "Yes - proceed to binarization") {
                    selectionDone = 1;
                }
            }
        }

        // Clean up remaining snapshots
        for (k = 0; k < snapshotIDs.length; k++) {
            if (isOpen(snapshotIDs[k])) {
                selectImage(snapshotIDs[k]);
                close();
            }
        }


        // ========== Block 6: Binarization + PNG save ==========

        if (bitDepth() != 8) {
            run("8-bit");
        }

        binarizeGrains(bgGray, "    ");

        dotIndex = lastIndexOf(fname, ".");
        baseName = substring(fname, 0, dotIndex);
        pngName  = baseName + ".png";
        pngPath  = layerOutputDir + pngName;
        saveMask(pngPath);
        print("    Saved PNG: " + pngName);


        // ========== Block 7: Analyze Particles ==========

        run("Invert");
        setThreshold(1, 255);

        run("Analyze Particles...",
            "show=Nothing display clear exclude include");
        n = nResults;
        layerTotalDetected += n;
        print("    Detected: " + n + " particles");

        // Review check: no particles detected may indicate a failure in
        // particle acquisition (blank image, wrong threshold, wrong folder).
        if (n == 0) {
            reviewList = reviewList +
                "  " + fname + "  (Detected=0, Valid=0)\n";
            reviewCount++;
            if (reviewDisplayCount < maxFilesInDialog) {
                reviewListDisplay = reviewListDisplay +
                    "  " + fname + "  (Detected=0, Valid=0)\n";
                reviewDisplayCount++;
            }
            // flaggedImageData: "fname|detected|valid|exclMajor|exclAR|flagType"
            // For review entries, all numeric fields are 0.
            flaggedImageData = flaggedImageData + fname + "|0|0|0|0|review\n";
            print("    ** Review required: no particles detected");
        }


        // ========== Block 8: Per-particle R calculation ==========

        validInFile = 0;
        // Per-image excluded-particle counters (mirror R_Scale Block 8).
        //   imgExcludedMajor: major<100 (resolution-related; drives reshoot flag).
        //   imgExcludedAR   : AR>10    (shape-related; informational only).
        imgExcludedMajor = 0;
        imgExcludedAR    = 0;
        for (j = 0; j < n; j++) {
            major    = getResult("Major",  j);
            minor    = getResult("Minor",  j);
            ari      = getResult("AR",     j);
            ci       = getResult("Circ.",  j);
            area     = getResult("Area",   j);
            perim    = getResult("Perim.", j);

            // Filtering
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

            // R value calculation (Takashimizu & Iiyoshi 2016)
            car = 0.826261 + 0.337479*ari - 0.335455*pow(ari,2) +
                  0.103642*pow(ari,3) - 0.0155562*pow(ari,4) +
                  0.00114582*pow(ari,5) - 0.0000330834*pow(ari,6);
            r = ci + (0.913 - car);

            validInFile++;
            layerTotalValid++;
            // totalValidGlobal is accumulated in Block 8.3 (reshootDone == 1 only)
            // to avoid double-counting on re-process passes.

            print(layerFileOut,
                layerLabel + "," + fname + "," + validInFile + "," +
                d2s(area,  2) + "," + d2s(perim, 4) + "," +
                d2s(major, 4) + "," + d2s(minor, 4) + "," +
                d2s(ci,    6) + "," + d2s(ari,   4) + "," + d2s(r, 6)
            );
        }

        print("    Valid: " + validInFile + " particles");
        recordImage(fname, n, validInFile, imgExcludedMajor, imgExcludedAR,
                    "");

        // Per-image breakdown of excluded particles (major<100, AR>10).
        // n > 0 guard avoids division by zero for review images (Detected=0).
        if (n > 0) {
            print("    Excl (major<100): " + imgExcludedMajor +
                  "  (" + d2s(100.0 * imgExcludedMajor / n, 1) + "%)");
            print("    Excl (AR>10)    : " + imgExcludedAR +
                  "  (" + d2s(100.0 * imgExcludedAR / n, 1) + "%)");
        }

        // Reshoot recommendation check (per image).
        // Rate is based on major<100 exclusions only (resolution-related).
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
                if (reshootDisplayCount < maxFilesInDialog) {
                    reshootListDisplay = reshootListDisplay +
                        "  " + fname +
                        "   det=" + n +
                        "  valid=" + validInFile +
                        "  excl=" + imgExcludedMajor +
                        " (" + d2s(imgExcRate, 1) + "%)\n";
                    reshootDisplayCount++;
                }
                // flaggedImageData: "fname|detected|valid|exclMajor|exclAR|flagType"
                flaggedImageData = flaggedImageData +
                    fname + "|" + n + "|" + validInFile + "|" +
                    imgExcludedMajor + "|" + imgExcludedAR + "|reshoot\n";
                print("    Flagged for reshoot (major<100 rate = " +
                      d2s(imgExcRate, 1) + "%)");
            }
        }

        // Append this image's contribution to allImageData (EVERY image, flagged
        // or not), so partial re-analysis can subtract a replaced file's counts.
        allImageData = allImageData +
            fname + "|" + n + "|" + validInFile + "|" +
            imgExcludedMajor + "|" + imgExcludedAR + "\n";

        close();
    }

    // Close layer CSV
    File.close(layerFileOut);

    // Record end-of-sample timestamp (computed per pass).
    getDateAndTime(ts_year, ts_month, ts_dow, ts_day, ts_hour, ts_min, ts_sec, ts_msec);
    ts_mm = ts_month + 1;
    if (ts_mm  < 10) { ts_mm_s = "0" + d2s(ts_mm,  0); } else { ts_mm_s = d2s(ts_mm,  0); }
    if (ts_day < 10) { ts_dd_s = "0" + d2s(ts_day, 0); } else { ts_dd_s = d2s(ts_day, 0); }
    if (ts_hour< 10) { ts_hh_s = "0" + d2s(ts_hour,0); } else { ts_hh_s = d2s(ts_hour,0); }
    if (ts_min < 10) { ts_mi_s = "0" + d2s(ts_min, 0); } else { ts_mi_s = d2s(ts_min, 0); }
    layerTimestamp = d2s(ts_year, 0) + "/" + ts_mm_s + "/" + ts_dd_s + " " + ts_hh_s + ":" + ts_mi_s;

    print("");
    print("Summary for '" + layerLabel + "':");
    print("  Detected        : " + layerTotalDetected);
    print("  Valid           : " + layerTotalValid);
    print("  Excl (major<100): " + layerExcludedMajorCount);
    print("  Excl (AR>10)    : " + layerExcludedARCount);
    print("");


    // ----- Block 8.1: Per-folder log text file -----
    // Extract this pass's log snippet (from layerLogStart to current end) and
    // save it as Log_<label>.txt in output_R_Eye/.
    fullLog = getInfo("log");
    folderLogText = substring(fullLog, layerLogStart, lengthOf(fullLog));
    logFilePath = outputDir + "Log_" + layerLabel + ".txt";
    File.saveString(folderLogText, logFilePath);
    print("Log saved: Log_" + layerLabel + ".txt");


    // ----- Block 8.2: Reshoot / Review dialog (Two-phase design) -----
    // PHASE 1 (folder-level action), implemented here in Step 3b:
    //   A. Review each flagged image individually -> Phase 2 (Step 3c).
    //   B. Re-analyze folder now -> reshootDone stays 0; session loop re-runs.
    //   C. Stop here - re-photograph later -> reshootDone = 2; all flagged
    //      images are deferred (same as choosing C for each of them in Phase 2).
    //   Cancel / Escape aborts the macro (cannot be intercepted in IJM).
    //
    // The phase1ReDisplay / p1DialogDone wrappers each iterate exactly once in
    // the current design. They are kept to mirror R_Scale's Block 8.2 structure
    // so Phase 2 (Step 3c) nests in the same place, keeping the two macros easy
    // to diff and co-maintain.
    if (reshootCount > 0 || reviewCount > 0) {

        // Save Reshoot_<label>.txt (common to all choices).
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

        // ---- Phase 1 dispatcher ----
        phase1ReDisplay = 1;
        while (phase1ReDisplay == 1) {
        phase1ReDisplay = 0;

        // Build the folder-level summary message (p1Msg).
        // Overall: detected -> valid -> excl (major<100) -> excl (AR>10),
        // each with absolute count and (when detected > 0) percentage.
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
        // per-image breakdown (the dialog shows only the top maxFilesInDialog).
        if (isOpen("Log")) {
            selectWindow("Log");
        }

        // Phase 1 dialog: action buttons placed above the statistics so they
        // remain selectable even when the stats push the dialog off-screen.
        p1DialogDone = 0;
        while (p1DialogDone == 0) {
        Dialog.create("Issues Found - " + layerLabel);
        Dialog.addMessage(
            "After selecting, click OK  or  press Enter to confirm.\n" +
            "(To exit R_Eye: click Cancel or press Escape.)");
        Dialog.addRadioButtonGroup("How would you like to proceed?",
            newArray(
                "A. Review each flagged image individually",
                "B. Re-analyze folder now  (redo object removal)",
                "C. Stop here - re-photograph later  (add to re-analysis list)"),
            3, 1, "A. Review each flagged image individually");
        Dialog.addMessage("\n" + p1Msg);
        Dialog.show();
        phase1Choice = Dialog.getRadioButton();
        p1DialogDone = 1;
        }  // end while (p1DialogDone == 0)

        if (phase1Choice == "B. Re-analyze folder now  (redo object removal)") {
            waitForUser(
                "Re-analyze Folder  ***  Do NOT click Cancel  ***",
                "The same images will be re-analyzed.\n\n" +
                "You can redo object removal for each image\n" +
                "in the next pass.\n\n" +
                "Click OK when ready to re-process.");
            // reshootDone remains 0 -> session loop re-runs the whole folder.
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
            // A. Review each flagged image individually -> Phase 2.
            // Parse flaggedImageData; show one dialog per flagged image.
            // Entry format: "fname|detected|valid|exclMajor|exclAR|flagType"
            flaggedLines = split(flaggedImageData, "\n");
            nFlagged = 0;
            for (k = 0; k < flaggedLines.length; k++) {
                if (flaggedLines[k] != "") nFlagged++;
            }

            anyDeferred       = 0;
            deferredFilesList = "";
            imgCounter        = 0;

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

                // Build per-image dialog message.
                p2Msg =
                    "Flagged image " + imgCounter + " of " + nFlagged +
                    "    (Sample: " + layerLabel + ")\n\n" +
                    "File: " + imgFname + "\n\n";
                if (imgFlagType == "review") {
                    p2Msg = p2Msg +
                        "  Detected : 0\n" +
                        "  Valid    : 0";
                } else {
                    // reshoot: imgDetected > 0 is guaranteed.
                    imgExcRate2   = 100.0 * imgExclMaj / imgDetected;
                    imgValidPct   = 100.0 * imgValid   / imgDetected;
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

                // Wrapped in a while loop: option D (Exit) declined re-shows the
                // dialog; option B (re-analyze) re-shows it with updated stats.
                imgDialogDone = 0;
                while (imgDialogDone == 0) {

                Dialog.create(
                    "Image Review " + imgCounter + "/" + nFlagged +
                    " - " + layerLabel +
                    "   ***  Do NOT click Cancel  ***");
                Dialog.addMessage(p2Msg);
                Dialog.addRadioButtonGroup("Decision for this image:",
                    newArray(
                        "A. OK - Accept as-is",
                        "B. Re-analyze now  (redo object removal)",
                        "C. Re-photograph later  (add to re-analysis list)",
                        "D. Exit R_Eye"),
                    4, 1, "A. OK - Accept as-is");
                Dialog.show();
                imgChoice = Dialog.getRadioButton();

                if (imgChoice == "D. Exit R_Eye") {
                    if (getBoolean("Are you sure you want to quit R_Eye?\n\n" +
                                   "The current sample will not be saved to the summary.")) {
                        exit("R_Eye terminated by user.");
                    }
                    // Declined: imgDialogDone remains 0 -> dialog re-shown.

                } else if (imgChoice == "B. Re-analyze now  (redo object removal)") {
                    // ============================================================
                    // Single-image re-analysis (no scale calibration)
                    //   [1] remove old data (subtract counters + remove CSV rows)
                    //   [2] object removal (snapshot + Redo, same as Block 5)
                    //   [3] binarization (same as Block 6)
                    //   [4] particle analysis (same as Block 7)
                    //   [5] per-particle filtering + CSV append
                    //   [6] update layer-level counters
                    // Variable suffix _r avoids overwriting outer-scope variables.
                    // After B: dialog ALWAYS re-shown (imgDialogDone stays 0).
                    // ============================================================
                    imgReanalysisPath = layerDir + imgFname;

                    if (!File.exists(imgReanalysisPath)) {
                        showMessage("Re-analysis Error",
                            "Original image not found:\n" + imgReanalysisPath +
                            "\n\nVerify the file is still in:\n" +
                            "input_R_Eye/" + layerInputName + "/");
                        // imgDialogDone remains 0 -> dialog re-shown.

                    } else {
                        // ---- [1] Remove old data ----
                        // Subtract this image's original contribution so the
                        // re-analysis result replaces rather than adds to it.
                        // For review images (imgDetected == 0) all subtractions are 0.
                        layerTotalDetected      -= imgDetected;
                        layerTotalValid         -= imgValid;
                        layerExcludedMajorCount -= imgExclMaj;
                        layerExcludedARCount    -= imgExclAR;

                        // Remove existing CSV rows for this image (",fname," match).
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

                        // ---- [2] Object removal (snapshot + Redo, same as Block 5) ----
                        // Prefix rRm_ / suffix _r avoid collisions with outer scope.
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
                                "Remove Unwanted Objects  -  " + imgFname +
                                "  ***  Do NOT click Cancel  ***",
                                removalMessage(reHeader));

                            type_r = selectionType();
                            // Valid types: 0=Rectangle, 2=Polygon, 3=Freehand.
                            if (type_r != -1 && type_r != 0 &&
                                type_r != 2 && type_r != 3) {
                                showMessage("Error",
                                    "Invalid selection type.\n" +
                                    "Please use Rectangle, Polygon, or Freehand tool.\n" +
                                    "Try again.");
                                continue;
                            }

                            if (type_r == 0 || type_r == 2 || type_r == 3) {
                                rRm_curID = getImageID();
                                run("Select None");
                                run("Duplicate...", "title=rsnap_" +
                                    d2s(rRm_selCount + 1, 0));
                                rRm_snapID = getImageID();
                                setLocation(-9999, 0);
                                rRm_snapshotIDs = Array.concat(rRm_snapshotIDs, rRm_snapID);
                                selectImage(rRm_curID);

                                run("Restore Selection");
                                run("Fill", "slice");
                                run("Select None");
                                rRm_selCount++;
                                print("    [Re-analysis] Filled selection " + rRm_selCount);

                                Dialog.create("Continue?");
                                Dialog.addMessage(
                                    reHeader + "\n\n" +
                                    "Finish object removal and proceed to binarization?");
                                Dialog.addRadioButtonGroup("",
                                    newArray("Yes - proceed to binarization",
                                             "No - select another object",
                                             "Redo - undo last fill and reselect"),
                                    3, 1, "No - select another object");
                                Dialog.show();
                                rRm_ans = Dialog.getRadioButton();

                                if (rRm_ans == "Yes - proceed to binarization") {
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
                                // "No" -> selectionDone_r remains 0 -> loop continues.
                            } else {
                                // No selection (type == -1): Yes/No, no Cancel.
                                if (getBoolean(reHeader + "\n\n" + "No selection detected.\n\n" +
                                    "Finish object removal and proceed to binarization?")) {
                                    selectionDone_r = 1;
                                }
                            }
                        }  // end while (selectionDone_r == 0)

                        // Clean up remaining snapshots.
                        for (rRm_k = 0; rRm_k < rRm_snapshotIDs.length; rRm_k++) {
                            if (isOpen(rRm_snapshotIDs[rRm_k])) {
                                selectImage(rRm_snapshotIDs[rRm_k]);
                                close();
                            }
                        }
                        selectWindow(imgFname);
                        run("Select None");

                        // ---- [3] Binarization (same as Block 6) ----
                        if (bitDepth() != 8) run("8-bit");
                        binarizeGrains(bgGray_r, "    [Re-analysis] ");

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
                        layerTotalDetected += nNew;
                        print("    [Re-analysis] Detected: " + nNew + " particles");

                        // ---- [5] Per-particle filtering + CSV append ----
                        // File.append() adds lines to the already-closed CSV.
                        // Column order matches Block 8 (no scale, no sieve).
                        validNew     = 0;
                        exclMajorNew = 0;
                        exclARNew    = 0;
                        for (jj = 0; jj < nNew; jj++) {
                            major_r = getResult("Major",  jj);
                            minor_r = getResult("Minor",  jj);
                            ari_r   = getResult("AR",     jj);
                            ci_r    = getResult("Circ.",  jj);
                            area_r  = getResult("Area",   jj);
                            perim_r = getResult("Perim.", jj);

                            if (major_r < 100) { exclMajorNew++; continue; }
                            if (ari_r   > 10)  { exclARNew++;    continue; }

                            car_r = 0.826261 + 0.337479*ari_r - 0.335455*pow(ari_r,2) +
                                    0.103642*pow(ari_r,3) - 0.0155562*pow(ari_r,4) +
                                    0.00114582*pow(ari_r,5) - 0.0000330834*pow(ari_r,6);
                            r_r = ci_r + (0.913 - car_r);

                            validNew++;
                            File.append(
                                layerLabel + "," + imgFname + "," +
                                validNew + "," +
                                d2s(area_r,  2) + "," + d2s(perim_r, 4) + "," +
                                d2s(major_r, 4) + "," + d2s(minor_r, 4) + "," +
                                d2s(ci_r,    6) + "," + d2s(ari_r,   4) + "," +
                                d2s(r_r,     6) + "\n",
                                layerCSVPath);
                        }

                        // ---- [6] Update layer-level counters ----
                        layerTotalValid         += validNew;
                        layerExcludedMajorCount += exclMajorNew;
                        layerExcludedARCount    += exclARNew;
                        recordImage(imgFname, nNew, validNew, exclMajorNew, exclARNew,
                                    "");
                        print("    [Re-analysis] Valid: " + validNew +
                              "  (excl major<100: " + exclMajorNew +
                              ",  excl AR>10: "     + exclARNew + ")");

                        close();  // close the re-analyzed image

                        // Refresh per-image tracking so that if the user picks B
                        // again, the pre-analysis subtraction uses the counts
                        // added in THIS pass (not the stale originals in parts[]).
                        imgDetected = nNew;
                        imgValid    = validNew;
                        imgExclMaj  = exclMajorNew;
                        imgExclAR   = exclARNew;

                        // Rebuild p2Msg with re-analysis results; re-show dialog.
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
                        // imgDialogDone remains 0 -> dialog re-shown.

                    }  // end if (File.exists(imgReanalysisPath))

                } else {
                    // A. OK - Accept as-is  or  C. Re-photograph later
                    imgDialogDone = 1;
                }

                }  // end while (imgDialogDone == 0)

                if (imgChoice == "C. Re-photograph later  (add to re-analysis list)") {
                    anyDeferred = 1;
                    deferredFilesList = deferredFilesList + "  " + imgFname + "\n";
                    print("  -> Image '" + imgFname + "': deferred for re-photography.");
                } else if (imgChoice == "B. Re-analyze now  (redo object removal)") {
                    // B never sets imgDialogDone = 1; the loop exits via A or C.
                    // Guard: treat as accepted if somehow reached.
                    print("  -> Image '" + imgFname + "': accepted after re-analysis.");
                } else {
                    print("  -> Image '" + imgFname + "': accepted as-is.");
                }
            }  // end for (k ...) per-image loop

            // Apply folder-level result based on per-image decisions.
            if (anyDeferred == 1) {
                // PARTIAL DEFER: keep accepted images' data; remove only the
                // deferred images' rows/PNGs, and record them in
                // PENDING_REANALYSIS.txt for next session (Step 4 / Block 4P).
                // reshootDone = 2 so Block 8.3 does NOT write this incomplete sample.
                reshootDone = 2;
                reshootLaterList     = reshootLaterList     + "  " + layerLabel + "\n";
                reshootLaterFileList = reshootLaterFileList +
                    "  [" + layerLabel + "]\n" + deferredFilesList;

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
        // No reshoot and no review issues: normal completion.
        reshootDone = 1;
    }

    // ----- Block 8.2 post-processing: Re-save Log_<label>.txt -----
    // Block 8.1 saved the log before Block 8.2. Phase 2 option B adds
    // "[Re-analysis] ..." lines AFTER that save, so re-save here to capture
    // the complete per-folder log. Harmless on re-process passes (reshootDone
    // == 0): Block 8.1 saves again on the next pass.
    fullLog = getInfo("log");
    folderLogText = substring(fullLog, layerLogStart, lengthOf(fullLog));
    File.saveString(folderLogText, logFilePath);

    // Settings and counts for the Methods section (1 = complete, 2 = deferred).
    if (reshootDone > 0) writeMethods(layerLabel, reshootDone);

    // ----- Block 8.3: Accumulate summary row (reshootDone == 1 only) -----
    // reshootDone == 0 (re-process pass): not final; do not accumulate.
    // reshootDone == 2 (deferred):        incomplete data; do not accumulate.
    if (reshootDone == 1) {
        totalDetectedGlobal += layerTotalDetected;
        totalValidGlobal    += layerTotalValid;
        summaryNewRows = summaryNewRows + layerLabel + "," +
            layerTotalDetected + "," + layerTotalValid + "," +
            layerExcludedMajorCount + "," + layerExcludedARCount + "," +
            layerTimestamp + "\n";
        if (layerLabelsList == "") {
            layerLabelsList = layerLabel;
        } else {
            layerLabelsList = layerLabelsList + "|" + layerLabel;
        }
    }

    }  // end while (reshootDone == 0)
}  // end for (s = 0; s < nSelected; s++)


// ========== Block 9: Summary CSV ==========

summaryPath   = outputDir + "Particle_R_Summary.csv";
summaryExists = File.exists(summaryPath);

if (summaryExists == 0) {
    finalContent = "FolderName,TotalDetected,TotalValid,ExcludedMajor,ExcludedAR,RunTimestamp\n" + summaryNewRows;
} else {
    existingContent = File.openAsString(summaryPath);
    finalContent    = existingContent + summaryNewRows;
}

File.saveString(finalContent, summaryPath);


// ========== Block 10: Final log and dialog ==========

if (totalDetectedGlobal > 0) {
    globalExcRate = 100 * (totalDetectedGlobal - totalValidGlobal) / totalDetectedGlobal;
} else {
    globalExcRate = 0;
}

print("");
print("============================================================");
print("R_Eye Analysis Complete");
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
print("  Methods_<sample>.txt    (settings and draft text for the Methods section)");
print("  Location: " + outputDir);

// Deferred-sample report (Phase 1 C / Phase 2 partial / Block 4P leftovers).
deferMsg = "";
if (reshootLaterList != "") {
    print("");
    print("------------------------------------------------------------");
    print("Samples deferred for re-photography / re-analysis:");
    print(reshootLaterFileList);
    print("These samples were NOT written to Summary.csv. Re-photograph the");
    print("listed images, place them back in input_R_Eye/<sample>/, and re-run");
    print("R_Eye; they will appear as [PENDING re-analysis] for completion.");
    deferMsg =
        "\n\n------------------------------" +
        "\nDeferred (re-analysis pending):\n" + reshootLaterList +
        "\nThese are NOT in Summary.csv. Re-photograph the listed images," +
        "\nput them back in input_R_Eye/<sample>/, and re-run R_Eye." +
        "\n(They will show as [PENDING re-analysis].)";
}
print("============================================================");

showMessage("R_Eye Analysis Complete",
    "Total detected: " + totalDetectedGlobal + "\n" +
    "Total valid   : " + totalValidGlobal + "\n" +
    "Exclusion rate: " + d2s(globalExcRate, 1) + "%" +
    "\n\nOutput files:" +
    "\n  - Particle_R_FolderName.csv" +
    "\n  - Particle_R_Summary.csv  (excluded counts per folder)" +
    "\n  - Methods_FolderName.txt  (settings and draft text for a paper)" +
    "\n\nLocation: " + outputDir +
    deferMsg);


// ============================================================
// Helper functions
// ============================================================

function getVersionNames(sampleLabel, verNames) {
    count = 0;
    if (File.isDirectory(outputDir + sampleLabel) ||
        File.exists(outputDir + "Particle_R_" + sampleLabel + ".csv")) {
        verNames[count] = sampleLabel;
        count++;
    }
    for (v = 2; v <= 50; v++) {
        if (count >= verNames.length - 1) {
            v = 51;
        } else {
            vName = sampleLabel + "_v" + d2s(v, 0);
            if (File.isDirectory(outputDir + vName) ||
                File.exists(outputDir + "Particle_R_" + vName + ".csv")) {
                verNames[count] = vName;
                count++;
            } else {
                v = 51;
            }
        }
    }
    return count;
}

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
// Used by Re-shoot later (partial defer): accepted images' data must survive
// so that only the deferred image is re-analyzed next session.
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
// File location: output_R_Eye/<versionName>/PENDING_REANALYSIS.txt
// sep: native path separator (see deleteVersionOutput).

// Appends one deferred image filename to the sample's marker file, creating it
// if necessary. Each filename occupies one line.
function addPendingImage(versionName, imgFile, sep) {
    folderPath = outputDir + versionName + sep;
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
    extraHeader = "";
    txt = txt + "\n[Images]\n" +
        "FileName,Threshold,Otsu,Background,Detected,Valid,Excl_major,Excl_AR" +
        extraHeader + "\n" + imageRecords;

    // ---- [Draft text] ----
    txt = txt + "\n[Draft text]  Check the text, fill in the brackets, and edit it before use.\n" +
        "Set the roundness parameter R in italics (this text file cannot show italics).\n\n" +
        "The roundness parameter R (Takashimizu & Iiyoshi, 2016) was measured with\n" +
        "R_Toolkit version " + toolVersion + " (" + toolName + "; Takashimizu, 2027) in ImageJ " + getVersion() + ".\n" +
        "Photographs of the particles were taken with [camera] using [lighting].\n";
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
        "Takashimizu, Y., 2027, R_Toolkit, Zenodo, https://doi.org/10.5281/zenodo.20316299\n" +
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
            if (indexOf(names[ci], ",") < 0 && indexOf(names[ci], "..") < 0) total++;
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
        "Remove unnecessary objects (label, debris, etc.).\n \n" +
        "1. On the photo, enclose ONE object with the Rectangle,\n" +
        "   Polygon, or Freehand tool. Do not touch any grains.\n" +
        "2. Click OK to erase it (filled to match the background).\n" +
        "   You can select another object in the next step.\n \n" +
        "*** Do NOT click Cancel: it terminates the macro. ***";
}
