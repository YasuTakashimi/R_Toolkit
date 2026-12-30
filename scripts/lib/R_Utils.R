# ========================================================================
#
# helpers_R_Lab.R
#
# Shared helper functions for the R_Toolkit (R_Stat.R / R_Graph.R).
#
# Usage:
#   Sourced from both R_Stat.R and R_Graph.R via source("R_Utils.R").
#
# Functions:
#   1. weighted_percentile()  : weighted percentile estimation
#   2. weighted_mode_fn()     : weighted mode (most frequent value) estimation
#   3. folk_ward_phi_at()     : interpolation on the Folk & Ward cumulative curve
#   4. save_fig()             : PNG/PDF output of ggplot objects
#   5. bin_percentile()       : percentile from binned (histogram) frequencies
#   6. stop_if_duplicate_samples() : stop when one sample has two or more CSVs
#
# ========================================================================


# ---- weighted_percentile() ----
#
# Estimates the percentile of a weighted distribution using linear interpolation.
#
# Example:
#   R_mean <- weighted_percentile(R_vec, weight_vec, p = 50)
#   R_q25  <- weighted_percentile(R_vec, weight_vec, p = 25)
#
# Args:
#   x : numeric vector (any order)
#   w : numeric vector, non-negative weights (same length as x)
#   p : numeric vector, target percentiles [0, 100]
#
# Returns:
#   numeric vector (length = length(p))
#   Returns NA if x is empty.

weighted_percentile <- function(x, w, p) {
  if (length(x) == 0) return(rep(NA_real_, length(p)))
  if (length(x) == 1) return(rep(x, length(p)))   # one particle: approx() needs two points
  ord  <- order(x)
  x_s  <- x[ord]
  w_s  <- w[ord]
  cumw <- cumsum(w_s)
  pct  <- 100 * cumw / cumw[length(cumw)]   # scale to [0, 100]
  approx(x = pct, y = x_s, xout = p, rule = 2)$y
}


# ---- weighted_mode_fn() ----
#
# Estimates the mode using a weighted histogram.
# Divides the [0, x_max] interval into bins of width bin_width and returns
# the midpoint of the bin with the highest total weight.
#
# Bins are generated DESCENDING from x_max (the upper boundary is anchored
# at x_max), so the fractional bin -- present when x_max is not an exact
# multiple of bin_width -- lands at the LOW-value end. This matches the
# histogram bin boundaries used in R_Stat.R / R_Graph.R exactly, so the
# returned mode aligns with the displayed histogram.
#   Example (x_max = 0.913, bin_width = 0.025):
#     [0.000, 0.013), [0.013, 0.038), ..., [0.888, 0.913]
#
# x_max is a REQUIRED argument (no default): the caller must pass the domain
# upper bound explicitly. In this toolkit the R upper limit is R_MAX = 0.913,
# so callers pass x_max = R_MAX. Making it mandatory prevents silently
# computing the mode against the wrong upper bound.
#
# Example:
#   R_mode <- weighted_mode_fn(R_vec, weight_vec, bin_width = 0.05, x_max = R_MAX)
#
# Args:
#   x         : numeric vector, expected in [0, x_max] (e.g. R values)
#   w         : numeric vector, non-negative weights (same length as x)
#   bin_width : numeric, bin width (e.g. 0.05)
#   x_max     : numeric, domain upper bound (e.g. R_MAX = 0.913); REQUIRED
#
# Returns:
#   scalar (midpoint of the bin with the highest total weight)

weighted_mode_fn <- function(x, w, bin_width, x_max) {
  breaks_desc <- round(seq(x_max, 0, by = -bin_width), 8)
  if (tail(breaks_desc, 1) > 0) breaks_desc <- c(breaks_desc, 0)
  breaks  <- rev(breaks_desc)
  n_bins  <- length(breaks) - 1L
  bin_idx <- findInterval(x, breaks, rightmost.closed = TRUE)
  bin_idx <- pmax(1L, pmin(bin_idx, n_bins))          # clamp to valid range
  bin_w   <- vapply(seq_len(n_bins),
                    function(j) sum(w[bin_idx == j]),
                    numeric(1))
  modal_j <- which.max(bin_w)
  (breaks[modal_j] + breaks[modal_j + 1L]) / 2
}


# ---- folk_ward_phi_at() ----
#
# Interpolates phi at a given percentile on the Folk & Ward cumulative curve.
#
# Cumulative curve used in Folk & Ward grain-size statistics:
#   x-axis: phi values (ascending, coarse to fine)
#   y-axis: cumulative % finer (0 to ~100)
#         each phi represents the upper (finer) boundary of its class
#
# Returns NA when outside the measured range (y < min(cpf_vec) or y > max(cpf_vec));
# no extrapolation is performed.
#
# Example:
#   Mz_phi <- folk_ward_phi_at(phi_boundaries, cumul_percent, p = 50)
#   Q1_phi <- folk_ward_phi_at(phi_boundaries, cumul_percent, p = 25)
#
# Args:
#   phi_vec : numeric vector, phi values (ascending), paired with cpf_vec
#   cpf_vec : numeric vector, cumulative % finer [0, 100]
#   p       : scalar, target percentile [0, 100]
#
# Returns:
#   scalar phi value, or NA if out of range

folk_ward_phi_at <- function(phi_vec, cpf_vec, p) {
  if (p < min(cpf_vec) || p > max(cpf_vec)) return(NA_real_)
  approx(x = cpf_vec, y = phi_vec, xout = p)$y
}


# ---- save_fig() ----
#
# Saves a ggplot2 object as both PNG and PDF.
# Figure dimensions and DPI are read from global constants:
#   FIG_WIDTH_MM  : width [mm]
#   FIG_HEIGHT_MM : height [mm]
#   FIG_DPI       : resolution [dpi]
#   MM_PER_INCH   : unit conversion factor (25.4)
#
# PDF uses the pdf() function (to avoid cairo issues on Windows)
#
# Example:
#   save_fig(file.path(output_dir, "sample_Fig3.1_R_histogram"), p1)
#
# Args:
#   base_path : character, file path without extension (.png / .pdf added automatically)
#   plot      : ggplot object
#
# Returns:
#   invisible(NULL); PNG and PDF are written as side effects

save_fig <- function(base_path, plot,
                     height_mm = FIG_HEIGHT_MM) {

  png_path <- paste0(base_path, ".png")
  pdf_path <- paste0(base_path, ".pdf")

  # ---- PNG ----
  ggsave(
    filename = png_path,
    plot     = plot,
    width    = FIG_WIDTH_MM,
    height   = height_mm,
    units    = "mm",
    dpi      = FIG_DPI
  )

  # ---- PDF ----
  tryCatch({
    if (file.exists(pdf_path)) file.remove(pdf_path)
    ggsave(
      filename = pdf_path,
      plot     = plot,
      width    = FIG_WIDTH_MM,
      height   = height_mm,
      units    = "mm",
      dpi      = FIG_DPI
    )
    message(paste0("    Saved: ", basename(png_path),
                   "  /  ", basename(pdf_path)))
  }, error = function(e) {
    warning(paste0("  Failed to save PDF (file may be open or syncing): ",
                   basename(pdf_path), "\n  Only PNG was saved."))
    message(paste0("    Saved: ", basename(png_path), "  (PDF skipped)"))
  })
}


# ---- bin_percentile() ----
#
# Estimates a percentile from a histogram by linear interpolation of the
# bin midpoints on the cumulative frequency.
#
# Empty bins (freq = 0) are excluded first, so R_Stat.R and R_Graph.R always
# give the same value. If they were kept, the interpolation would start from
# the midpoint of an empty bin instead of the last bin that holds particles.
#
# approx() needs at least two points. When all particles fall into ONE bin,
# the midpoint of that bin is returned instead of stopping with an error.
#
# Args:
#   freq : numeric vector, frequency of each bin (any scale)
#   mid  : numeric vector, midpoint of each bin (ascending, same length)
#   q    : scalar, target cumulative fraction [0, 1] (0.5 = median)
#
# Returns:
#   scalar (R value)

bin_percentile <- function(freq, mid, q) {
  filled <- which(freq > 0)                 # bins that hold particles
  freq   <- freq[filled]
  mid    <- mid[filled]
  if (length(filled) == 1) return(mid)
  approx(x = cumsum(freq) / sum(freq), y = mid, xout = q,
         ties = "ordered", rule = 2)$y
}


# ---- stop_if_duplicate_samples() ----
#
# Each sample must come from exactly ONE Particle_R_*.csv file. If the original
# and a re-analyzed version (e.g. SampleA and SampleA_v2), or two copies of the
# same file, are both present, the same particles would be counted twice.
# This function stops with a message that lists the files.
#
# Args:
#   files  : character vector, paths of the Particle_R_*.csv files
#   tables : list of data.frames read from those files (same order)
#
# Returns:
#   invisible(NULL) when every sample comes from one file

stop_if_duplicate_samples <- function(files, tables) {

  # One row per (sample, file). "_v2", "_v3", ... are removed from FolderName.
  pairs <- do.call(rbind, lapply(seq_along(files), function(i) {
    base <- unique(sub("_v[0-9]+$", "", as.character(tables[[i]]$FolderName)))
    if (length(base) == 0) return(NULL)            # CSV without particles
    data.frame(sample = base, file = basename(files[i]),
               stringsAsFactors = FALSE)
  }))
  dup <- unique(pairs$sample[duplicated(pairs$sample)])
  if (length(dup) == 0) return(invisible(NULL))

  lines <- vapply(dup, function(d) {
    paste0("  ", d, " : ", paste(pairs$file[pairs$sample == d], collapse = ", "))
  }, character(1))
  msg <- paste0(
    "Two or more CSV files were found for the same sample.\n",
    "Using them together would count its particles twice.\n\n",
    paste(lines, collapse = "\n"), "\n\n",
    "Keep only the version you want to use in input_R_Stat, then re-run."
  )
  try(rstudioapi::showDialog("R_Toolkit - Duplicate sample", msg), silent = TRUE)
  stop(msg, call. = FALSE)
}
