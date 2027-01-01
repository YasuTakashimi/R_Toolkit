# ============================================================
# R_Stat.R
# ------------------------------------------------------------
# Description:
#   Statistical summary script for roundness R and grain-size
#   analysis. Auto-detects the data source from the input CSVs:
#
#   R_Scale data (has sieve_phi column) -- full analysis:
#     - Stats_R_Scale_Summary.csv
#     - Histogram_R_Scale_<sample>.csv          (one per sample)
#     - Stats_R_Scale_ByClass_<sample>.csv      (one per sample)
#     - Histogram_GrainSize_Scale_<sample>.csv  (one per sample)
#
#   R_Eye data (no sieve_phi column) -- unweighted R only:
#     - Stats_R_Eye_Summary.csv
#     - Histogram_R_Eye_<sample>.csv            (one per sample, count-based)
#
#   Both sources:
#     - Methods_R_Stat.txt  (settings and draft text for a paper)
#
#   A single run must be all one source; mixed input stops with an error.
#
# Author  : TAKASHIMIZU, Yasuhiro
#           Faculty of Education, Niigata University, Japan
#
# Copyright (c) 2026 TAKASHIMIZU, Yasuhiro, Niigata University.
# Released under the MIT License.
#
# If you use this script in published work, please cite:
#   Takashimizu, Y. & Iiyoshi, M. (2016).
#   "New parameter of roundness *R*: circularity corrected
#    by aspect ratio."
#   Progress in Earth and Planetary Science, 3, 2, pp. 1-16.
#   DOI: 10.1186/s40645-015-0078-x
#   URL: https://doi.org/10.1186/s40645-015-0078-x
#
# Developed with AI coding assistance (Claude, Anthropic).
# Scientific design and adoption of methods by the author; AI also assisted with verification.
#
# Software : R (>= 4.0), RStudio
# Version  : 2.1
# ------------------------------------------------------------
# Version Control Note
#   2027-01-01 (version 2.1):
#     Methods_R_Stat.txt is written with the results: the settings of this
#     run and a draft text for the Methods section of a paper (Block 5.1).
#     The statistics are unchanged.
#   2026-06-04:
#     Block 3 SampleName cross-check (R_Scale data only) now STOPS
#     instead of merely warning. Previously, a sample present in
#     Particle_R_*.csv but missing from Sieve_Analysis.csv was warned
#     about and silently skipped; if every sample was unmatched the run
#     finished "successfully" with an empty summary, which was easy to
#     miss. Now any such mismatch halts the run with a clear message
#     listing the sample names on each side and the missing one(s), and
#     (in RStudio) shows a dialog, so the user can fix Sieve_Analysis.csv
#     and re-run. R_Eye data (no sieve) is unaffected.
# ============================================================


# ========== Block 0: Package loading ==========
#
# rstudioapi : used for the folder-selection GUI (selectDirectory).
#              Bundled with RStudio; no additional installation required.
#              All other blocks use base R only.

library(rstudioapi)

# ---- Numeric display utility ----
# R's round() / sprintf() use IEC 60559 round-half-to-even (Banker's Rounding).
# round_half_up() implements conventional round-half-up (always round 0.5 away from zero).
round_half_up <- function(x, digits = 0) {
  sign(x) * floor(abs(x) * 10^digits + 0.5) / 10^digits
}

cat("============================================================\n")
cat("R_Stat - Roundness & Grain-Size Statistical Summary\n")
cat("TAKASHIMIZU, Yasuhiro, Niigata University (2026)\n")
cat("------------------------------------------------------------\n")
cat("If you use this script in published work, please cite:\n")
cat("  Takashimizu & Iiyoshi (2016)\n")
cat("  Progress in Earth and Planetary Science, 3, 2\n")
cat("  DOI: 10.1186/s40645-015-0078-x\n")
cat("============================================================\n\n")

# Load common helper functions (R_Toolkit).
# Load R_Utils.R relative to the script directory.
#
# Note: this requires running the script with the Source button (Ctrl+Shift+S).
# When run via select-all (Ctrl+A -> Ctrl+Enter), getActiveDocumentContext()$path
# is empty, so the script cannot locate lib/R_Utils.R. Guard against this and
# stop with a clear message instead of a confusing "file not found" error later.
script_path <- rstudioapi::getActiveDocumentContext()$path
if (is.null(script_path) || script_path == "") {
  stop(paste0(
    "Could not determine the script's own location.\n",
    "  Please run this script with the Source button (Ctrl+Shift+S),\n",
    "  not by selecting all and pressing Ctrl+Enter."
  ))
}
script_dir <- dirname(script_path)
source(file.path(script_dir, "lib", "R_Utils.R"))

# ========== Block 1.1: Folder Selection ==========

message("Select the input_R_Stat folder.")
input_dir <- rstudioapi::selectDirectory(caption = "Select input_R_Stat folder")

if (is.null(input_dir)) {
  stop("No folder selected. Script terminated.")
}

# Warn if folder name differs from the expected convention
if (basename(input_dir) != "input_R_Stat") {
  warning(paste0(
    "Folder name is not 'input_R_Stat': ", basename(input_dir),
    "\n  Continuing, but please verify the correct folder was selected."
  ))
}


# ========== Block 1.2: Create output_R_Stat ==========
#
# output_R_Stat is a sibling of input_R_Stat, both under [R_Toolkit]/.

parent_dir <- dirname(input_dir)
output_dir <- file.path(parent_dir, "output_R_Stat")

if (!dir.exists(output_dir)) {
  dir.create(output_dir)
  message(paste0("Created output_R_Stat: ", output_dir))
} else {
  message(paste0("output_R_Stat already exists: ", output_dir))
}


# ========== Block 1.3: Check Particle_R_*.csv Files ==========

particle_files <- list.files(
  path       = input_dir,
  pattern    = "^Particle_R_.*\\.csv$",
  full.names = TRUE
)
# Particle_R_Summary.csv holds totals, not particles: skip it if it was copied too.
particle_files <- particle_files[basename(particle_files) != "Particle_R_Summary.csv"]

if (length(particle_files) == 0) {
  stop(paste0(
    "No Particle_R_*.csv files found.\n",
    "  Checked in: ", input_dir
  ))
}

message(paste0(length(particle_files), " Particle_R_*.csv file(s) detected:"))
for (f in particle_files) message(paste0("  ", basename(f)))


# ========== Block 1.3b: Detect data source (scale vs eye) ==========
# Determined here (early) so the Sieve_Analysis.csv check below applies only to
# R_Scale data. A file is R_Scale-origin if it has a sieve_phi column, R_Eye-
# origin if not. A single run must be entirely one source; mixing stops.
src_flags <- vapply(particle_files, function(f) {
  cols <- colnames(read.csv(f, nrows = 0))
  if ("sieve_phi" %in% cols) "scale" else "eye"
}, character(1))

if (length(unique(src_flags)) > 1) {
  scale_f <- basename(particle_files[src_flags == "scale"])
  eye_f   <- basename(particle_files[src_flags == "eye"])
  stop(paste0(
    "Mixed data sources in input folder. A single run must be all R_Scale\n",
    "or all R_Eye. Separate them into different input folders.\n",
    "  R_Scale-origin (has sieve_phi): ", paste(scale_f, collapse = ", "), "\n",
    "  R_Eye-origin   (no sieve_phi) : ", paste(eye_f,   collapse = ", ")
  ))
}
data_source <- src_flags[1]
message(paste0("Data source detected: ", toupper(data_source),
               if (data_source == "eye")
                 "  (unweighted R statistics; no grain-size analysis)"
               else
                 "  (sieve-weighted statistics; full grain-size analysis)"))


# ========== Block 1.4: Check Sieve_Analysis.csv (R_Scale only) ==========

sieve_path <- file.path(input_dir, "Sieve_Analysis.csv")

if (data_source == "scale") {
  if (!file.exists(sieve_path)) {
    stop(paste0(
      "Sieve_Analysis.csv not found.\n",
      "  Expected: ", sieve_path
    ))
  }
  message(paste0("Sieve_Analysis.csv found: ", sieve_path))
} else {
  message("R_Eye data: Sieve_Analysis.csv not required (skipped).")
}

ans <- rstudioapi::showQuestion(
  title   = "Confirm",
  message = paste0(length(particle_files), " Particle_R_*.csv file(s) detected:\n",
                   paste(basename(particle_files), collapse = "\n"),
                   "\n\nProceed?"),
  ok      = "Proceed",
  cancel  = "Abort"
)
if (!ans) stop("Aborted by user.")


# ========== Block 1.5: R bin width (Histogram & Composition) ==========
#
# R bin width is shared by:
#   - the overall R histogram (used for R_mode calculation in Block 2)
#   - the grain-size-resolved R composition (Histogram_GrainSize_Stat_*.csv)
#
# The user selects a preset or enters a custom value.
# rstudioapi dialogs are used for consistency with Block 1.1 and Block 1.4.

R_MAX <- 0.913

bin_width_R <- NULL

repeat {
  choice <- rstudioapi::showQuestion(
    title   = "R Bin Width",
    message = paste0(
      "Select R bin width for histogram and grain-size composition:\n\n",
      "  Yes  = 0.025  (high resolution - standard)\n",
      "  No   = other options"
    ),
    ok     = "0.025",
    cancel = "Other options"
  )

  if (choice) {
    bin_width_R <- 0.025
    break
  } else {
    choice2 <- rstudioapi::showQuestion(
      title   = "R Bin Width - Other options",
      message = paste0(
        "Select R bin width:\n\n",
        "  Yes  = 0.050  (medium resolution)\n",
        "  No   = 0.100  (low resolution) / custom value"
      ),
      ok     = "0.050",
      cancel = "0.100 / custom"
    )

    if (choice2) {
      bin_width_R <- 0.050
      break
    } else {
      choice3 <- rstudioapi::showQuestion(
        title   = "R Bin Width - 0.100 or custom",
        message = "Select R bin width:",
        ok      = "0.100",
        cancel  = "Enter custom value"
      )

      if (choice3) {
        bin_width_R <- 0.100
        break
      } else {
        custom_str <- rstudioapi::showPrompt(
          title   = "Custom R Bin Width",
          message = paste0(
            "Enter a custom bin width.\n",
            "Must be a positive number less than ", R_MAX, ".\n",
            "(e.g. 0.075)"
          ),
          default = "0.075"
        )

        if (is.null(custom_str)) next  # cancelled -> loop back

        custom_val <- suppressWarnings(as.numeric(custom_str))
        if (is.na(custom_val) || custom_val <= 0 || custom_val >= R_MAX) {
          rstudioapi::showDialog(
            title   = "Invalid Value",
            message = paste0("'", custom_str, "' is not valid.\n",
                             "Please enter a positive number less than ", R_MAX, ".")
          )
          next  # loop back
        }
        bin_width_R <- custom_val
        break
      }
    }
  }
}

bin_width_R_comp <- bin_width_R
message(paste0("R bin width = ", bin_width_R,
               "  (histogram & grain-size composition)"))


# ========== Block 2: Read Sieve_Analysis.csv (R_Scale only) ==========

if (data_source == "scale") {

  sieve_df <- read.csv(sieve_path, stringsAsFactors = FALSE)

  # Validate required columns
  req_sieve <- c("SampleName", "sieve_phi", "wt_percent")
  miss_s    <- setdiff(req_sieve, colnames(sieve_df))
  if (length(miss_s) > 0) {
    stop(paste0("Sieve_Analysis.csv missing columns: ",
                paste(miss_s, collapse = ", ")))
  }

  # Round sieve_phi to 2 decimal places.
  # Sieve_Analysis.csv stores e.g. -4.5 (read as -4.5).
  # Particle_R_*.csv stores e.g. -4.50 (read as -4.5).
  # Both become the same numeric after round(..., 2), preventing
  # floating-point mismatches like -4.5 != -4.499999... in joins.
  sieve_df$sieve_phi <- round(sieve_df$sieve_phi, 2)

  sample_names <- unique(sieve_df$SampleName)
  message(paste0("Samples in Sieve_Analysis.csv: ",
                 paste(sample_names, collapse = ", ")))

}


# ========== Block 3: Read All Particle_R_*.csv Files ==========

# data_source was determined in Block 1.3b. Read all files and stack them.
particle_list <- lapply(particle_files, function(f) {
  df <- read.csv(f, stringsAsFactors = FALSE)
  if (data_source == "scale") {
    df$sieve_phi <- round(df$sieve_phi, 2)   # same rounding as sieve_df
  }
  df
})
particle_df <- do.call(rbind, particle_list)

# Validate required columns (column set depends on data source)
if (data_source == "scale") {
  req_part <- c("FolderName", "FileName", "ParticleID",
                "sieve_phi", "Scale_pxPerMm",
                "Area_px2", "Perimeter_px", "Major_px", "Minor_px",
                "D_arith_mm", "D_geo_mm",
                "D_Feret_min_mm", "D_Feret_max_mm",
                "Circ_I", "AR_I", "R")
} else {
  req_part <- c("FolderName", "FileName", "ParticleID",
                "Area_px2", "Perimeter_px", "Major_px", "Minor_px",
                "Circ_I", "AR_I", "R")
}
miss_p <- setdiff(req_part, colnames(particle_df))
if (length(miss_p) > 0) {
  stop(paste0("Particle_R_*.csv missing columns: ",
              paste(miss_p, collapse = ", ")))
}

message(paste0("Total particles loaded: ", nrow(particle_df)))

# Strip version suffix from FolderName to get the base SampleName.
# R_Scale/R_Eye append _v2, _v3, ... on re-analysis; the base name is used for
# matching (R_Scale: against Sieve_Analysis.csv; R_Eye: as the sample label).
particle_df$SampleName <- sub("_v[0-9]+$", "", particle_df$FolderName)

# One sample = one CSV file. Stops if both the original and _v2 are present.
stop_if_duplicate_samples(particle_files, particle_list)

message(paste0("FolderName -> SampleName mapping:"))
mapping <- unique(particle_df[, c("FolderName", "SampleName")])
for (i in seq_len(nrow(mapping))) {
  if (mapping$FolderName[i] != mapping$SampleName[i]) {
    message(paste0("  ", mapping$FolderName[i], "  ->  ", mapping$SampleName[i]))
  } else {
    message(paste0("  ", mapping$FolderName[i], "  (no suffix)"))
  }
}

if (data_source == "scale") {
  # Cross-check: every SampleName in Particle_R_*.csv must appear in
  # Sieve_Analysis.csv. A sample present in the particle data but missing
  # from the sieve data has no grain-size weights and cannot be processed.
  # Silently skipping it leaves an empty output that is easy to miss, so
  # instead we STOP with a clear message and let the user fix the input and
  # re-run. (A sample that is in Sieve_Analysis.csv but not in the particle
  # data is fine -- it is simply not processed.)
  part_samples <- unique(particle_df$SampleName)
  unmatched    <- setdiff(part_samples, sample_names)
  if (length(unmatched) > 0) {
    mismatch_msg <- paste0(
      "SampleName mismatch: some samples in Particle_R_*.csv are missing ",
      "from Sieve_Analysis.csv.\n\n",
      "  Particle_R_*.csv samples : ", paste(part_samples, collapse = ", "), "\n",
      "  Sieve_Analysis.csv samples: ", paste(sample_names, collapse = ", "), "\n",
      "  Missing from Sieve        : ", paste(unmatched, collapse = ", "), "\n\n",
      "Add the missing sample(s) to Sieve_Analysis.csv (or correct the ",
      "sample names so they match), then re-run R_Stat."
    )
    # Show a GUI dialog in RStudio; harmless / stubbed in headless runs.
    try(rstudioapi::showDialog("R_Stat - SampleName mismatch", mismatch_msg),
        silent = TRUE)
    stop(mismatch_msg)
  }
  # All particle samples are matched; process them (sieve order preserved).
  samples_to_process <- intersect(sample_names, part_samples)
} else {
  # R_Eye: no sieve data; process every sample found in Particle_R_*.csv.
  samples_to_process <- unique(particle_df$SampleName)
}
message(paste0("Samples to process: ",
               paste(samples_to_process, collapse = ", ")))


# ========== Block 4: Sample Loop ==========
#
# For each sample:
#   Block 4.1  R value statistics (weighted)
#   Block 4.2  Folk & Ward grain-size statistics
#   Block 4.3  Write Histogram_R_Stat_<sample>.csv
#   Block 4.4  Write Stats_R_Stat_ByClass_<sample>.csv
#   Block 4.5  Write Histogram_GrainSize_Stat_<sample>.csv
#
# Results from 4.1 are collected into summary_rows,
# which Block 5 combines into Stats_R_Stat_Summary.csv.

run_ts      <- format(Sys.time(), "%Y-%m-%d %H:%M:%S")
summary_rows <- vector("list", length(samples_to_process))
names(summary_rows) <- samples_to_process

for (s in samples_to_process) {

  message(paste0("\n--- Processing sample: ", s, " ---"))

  # ============================================================
  # R_Eye path: unweighted R statistics only (no grain-size data)
  # ============================================================
  # R_Eye data has no sieve_phi / wt_percent, so R cannot be weighted by the
  # grain-size distribution. Every particle is given equal weight (w = 1), and
  # the existing weighted_* helpers are reused with that uniform weight -- this
  # keeps the interpolation/binning method identical to the R_Scale path while
  # making the "unweighted" meaning explicit. Folk & Ward, ByClass, and
  # GrainSize outputs are skipped (they require sieve data). The histogram is
  # count-based. After writing, next advances to the following sample so the
  # R_Scale logic below is bypassed entirely.
  if (data_source == "eye") {

    particle_e <- particle_df[particle_df$SampleName == s, ]
    n_total    <- nrow(particle_e)
    message(paste0("  n_total = ", n_total, " particles (unweighted)"))

    # Uniform weight vector: reuse weighted_* helpers as plain (unweighted) stats.
    w_e <- rep(1, n_total)

    # --- Particle-level statistics (unweighted) ---
    R_mean <- mean(particle_e$R)
    R_sd   <- sd(particle_e$R)
    R_p10  <- weighted_percentile(particle_e$R, w_e, 10)
    R_p25  <- weighted_percentile(particle_e$R, w_e, 25)
    R_p50  <- weighted_percentile(particle_e$R, w_e, 50)
    R_p75  <- weighted_percentile(particle_e$R, w_e, 75)
    R_p90  <- weighted_percentile(particle_e$R, w_e, 90)
    R_mode <- weighted_mode_fn(particle_e$R, w_e, bin_width_R, x_max = R_MAX)

    R_uniformity <- R_p75 / R_p25

    # Weighted (here: unweighted) skewness and excess kurtosis via z-scores.
    if (!is.na(R_sd) && R_sd > 0) {
      z_e        <- (particle_e$R - R_mean) / R_sd
      R_skewness <- sum(z_e^3) / n_total
      R_kurtosis <- sum(z_e^4) / n_total - 3
    } else {
      R_skewness <- NA_real_
      R_kurtosis <- NA_real_
    }

    # --- Histogram (count-based) ---
    # Bins are anchored at R_MAX and step down by bin_width_R, identical to the
    # R_Scale path (Block 4.3), so the fractional bin lands at the low-R end.
    breaks_R_desc <- round(seq(R_MAX, 0, by = -bin_width_R), 8)
    if (tail(breaks_R_desc, 1) > 0) breaks_R_desc <- c(breaks_R_desc, 0)
    breaks_R <- rev(breaks_R_desc)
    n_bins_R <- length(breaks_R) - 1L

    hist_e <- data.frame(
      bin_lower = breaks_R[-length(breaks_R)],
      bin_upper = breaks_R[-1L],
      bin_mid   = round_half_up(
                    (breaks_R[-length(breaks_R)] + breaks_R[-1L]) / 2, 4),
      count     = integer(n_bins_R),
      freq      = numeric(n_bins_R)
    )
    bin_idx_e <- findInterval(particle_e$R, breaks_R, rightmost.closed = TRUE)
    bin_idx_e <- pmax(1L, pmin(bin_idx_e, n_bins_R))
    for (j in seq_len(n_bins_R)) {
      hist_e$count[j] <- sum(bin_idx_e == j)
    }
    total_c <- sum(hist_e$count)
    hist_e$freq <- if (total_c > 0) hist_e$count / total_c else 0

    out_hist_e <- file.path(output_dir, paste0("Histogram_R_Eye_", s, ".csv"))
    write.csv(hist_e, out_hist_e, row.names = FALSE)
    message(paste0("  Written: ", basename(out_hist_e)))

    # --- Bin-aggregated statistics (count-based, for R_Graph alignment) ---
    he_nz   <- hist_e[hist_e$count > 0, ]
    total_f <- sum(he_nz$freq)
    if (total_f > 0 && nrow(he_nz) > 0) {
      R_mode_bin <- he_nz$bin_mid[which.max(he_nz$freq)]
      R_mean_bin <- sum(he_nz$bin_mid * he_nz$freq) / total_f
      R_p25_bin  <- bin_percentile(he_nz$freq, he_nz$bin_mid, 0.25)
      R_p50_bin  <- bin_percentile(he_nz$freq, he_nz$bin_mid, 0.50)
      R_p75_bin  <- bin_percentile(he_nz$freq, he_nz$bin_mid, 0.75)
      R_mad_bin  <- sum(he_nz$count * abs(R_p50_bin - he_nz$bin_mid)) /
                    sum(he_nz$count)
    } else {
      R_mode_bin <- NA_real_
      R_mean_bin <- NA_real_
      R_p25_bin  <- NA_real_
      R_p50_bin  <- NA_real_
      R_p75_bin  <- NA_real_
      R_mad_bin  <- NA_real_
    }

    # --- Summary row (simple names, no grain-size columns) ---
    summary_rows[[s]] <- data.frame(
      SampleName   = s,
      n_total      = n_total,
      R_mean       = R_mean,
      R_sd         = R_sd,
      R_p10        = R_p10,
      R_p25        = R_p25,
      R_p50        = R_p50,
      R_p75        = R_p75,
      R_p90        = R_p90,
      R_mode       = R_mode,
      R_uniformity = R_uniformity,
      R_skewness   = R_skewness,
      R_kurtosis   = R_kurtosis,
      R_mean_bin   = R_mean_bin,
      R_p25_bin    = R_p25_bin,
      R_p50_bin    = R_p50_bin,
      R_p75_bin    = R_p75_bin,
      R_mode_bin   = R_mode_bin,
      R_mad_bin    = R_mad_bin,
      RunTimestamp = run_ts
    )

    next  # R_Eye sample done; skip the R_Scale logic below
  }


  # ---- Subset data for this sample ----

  sieve_s    <- sieve_df[sieve_df$SampleName == s, ]
  particle_s <- particle_df[particle_df$SampleName == s, ]

  # R-analyzed sieve classes: classes that have particle data in Particle_R_*.csv
  # AND wt_percent > 0.
  # R_analyzed flag has been removed from Sieve_Analysis.csv; the presence of
  # particle data is the sole criterion for inclusion in R statistics.
  phi_with_particles <- unique(round(particle_s$sieve_phi, 2))
  sieve_r <- sieve_s[sieve_s$sieve_phi %in% phi_with_particles &
                     sieve_s$wt_percent > 0, ]


  # ===== Block 4.1: R Value Statistics (weighted) =====
  #
  # Weight assignment rationale:
  #   Each sieve class i has wt_percent[i] and n_particles[i].
  #   We assign  w = wt_percent[i] / n_particles[i]  to every particle in
  #   class i.  This makes the total weight from class i proportional to
  #   wt_percent[i], so the class contributes its correct mass fraction
  #   to all weighted statistics.
  #
  #   Weights are NOT normalized to sum=1 here; weighted_percentile()
  #   handles normalization internally.

  # Count particles per sieve class
  n_class_df         <- as.data.frame(table(particle_s$sieve_phi),
                                       stringsAsFactors = FALSE)
  colnames(n_class_df) <- c("sieve_phi", "n_in_class")
  n_class_df$sieve_phi <- round(as.numeric(n_class_df$sieve_phi), 2)

  # Build weight lookup table: wt_percent / n_in_class
  wt_lookup <- merge(
    sieve_r[, c("sieve_phi", "wt_percent")],
    n_class_df,
    by  = "sieve_phi",
    all.x = TRUE
  )

  # Warn if any class with particle data has zero weight
  empty_cls <- wt_lookup$sieve_phi[is.na(wt_lookup$n_in_class) |
                                     wt_lookup$n_in_class == 0]
  if (length(empty_cls) > 0) {
    warning(paste0("Sample ", s,
                   ": class(es) with particle data but zero particles in CSV: phi = ",
                   paste(empty_cls, collapse = ", ")))
  }

  wt_lookup$weight <- ifelse(
    !is.na(wt_lookup$n_in_class) & wt_lookup$n_in_class > 0,
    wt_lookup$wt_percent / wt_lookup$n_in_class,
    NA_real_
  )

  # Attach weights to particle data
  particle_s <- merge(
    particle_s,
    wt_lookup[, c("sieve_phi", "weight")],
    by    = "sieve_phi",
    all.x = TRUE
  )
  particle_s <- particle_s[!is.na(particle_s$weight), ]

  n_total <- nrow(particle_s)
  message(paste0("  n_total = ", n_total, " particles with valid weights"))

  # --- Weighted mean and standard deviation ---
  # Population-weighted SD: sqrt( sum(w*(x-mu)^2) / sum(w) )
  sum_w      <- sum(particle_s$weight)
  R_mean_w   <- sum(particle_s$R * particle_s$weight) / sum_w
  R_var_w    <- sum(particle_s$weight * (particle_s$R - R_mean_w)^2) / sum_w
  R_sd_w     <- sqrt(R_var_w)

  # --- Weighted percentiles ---
  R_p10 <- weighted_percentile(particle_s$R, particle_s$weight, 10)
  R_p25 <- weighted_percentile(particle_s$R, particle_s$weight, 25)
  R_p50 <- weighted_percentile(particle_s$R, particle_s$weight, 50)
  R_p75 <- weighted_percentile(particle_s$R, particle_s$weight, 75)
  R_p90 <- weighted_percentile(particle_s$R, particle_s$weight, 90)

  # --- Mode ---
  R_mode <- weighted_mode_fn(particle_s$R, particle_s$weight, bin_width_R, x_max = R_MAX)

  # --- Uniformity: R_p75 / R_p25  ---
  # Analogous to the d75/d25 uniformity coefficient used in grain-size analysis.
  # Values close to 1 = highly uniform roundness; larger values = more spread.
  R_uniformity <- R_p75 / R_p25

  # --- Weighted skewness and excess kurtosis ---
  # Uses standardized z-scores: (R - mean) / sd
  # Excess kurtosis = raw kurtosis - 3  (= 0 for a normal distribution)
  if (R_sd_w > 0) {
    z_s          <- (particle_s$R - R_mean_w) / R_sd_w
    R_skewness   <- sum(particle_s$weight * z_s^3) / sum_w
    R_kurtosis   <- sum(particle_s$weight * z_s^4) / sum_w - 3
  } else {
    R_skewness <- NA_real_
    R_kurtosis <- NA_real_
  }


  # ===== Block 4.2: Folk & Ward Grain-Size Statistics =====
  #
  # Uses ALL sieve classes (regardless of whether R data exists), sorted coarse to fine
  # (ascending phi), to represent the full grain-size distribution.
  #
  # Convention adopted:
  #   - phi label = upper (finer) boundary of its sieve class
  #   - class interval = 0.5 phi (determined from data spacing)
  #   - CPF at phi_i = cumsum(wt_percent) from coarsest class up to
  #     and including class_i
  #   - the coarsest sieve class with wt = 0 serves as the 0% anchor
  #     (no grains coarser than that class boundary).
  #
  # Reference: Folk & Ward (1957), J. Sediment. Petrol., 27, 3-26.

  sieve_fw <- sieve_s[order(sieve_s$sieve_phi), ]   # ascending phi (coarse first)
  cpf_fw   <- cumsum(sieve_fw$wt_percent)            # CPF at each phi label
  phi_fw   <- sieve_fw$sieve_phi

  # Folk & Ward percentiles (interpolated via folk_ward_phi_at)
  fw_p5  <- folk_ward_phi_at(phi_fw, cpf_fw,  5)
  fw_p16 <- folk_ward_phi_at(phi_fw, cpf_fw, 16)
  fw_p25 <- folk_ward_phi_at(phi_fw, cpf_fw, 25)
  fw_p50 <- folk_ward_phi_at(phi_fw, cpf_fw, 50)
  fw_p75 <- folk_ward_phi_at(phi_fw, cpf_fw, 75)
  fw_p84 <- folk_ward_phi_at(phi_fw, cpf_fw, 84)
  fw_p95 <- folk_ward_phi_at(phi_fw, cpf_fw, 95)

  # Folk & Ward formulas (Folk & Ward 1957)
  # Mz  (inclusive graphic mean)
  # Si  (inclusive graphic standard deviation = sorting)
  # Sk  (inclusive graphic skewness)
  # KG  (graphic kurtosis)
  Mz_phi    <- (fw_p16 + fw_p50 + fw_p84) / 3
  sigma_phi <- (fw_p84 - fw_p16) / 4 + (fw_p95 - fw_p5) / 6.6
  Sk_phi    <- (fw_p16 + fw_p84 - 2 * fw_p50) / (2 * (fw_p84 - fw_p16)) +
               (fw_p5  + fw_p95 - 2 * fw_p50) / (2 * (fw_p95 - fw_p5))
  Kg_phi    <- (fw_p95 - fw_p5) / (2.44 * (fw_p75 - fw_p25))

  # Convert to mm
  # Mz_mm    : geometric mean grain size  [mm]  = 2^(-Mz_phi)
  # sigma_mm : Folk & Ward geometric sorting coefficient [dimensionless]
  #            = 2^(sigma_phi).  Values > 1; higher = worse sorting.
  Mz_mm    <- 2^(-Mz_phi)
  sigma_mm <- 2^(sigma_phi)

  message(paste0("  Mz_phi=", round(Mz_phi, 3),
                 "  sigma_phi=", round(sigma_phi, 3),
                 "  Mz_mm=", round(Mz_mm, 3), " mm"))


  # ===== Block 4.3: Write Histogram_R_Stat_<sample>.csv =====
  #
  # Columns:
  #   bin_lower      : lower bound of R bin
  #   bin_upper      : upper bound of R bin
  #   bin_mid        : midpoint  (bin_lower + bin_upper) / 2
  #                    stored via round_half_up(..., 4) to avoid Banker's Rounding
  #   count          : raw particle count in bin
  #   count_weighted : sum of particle weights in bin
  #                    (scale: wt_percent / n_in_class, unnormalized)
  #   freq_weighted  : count_weighted / sum(all count_weighted)
  #                    sums to 1 across all bins
  #
  # Bin generation: subtract bin_width_R from R_MAX down to 0.
  #   Fixing the upper boundary at R_MAX (0.913) ensures
  #   exact alignment with the R_Graph.R rebin boundaries (breaks_R_31).
  #   The fractional bin (R_MAX mod bin_width_R = 0.013) is placed at the low-R end.
  #   Example (bin_width_R = 0.025):
  #     [0.000, 0.013), [0.013, 0.038), ..., [0.888, 0.913]

  breaks_R_desc <- round(seq(R_MAX, 0, by = -bin_width_R), 8)
  if (tail(breaks_R_desc, 1) > 0) breaks_R_desc <- c(breaks_R_desc, 0)
  breaks_R <- rev(breaks_R_desc)
  n_bins_R <- length(breaks_R) - 1L

  hist_r <- data.frame(
    bin_lower      = breaks_R[-length(breaks_R)],
    bin_upper      = breaks_R[-1L],
    bin_mid        = round_half_up(
                       (breaks_R[-length(breaks_R)] + breaks_R[-1L]) / 2, 4),
    count          = integer(n_bins_R),
    count_weighted = numeric(n_bins_R),
    freq_weighted  = numeric(n_bins_R)
  )

  bin_idx_r <- findInterval(particle_s$R, breaks_R, rightmost.closed = TRUE)
  bin_idx_r <- pmax(1L, pmin(bin_idx_r, n_bins_R))

  for (j in seq_len(n_bins_R)) {
    mask                       <- bin_idx_r == j
    hist_r$count[j]            <- sum(mask)
    hist_r$count_weighted[j]   <- sum(particle_s$weight[mask])
  }

  total_cw <- sum(hist_r$count_weighted)
  hist_r$freq_weighted <- if (total_cw > 0) hist_r$count_weighted / total_cw else 0

  out_hist_r <- file.path(output_dir, paste0("Histogram_R_Scale_", s, ".csv"))
  write.csv(hist_r, out_hist_r, row.names = FALSE)
  message(paste0("  Written: ", basename(out_hist_r)))


  # ---- Bin-aggregated statistics (for alignment with R_Graph.R) ----
  #
  # Purpose:
  #   The histogram display in R_Graph.R is based on the bin definitions in hist_r.
  #   To ensure that the vertical reference lines (Mean/Median/Mode) on the graph
  #   match the annotation values, bin-based statistics are also written to Stats_R_Stat_Summary.csv.
  #
  # Calculation method:
  #   R_mean_bin  : sum(bin_mid * freq_weighted) / sum(freq_weighted)
  #   R_p50_bin   : linear interpolation of bin_mid at cumulative frequency 50%
  #   R_p25_bin   : linear interpolation of bin_mid at cumulative frequency 25%
  #   R_p75_bin   : linear interpolation of bin_mid at cumulative frequency 75%
  #   R_mode_bin  : bin_mid of the bin with the highest freq_weighted
  #   R_mad_bin   : sum(count_weighted * |R_p50_bin - bin_mid|) / sum(count_weighted)
  #                 (Dispersion: exactly matches the value displayed in R_Graph.R)
  #
  # Difference from particle-level statistics (R_mean_weighted, etc.):
  #   - Particle-level: calculated directly from individual particle R values -> high precision
  #   - Bin-aggregated: uses bin midpoints as representative values -> discretization error equal to bin width
  #   See the manual for details.

  hr_nz      <- hist_r[hist_r$freq_weighted > 0, ]
  total_f    <- sum(hr_nz$freq_weighted)

  if (total_f > 0 && nrow(hr_nz) > 0) {

    # Mode
    R_mode_bin <- hr_nz$bin_mid[which.max(hr_nz$freq_weighted)]

    # Mean
    R_mean_bin <- sum(hr_nz$bin_mid * hr_nz$freq_weighted) / total_f

    # Median / p25 / p75: linear interpolation of cumulative distribution
    R_p25_bin  <- bin_percentile(hr_nz$freq_weighted, hr_nz$bin_mid, 0.25)
    R_p50_bin  <- bin_percentile(hr_nz$freq_weighted, hr_nz$bin_mid, 0.50)
    R_p75_bin  <- bin_percentile(hr_nz$freq_weighted, hr_nz$bin_mid, 0.75)

    # Dispersion (MAD): same formula as the Dispersion (MAD) displayed in R_Graph.R
    R_mad_bin  <- sum(hr_nz$count_weighted * abs(R_p50_bin - hr_nz$bin_mid)) /
                  sum(hr_nz$count_weighted)

  } else {
    R_mode_bin <- NA_real_
    R_mean_bin <- NA_real_
    R_p25_bin  <- NA_real_
    R_p50_bin  <- NA_real_
    R_p75_bin  <- NA_real_
    R_mad_bin  <- NA_real_
  }


  # ===== Block 4.4: Write Stats_R_Stat_ByClass_<sample>.csv =====
  #
  # Columns:
  #   sieve_phi        : sieve class (phi, classes with particle data only)
  #   n                : particle count in this class
  #   n_flag           : sample size adequacy flag
  #                      "OK"        n >= 30  (statistically reliable)
  #                      "LOW_N"     10 <= n < 30  (use with caution)
  #                      "VERY_LOW_N" n < 10  (very low reliability)
  #   wt_percent       : weight percent from Sieve_Analysis.csv
  #   R_mean           : arithmetic mean of R within this class (unweighted)
  #   R_sd             : SD of R within this class (unweighted, NA if n < 2)
  #   R_mean_CI95_low  : 95% CI lower bound of R_mean (t distribution, NA if n < 2)
  #   R_mean_CI95_high : 95% CI upper bound of R_mean (t distribution, NA if n < 2)
  #   R_p50            : median R within this class (NA if n == 0)
  #
  # Within a sieve class, all particles are measured from the same image
  # set and carry the same sieve weight, so no further weighting is needed.
  #
  # Basis for confidence intervals:
  #   95% CI for the sample mean = R_mean +/- t(0.975, df=n-1) * R_sd / sqrt(n)
  #   For gravel classes (n < 10), the CI width can exceed 0.03;
  #   take care with significant figures in the statistics (see manual for details).

  class_list <- lapply(sieve_r$sieve_phi, function(phi_val) {
    sub   <- particle_s[particle_s$sieve_phi == phi_val, ]
    n_c   <- nrow(sub)
    wt_c  <- sieve_r$wt_percent[sieve_r$sieve_phi == phi_val]

    R_mean_c <- if (n_c > 0) mean(sub$R) else NA_real_
    R_sd_c   <- if (n_c > 1) sd(sub$R)   else NA_real_

    # 95% confidence interval (t-distribution, two-tailed)
    if (n_c > 1 && !is.na(R_sd_c) && R_sd_c > 0) {
      ci_half      <- qt(0.975, df = n_c - 1) * R_sd_c / sqrt(n_c)
      R_ci95_low   <- R_mean_c - ci_half
      R_ci95_high  <- R_mean_c + ci_half
    } else {
      R_ci95_low   <- NA_real_
      R_ci95_high  <- NA_real_
    }

    # Reliability flag based on particle count
    n_flag <- if (n_c < 10) "VERY_LOW_N" else if (n_c < 30) "LOW_N" else "OK"

    data.frame(
      sieve_phi        = phi_val,
      n                = n_c,
      n_flag           = n_flag,
      wt_percent       = wt_c,
      R_mean           = R_mean_c,
      R_sd             = R_sd_c,
      R_mean_CI95_low  = R_ci95_low,
      R_mean_CI95_high = R_ci95_high,
      R_p50            = if (n_c > 0) median(sub$R) else NA_real_
    )
  })
  class_stats <- do.call(rbind, class_list)

  out_byclass <- file.path(output_dir, paste0("Stats_R_Scale_ByClass_", s, ".csv"))
  write.csv(class_stats, out_byclass, row.names = FALSE)
  message(paste0("  Written: ", basename(out_byclass)))


  # ===== Block 4.5: Write Histogram_GrainSize_Stat_<sample>.csv =====
  #
  # Reformats the sieve data with explicit class boundaries.
  # Includes ALL classes (sorted coarse to fine).
  #
  # Convention (same as Folk & Ward section):
  #   phi label = upper (finer) class boundary
  #   class interval = smallest gap between adjacent phi values in data
  #
  # Columns:
  #   sieve_phi_lower : lower (coarser) boundary = phi_label - class_interval
  #   sieve_phi_upper : upper (finer)  boundary = phi_label
  #   sieve_phi_mid   : median grain size in this bin  = phi_label - class_interval/2
  #   wt_percent      : weight percent

  phi_sorted_all <- sort(unique(sieve_s$sieve_phi))
  class_int      <- min(diff(phi_sorted_all))   # e.g. 0.5 phi

  sieve_sorted <- sieve_s[order(sieve_s$sieve_phi), ]

  hist_gs <- data.frame(
    sieve_phi_lower = sieve_sorted$sieve_phi - class_int,
    sieve_phi_upper = sieve_sorted$sieve_phi,
    sieve_phi_mid   = sieve_sorted$sieve_phi - class_int / 2,
    wt_percent      = sieve_sorted$wt_percent
  )


  # ---- R composition columns ----
  #
  # For each grain-size class that has particle data in Particle_R_*.csv,
  # compute the weighted proportion of particles in each R sub-bin.
  #
  # Bin generation: R_MAX to 0 in steps of bin_width_R_comp (descending),
  # then reversed to ascending order.
  #   The fractional bin is placed at the low end [0, remainder),
  #     keeping high-R boundaries (Rounded, Well-rounded) exact.
  #
  # Example with bin_width_R_comp = 0.1, R_MAX = 0.913:
  #   bins: [0.000,0.013), [0.013,0.113), ..., [0.813,0.913]
  #   fractional bin width = 0.013 for all three bin_width options.
  #
  # Proportion = sum(weight[bin j]) / sum(weight[all bins in class])
  #   values in [0, 1]; row sum = 1.0 for classes with particle data.
  #   NA for classes without particle data.
  #
  # Column naming: R_0.000_0.013, R_0.013_0.113, ..., R_0.813_0.913

  # Generate bin boundaries descending from R_MAX, then reverse to ascending order.
  # The fractional bin (when R_MAX is not an exact multiple of bin_width_R_comp) is
  # placed at the low-R end ([0, remainder)).
  # For R_MAX = 0.913, remainder = 0.013 (common to all bin widths 0.1/0.05/0.025).
  R_comp_breaks_desc <- round(seq(R_MAX, 0, by = -bin_width_R_comp), 4)
  if (tail(R_comp_breaks_desc, 1) > 0) {
    R_comp_breaks_desc <- c(R_comp_breaks_desc, 0)
  }
  R_comp_breaks <- rev(R_comp_breaks_desc)   # reverse to ascending order
  n_R_comp_bins <- length(R_comp_breaks) - 1L

  R_comp_cols <- sprintf("R_%.3f_%.3f",
                         R_comp_breaks[-length(R_comp_breaks)],
                         R_comp_breaks[-1L])

  # Initialize all R composition columns with NA
  for (col in R_comp_cols) {
    hist_gs[[col]] <- NA_real_
  }

  # Fill R composition for classes that have particle data
  for (i in seq_len(nrow(hist_gs))) {

    phi_val <- hist_gs$sieve_phi_upper[i]   # phi label = upper boundary

    # Skip classes that have no particle data
    if (!phi_val %in% phi_with_particles) next

    # Particles in this class (particle_s already has weights attached)
    sub <- particle_s[particle_s$sieve_phi == phi_val, ]
    if (nrow(sub) == 0) next

    total_w <- sum(sub$weight)
    if (total_w <= 0) next

    # Assign each particle to an R sub-bin
    bin_idx_comp <- findInterval(sub$R, R_comp_breaks, rightmost.closed = TRUE)
    bin_idx_comp <- pmax(1L, pmin(bin_idx_comp, n_R_comp_bins))

    # Weighted proportion per R bin
    for (j in seq_len(n_R_comp_bins)) {
      mask <- bin_idx_comp == j
      hist_gs[i, R_comp_cols[j]] <- sum(sub$weight[mask]) / total_w
    }
  }

  out_gs <- file.path(output_dir, paste0("Histogram_GrainSize_Scale_", s, ".csv"))
  write.csv(hist_gs, out_gs, row.names = FALSE)
  message(paste0("  Written: ", basename(out_gs)))


  # ---- Collect this sample's summary row ----
  summary_rows[[s]] <- data.frame(
    SampleName           = s,
    n_total              = n_total,
    # ------ Particle-level statistics (conventional method) ------
    # Calculated directly from individual particle R values and weights (wt_percent / n_in_class).
    # Uses continuous values; no discretization error. Independent of bin width.
    # Recommended for publication and inter-sample comparison.
    R_mean_particle      = R_mean_w,
    R_sd_particle        = R_sd_w,
    R_p10_particle       = R_p10,
    R_p25_particle       = R_p25,
    R_p50_particle       = R_p50,
    R_p75_particle       = R_p75,
    R_p90_particle       = R_p90,
    R_mode_particle      = R_mode,
    R_uniformity         = R_uniformity,
    R_skewness           = R_skewness,
    R_kurtosis           = R_kurtosis,
    # ------ Bin-aggregated statistics (for alignment with R_Graph.R) ------
    # Calculated using bin_mid of hist_r as the representative value per bin.
    # Exactly matches the vertical line positions and annotation values on the R_Graph.R histogram.
    # Contains discretization error due to bin width (bin_width_R); see manual for details.
    R_mean_bin           = R_mean_bin,
    R_p25_bin            = R_p25_bin,
    R_p50_bin            = R_p50_bin,
    R_p75_bin            = R_p75_bin,
    R_mode_bin           = R_mode_bin,
    R_mad_bin            = R_mad_bin,
    # ------ Grain-size statistics (Folk & Ward 1957) ------
    Mz_phi               = Mz_phi,
    sigma_phi            = sigma_phi,
    Sk_phi               = Sk_phi,
    Kg_phi               = Kg_phi,
    Mz_mm                = Mz_mm,
    sigma_mm             = sigma_mm,
    RunTimestamp         = run_ts
  )

}  # end sample loop


# ========== Block 5: Write Stats_R_*_Summary.csv ==========

# Output name follows the data source (set in Block 3):
#   scale -> Stats_R_Scale_Summary.csv  (full statistics, sieve-weighted)
#   eye   -> Stats_R_Eye_Summary.csv    (unweighted R statistics only)
summary_df  <- do.call(rbind, summary_rows)
if (data_source == "eye") {
  summary_name <- "Stats_R_Eye_Summary.csv"
} else {
  summary_name <- "Stats_R_Scale_Summary.csv"
}
out_summary <- file.path(output_dir, summary_name)
write.csv(summary_df, out_summary, row.names = FALSE)
message(paste0("\nWritten: ", summary_name, "  (", nrow(summary_df), " sample(s))"))


# ========== Block 5.1: Record for the Methods section ==========
#
# Methods_R_Stat.txt has two parts:
#   [Record]     settings of this run and the number of particles per sample
#   [Draft text] English text that can be edited and used in a paper
# The text is built from the settings that were really used. Folder paths are
# not recorded, because they can contain a user name.

is_eye   <- data_source == "eye"
r_ver    <- paste0(R.version$major, ".", R.version$minor)
n_list   <- paste0("  ", summary_df$SampleName, ": ", summary_df$n_total)
col_p50  <- if (is_eye) "R_p50" else "R_p50_particle"

record <- c(
  "Methods record of R_Toolkit (R_Stat)",
  "",
  "[Record]",
  "Software              : R_Toolkit 2.1 (R_Stat.R)",
  paste0("R                     : ", r_ver),
  paste0("Date                  : ", run_ts),
  paste0("Data source           : ", if (is_eye) "R_Eye (no sieve analysis)"
                                    else "R_Scale (with sieve analysis)"),
  paste0("Weighting             : ", if (is_eye) "none (each particle counts equally)"
                                    else "mass of each sieve class / number of particles in the class"),
  paste0("R bin width           : ", bin_width_R, " (bins are counted down from ", R_MAX, ")"),
  paste0("Median and quartiles  : ", col_p50, " etc. from individual particles;"),
  "                        columns with _bin from bin midpoints",
  "Percentile method     : linear interpolation of the cumulative percentage;",
  "                        can differ slightly from MEDIAN() in spreadsheets",
  paste0("Standard deviation    : ", if (is_eye) "sample standard deviation (n - 1)"
                                    else "mass-weighted, divided by the sum of weights"),
  "Particles used for the statistics of R:",
  n_list
)

if (is_eye) {
  draft <- c(
    "Statistics of R were calculated with R_Toolkit version 2.1 (R_Stat; Takashimizu,",
    paste0("2026) in R ", r_ver, " (R Core Team). The mean, standard deviation, median and quartiles"),
    "were obtained from the individual particles, without weighting. The median and",
    "quartiles were determined by linear interpolation of the cumulative distribution."
  )
} else {
  draft <- c(
    "Statistics of R were calculated with R_Toolkit version 2.1 (R_Stat; Takashimizu,",
    paste0("2026) in R ", r_ver, " (R Core Team). Each particle was weighted by the mass"),
    "percentage of its sieve class divided by the number of particles measured in that",
    "class. The mean, standard deviation, median and quartiles were obtained from the",
    "weighted particles. The median and quartiles were determined by linear",
    "interpolation of the weighted cumulative distribution. Sieve classes without",
    "measured particles were not included in the statistics of R. Grain-size statistics",
    "were calculated by the graphic method of Folk & Ward (1957)."
  )
}
draft <- c(draft,
  paste0("The mode was determined from a histogram with a bin width of ", bin_width_R, "."))

refs <- c(
  "Takashimizu, Y., 2026, R_Toolkit, Zenodo, https://doi.org/10.5281/zenodo.20316299",
  "Takashimizu, Y. & Iiyoshi, M., 2016, Progress in Earth and Planetary Science,",
  "  3, 2, https://doi.org/10.1186/s40645-015-0078-x",
  if (!is_eye) "Folk, R. L. & Ward, W. C., 1957, Journal of Sedimentary Petrology, 27, 3-26.",
  "For R itself, run citation() in R."
)

methods_name <- "Methods_R_Stat.txt"
writeLines(c(record, "",
             "[Draft text]  Check the text and edit it before use.",
             "Set the roundness parameter R in italics, and keep the software R upright",
             "(this text file cannot show italics).", "", draft, "",
             "State in the text which median is reported (individual particles or bin midpoints).",
             "For the measurement itself, use Methods_<sample>.txt written by R_Eye or R_Scale.",
             "", "[References]", refs),
           file.path(output_dir, methods_name))
message(paste0("Written: ", methods_name))


# ========== Block 6: Final Message ==========

cat("\n============================================================\n")
cat("R_Stat completed.\n")
cat(paste0("Output folder: ", output_dir, "\n"))
cat(paste0("Samples processed: ",
           paste(samples_to_process, collapse = ", "), "\n"))
cat(paste0("Timestamp: ", run_ts, "\n"))
cat("============================================================\n\n")
