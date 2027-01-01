# ============================================================
# R_Graph.R
# ------------------------------------------------------------
# Description:
#   Visualization script for roundness R and grain-size
#   distributions. Auto-detects the data source from output_R_Stat/:
#
#   R_Scale data (Histogram_R_Scale_*.csv) -- full figure set:
#     <sample>_Fig3.1_R_histogram_R_Scale.png / .pdf
#     <sample>_Fig3.2_GrainSize_histogram_R_Scale.png / .pdf
#     <sample>_Fig3.3_R_violin_by_grainsize_R_Scale.png / .pdf
#     <sample(s)>_Fig3.4_R_vs_GrainSize_quartiles_R_Scale.png / .pdf
#     Compare_R_mean.png / .pdf   (all samples combined)
#
#   R_Eye data (Histogram_R_Eye_*.csv) -- R histogram only:
#     <sample>_Fig3.1_R_histogram_R_Eye.png / .pdf   (count-based)
#
#   For R_Scale, "from_output" (output_R_Stat CSVs) and "from_raw"
#   (input_R_Stat raw CSVs) modes are both supported. A single run
#   plots one source only; mixed output stops with an error.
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
#
# Developed with AI coding assistance (Claude, Anthropic).
# Scientific design and adoption of methods by the author; AI also assisted with verification.
#
# Software : R (>= 4.0), RStudio
# Version  : 2.1
# ============================================================


# ========== Block 0: Libraries / Constants / Theme / Helpers ==========


# ---- 0.1 Libraries ----
#
# ggplot2    : figure rendering
# rstudioapi : folder-selection GUI (selectDirectory, showQuestion)

library(ggplot2)
library(rstudioapi)

cat("============================================================\n")
cat("R_Graph - Roundness & Grain-Size Visualization\n")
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


# ---- 0.2 Output constants ----
#
# All figure dimensions are managed here.
# Passed to ggsave() with units = "mm".
# cairo_pdf() does not accept mm directly,
# so mm-to-inch conversion (1 mm = 1/25.4 inch) is computed internally.

FIG_WIDTH_MM  <- 180          # figure width  [mm]
FIG_HEIGHT_MM <- 130          # figure height [mm]
FIG_DPI       <- 300          # resolution [dpi] (PNG only)
FIG_FONT      <- ""           # shared font for all figures (empty = system default sans)

MM_PER_INCH   <- 25.4         # conversion factor (fixed)


# ---- 0.2.1 Windows font setup ----
#
# On Windows, font names must be registered via windowsFonts() in advance.
# On macOS/Linux this block is skipped automatically.

if (Sys.info()[["sysname"]] == "Windows") {
  windowsFonts(Arial = windowsFont("Arial"))
}


# ---- 0.3 Shared ggplot2 theme ----
#
# base_family = FIG_FONT : unify all text to Arial
# theme_bw()             : white background with grid lines; suitable for publication
# Remove minor grid lines to improve readability

theme_histo <- theme_bw(base_family = FIG_FONT) +
  theme(
    panel.grid.major = element_blank(),
    panel.grid.minor = element_blank(),
    # Border: 0.25 pt black (all four sides)
    panel.border     = element_rect(colour = "black", linewidth = 0.25,
                                    fill = NA),
    # Tick marks: 0.25 pt black
    axis.ticks       = element_line(colour = "black", linewidth = 0.25),
    axis.ticks.length = unit(1.5, "mm"),
    plot.title       = element_text(size = 11, face = "bold", colour = "black"),
    axis.title       = element_text(size = 10,                colour = "black"),
    # Unify all axis text to size 7 (no per-figure override needed)
    axis.text        = element_text(size =  7,                colour = "black"),
    legend.text      = element_text(size =  9,                colour = "black"),
    legend.title     = element_text(size =  9,                colour = "black"),
    legend.key.size  = unit(4, "mm")
  )


# ---- 0.3.1 Italic R in figure text ----
#
# The roundness parameter R is always set in italics, so that it is not
# confused with the software R. ggplot2 cannot mix upright and italic letters
# in one ordinary string, so these labels are built as plotmath expressions.
#
#   R_AXIS             : axis title, italic R only
#   title_with_R()     : bold title "<before> R <after>" with a bold italic R
#   R_bin_legend_text(): legend text of the R bins
#                        "R_0.663_0.713" -> italic R + " 0.663-0.713"
#                        Other names (e.g. "Not analyzed") stay as they are.

R_AXIS <- quote(italic(R))

title_with_R <- function(before, after) {
  bquote(bold(.(before)) * bolditalic(R) * bold(.(after)))
}

R_bin_legend_text <- function(bin_names) {
  out <- lapply(bin_names, function(b) {
    if (grepl("^R[_ ][0-9.]+_[0-9.]+$", b)) {
      range_text <- sub("_", "-", sub("^R[_ ]", "", b))
      bquote(italic(R) ~ .(range_text))
    } else {
      bquote(.(b))
    }
  })
  as.expression(out)
}


# ---- 0.4 R_MAX / R color threshold ----
#
# R_MAX             : theoretical upper limit of R (Takashimizu & Iiyoshi 2016)
# R_COLOR_THRESHOLD : upper boundary of R bins shown in a single color in Fig 3.2.
#                     Bins with upper boundary <= this value are shown in one color;
#                     bins above this threshold receive a color gradient.

R_MAX             <- 0.913
R_COLOR_THRESHOLD <- 0.413

# ---- 0.5 Numeric display utility ----
#
# R's round() / sprintf() use IEC 60559 round-half-to-even (Banker's Rounding).
#   e.g. round(0.8005, 3) -> 0.800  (digit 0 is even, so it rounds down)
#
# round_half_up() implements conventional round-half-up using integer arithmetic.
#   floor(x * 10^digits + 0.5) avoids relying on floating-point behavior for the 0.5 case.
#
round_half_up <- function(x, digits = 0) {
  sign(x) * floor(abs(x) * 10^digits + 0.5) / 10^digits
}

# ---- 0.6 Tick interval of the percent axes (Fig 3.1, Fig 3.2) ----
#
# 2% steps are used normally. When the axis top exceeds PCT_AXIS_WIDE (one class
# holds most of the particles or weight), labels at 2% steps would overlap,
# so 5% steps are used instead.
#   top : numeric, upper end of the axis [%]

PCT_AXIS_WIDE <- 60

pct_breaks <- function(top) {
  step <- 2
  if (top > PCT_AXIS_WIDE) step <- 5
  seq(0, ceiling(top / step) * step, by = step)
}

# ---- 0.7 Mean / Median / Mode lines (Fig 3.1, Fig 3.2) ----
#
# STAT_LINE_COLORS : colours shared by the vertical lines and their legend.
#                    The names link each line to its colour, so the legend
#                    always matches the figure.
# LEGEND_LINE_GAP  : blank part at each end of a legend line, as a fraction of
#                    the key height (0 = the three lines touch each other).
# LEGEND_LINE_WIDTH: line width in the legend only; thicker than in the figure
#                    so that the colours are easy to tell apart.

STAT_LINE_COLORS  <- c("Mean" = "red", "Median" = "purple", "Mode" = "blue")
LEGEND_LINE_GAP   <- 0.20
LEGEND_LINE_WIDTH <- 0.5

# Draws one legend key: a vertical line that is shorter than the key.
# ggplot2 calls this function; data$colour is the colour of the key.
draw_key_stat_line <- function(data, params, size) {
  grid::segmentsGrob(
    x0 = 0.5, x1 = 0.5,
    y0 = LEGEND_LINE_GAP, y1 = 1 - LEGEND_LINE_GAP,
    gp = grid::gpar(col = data$colour, lwd = LEGEND_LINE_WIDTH * .pt,
                    lineend = "butt")
  )
}

message("Block 0 complete: libraries, constants, theme, helpers loaded.")


# ========== Block 1: Folder Selection / Mode Detection / Data Loading ==========


# ---- 1.1 Folder selection ----
#
# The primary input to R_Graph.R is the aggregated CSV in output_R_Stat/.
# The user selects output_R_Stat/;
# input_R_Stat (location of Sieve_Analysis.csv / Particle_R_*.csv) is
# resolved automatically as a sibling directory.

message("Select the output_R_Stat folder.")
output_dir <- rstudioapi::selectDirectory(caption = "Select output_R_Stat folder")

if (is.null(output_dir)) {
  stop("No folder selected. Script terminated.")
}

if (basename(output_dir) != "output_R_Stat") {
  warning(paste0(
    "Folder name is not 'output_R_Stat': ", basename(output_dir),
    "\n  Continuing, but please verify the correct folder was selected."
  ))
}

# input_R_Stat is a sibling directory of output_R_Stat
parent_dir <- dirname(output_dir)
input_dir  <- file.path(parent_dir, "input_R_Stat")

if (!dir.exists(input_dir)) {
  warning(paste0(
    "input_R_Stat not found: ", input_dir,
    "\n  from_raw mode will not be available."
  ))
}


# ---- 1.2 Mode / data-source detection ----
#
# data_source: "scale" (R_Scale-origin) or "eye" (R_Eye-origin), decided by
#   which histogram files R_Stat.R produced in output_R_Stat/.
#     Histogram_R_Scale_*.csv -> scale (full grain-size analysis)
#     Histogram_R_Eye_*.csv   -> eye   (R histogram only)
# mode: only "from_output" is supported for R_Eye (no raw recompute path).
#   For R_Scale, the existing from_output / from_raw logic is unchanged.

hist_scale_files <- list.files(output_dir, pattern = "^Histogram_R_Scale_.*\\.csv$")
hist_eye_files   <- list.files(output_dir, pattern = "^Histogram_R_Eye_.*\\.csv$")

if (length(hist_scale_files) > 0 && length(hist_eye_files) > 0) {
  stop(paste0(
    "Both R_Scale and R_Eye outputs found in output_R_Stat/.\n",
    "A single R_Graph run must plot one source only. Keep just one set."
  ))
}

if (length(hist_eye_files) > 0) {
  data_source <- "eye"
  mode        <- "from_output"
} else {
  data_source <- "scale"
  if (length(hist_scale_files) > 0) {
    mode <- "from_output"
  } else {
    mode <- "from_raw"
  }
}
message(paste0("Data source: ", toupper(data_source), "   Input mode: ", mode))


# ---- 1.3 Create output directory (output_R_Graph/) ----
#
# Output destination: sibling of input_R_Stat/ and output_R_Stat/
#   parent_dir/
#     input_R_Stat/
#     output_R_Stat/
#     output_R_Graph/   <- here
#
# parent_dir is already set in Block 1.2 as dirname(output_dir).

histo_dir <- file.path(parent_dir, "output_R_Graph")

if (!dir.exists(histo_dir)) {
  dir.create(histo_dir, recursive = TRUE)
  message(paste0("Created output dir: ", histo_dir))
} else {
  message(paste0("Output dir: ", histo_dir))
}


# ---- 1.4 Mode-specific data loading ----


if (data_source == "eye") {

  # --- R_Eye path: load Stats_R_Eye_Summary.csv and detect bin width ---
  # No Sieve_Analysis.csv, no grain-size files. The R histogram bin width is
  # read from Histogram_R_Eye_<sample>.csv (row 2, since row 1 is the fractional
  # bin). bin_width_R_comp is set equal to bin_width_R so the shared color
  # palette (Block 1.5) is built on the same bins as the histogram.

  summary_path <- file.path(output_dir, "Stats_R_Eye_Summary.csv")
  if (!file.exists(summary_path)) {
    stop(paste0("Stats_R_Eye_Summary.csv not found: ", summary_path,
                "\n  Run R_Stat.R on R_Eye data first."))
  }
  summary_df <- read.csv(summary_path, stringsAsFactors = FALSE)

  samples_to_process <- summary_df$SampleName

  hr_path     <- file.path(output_dir,
                           paste0("Histogram_R_Eye_", samples_to_process[1], ".csv"))
  hr_head     <- read.csv(hr_path, nrows = 3)
  bin_width_R <- round(hr_head$bin_upper[2] - hr_head$bin_lower[2], 4)
  message(paste0("bin_width_R detected: ", bin_width_R))

  # No grain-size composition; reuse the same bin width for the color palette.
  bin_width_R_comp <- bin_width_R
  message(paste0("bin_width_R_comp set to bin_width_R: ", bin_width_R_comp))

} else if (mode == "from_output") {

  # --- Stats_R_Scale_Summary.csv ---
  # Contains Folk & Ward statistics and R statistics. Used for console output and the Block 4 comparison plot.

  summary_path <- file.path(output_dir, "Stats_R_Scale_Summary.csv")
  if (!file.exists(summary_path)) {
    stop(paste0(
      "Stats_R_Scale_Summary.csv not found: ", summary_path,
      "\n  Run R_Stat.R first to generate output_R_Stat/, or use raw CSVs."
    ))
  }
  summary_df <- read.csv(summary_path, stringsAsFactors = FALSE)

  # --- Sieve_Analysis.csv ---
  # Provides grain-size class weights (wt_percent) used for grain-size plots.

  sieve_path <- file.path(input_dir, "Sieve_Analysis.csv")
  if (!file.exists(sieve_path)) stop(paste0("Sieve_Analysis.csv not found: ", sieve_path))
  sieve_df           <- read.csv(sieve_path, stringsAsFactors = FALSE)
  sieve_df$sieve_phi <- round(sieve_df$sieve_phi, 2)

  sample_names       <- unique(sieve_df$SampleName)
  samples_to_process <- intersect(sample_names, summary_df$SampleName)

  # --- Auto-detect bin_width_R from the first row of Histogram_R_*.csv ---
  # bin_upper[1] - bin_lower[1] = bin width

  hr_path     <- file.path(output_dir,
                            paste0("Histogram_R_Scale_", samples_to_process[1], ".csv"))
  hr_head     <- read.csv(hr_path, nrows = 3)
  # Because bins are generated descending from R_MAX, the first bin (row 1) is a fractional bin.
  # Use the second bin (row 2) to obtain the correct bin width.
  bin_width_R <- round(hr_head$bin_upper[2] - hr_head$bin_lower[2], 4)
  message(paste0("bin_width_R detected: ", bin_width_R))

  # --- Auto-detect bin_width_R_comp from column names of Histogram_GrainSize_*.csv ---
  # Because bins are generated descending from R_MAX, the first bin is fractional (width 0.013).
  # Use the second bin's column name to obtain the correct bin width.
  # Column name pattern example: "R_0.013_0.113"
  #   strsplit("R_0.013_0.113", "_") -> c("R", "0.013", "0.113")
  #   difference = 0.113 - 0.013 = 0.100 is the bin width

  gs_path     <- file.path(output_dir,
                            paste0("Histogram_GrainSize_Scale_", samples_to_process[1], ".csv"))
  gs_cols     <- colnames(read.csv(gs_path, nrows = 0))
  r_comp_cols <- grep("^R_[0-9]", gs_cols, value = TRUE)

  if (length(r_comp_cols) >= 2) {
    parts            <- strsplit(r_comp_cols[2], "_")[[1]]   # second bin
    bounds           <- as.numeric(parts[2:3])
    bin_width_R_comp <- round(bounds[2] - bounds[1], 4)
    message(paste0("bin_width_R_comp detected: ", bin_width_R_comp))
  } else if (length(r_comp_cols) == 1) {
    parts            <- strsplit(r_comp_cols[1], "_")[[1]]   # only one bin
    bounds           <- as.numeric(parts[2:3])
    bin_width_R_comp <- round(bounds[2] - bounds[1], 4)
    message(paste0("bin_width_R_comp detected (single bin): ", bin_width_R_comp))
  } else {
    warning("R composition columns not found in Histogram_GrainSize_*.csv.")
    bin_width_R_comp <- NA_real_
  }

} else {

  # from_raw mode

  # --- Sieve_Analysis.csv ---

  sieve_path <- file.path(input_dir, "Sieve_Analysis.csv")
  if (!file.exists(sieve_path)) stop(paste0("Sieve_Analysis.csv not found: ", sieve_path))
  sieve_df           <- read.csv(sieve_path, stringsAsFactors = FALSE)
  sieve_df$sieve_phi <- round(sieve_df$sieve_phi, 2)
  sample_names       <- unique(sieve_df$SampleName)

  # --- Particle_R_*.csv ---

  particle_files <- list.files(
    input_dir, pattern = "^Particle_R_.*\\.csv$", full.names = TRUE
  )
  # Particle_R_Summary.csv holds totals, not particles: skip it if it was copied too.
  particle_files <- particle_files[basename(particle_files) != "Particle_R_Summary.csv"]
  if (length(particle_files) == 0) {
    stop(paste0("No Particle_R_*.csv files found in: ", input_dir))
  }

  particle_list <- lapply(particle_files, function(f) {
    df           <- read.csv(f, stringsAsFactors = FALSE)
    df$sieve_phi <- round(df$sieve_phi, 2)
    df
  })
  particle_df <- do.call(rbind, particle_list)
  message(paste0("Total particles loaded: ", nrow(particle_df)))

  # Strip version suffix from FolderName for matching with Sieve_Analysis.csv.
  # R_Scale.ijm appends _v2, _v3, ... on re-analysis, but Sieve_Analysis.csv
  # always uses the base sample name (e.g. "H1", not "H1_v3").
  particle_df$SampleName <- sub("_v[0-9]+$", "", particle_df$FolderName)

  # One sample = one CSV file. Stops if both the original and _v2 are present.
  stop_if_duplicate_samples(particle_files, particle_list)

  unmatched <- setdiff(unique(particle_df$SampleName), sample_names)
  if (length(unmatched) > 0) {
    warning(paste0(
      "SampleName(s) not in Sieve_Analysis.csv: ",
      paste(unmatched, collapse = ", "), " -> skipped."
    ))
  }
  samples_to_process <- intersect(sample_names, unique(particle_df$SampleName))

  # --- R bin width dialog (shared by Fig 3.1 histogram and Fig 3.2 composition) ---
  # Identical to R_Stat.R Block 1.5: one preset chain plus a custom value option.
  # A single bin width is used for both the R histogram and the R composition
  # (bin_width_R_comp <- bin_width_R), matching R_Stat.R.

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

}  # end mode branch


message(paste0("Samples to process: ", paste(samples_to_process, collapse = ", ")))


# ---- 1.5 R bin structure calculation (shared by all figures) ----
#
# Now that bin_width_R_comp is known, generate all bin structures here.
# Generation logic is identical to R_Stat.R Block 4.5 (descending from R_MAX).
#
# R_comp_breaks  : bin boundary vector (ascending, length n_R_comp_bins + 1)
# R_comp_cols    : bin name vector e.g. "R_0.013_0.113" (length n_R_comp_bins)
# R_inner_breaks : inner boundaries excluding the two ends (0 and R_MAX) (for reference)
# R_bin_colors   : per-bin colors (bins with upper <= R_COLOR_THRESHOLD share one color; higher bins get gradient)
# R_bin_colors_gs: Fig 3.2 palette with "Not analyzed" added

R_comp_breaks_desc <- round(seq(R_MAX, 0, by = -bin_width_R_comp), 4)
if (tail(R_comp_breaks_desc, 1) > 0) {
  R_comp_breaks_desc <- c(R_comp_breaks_desc, 0)
}
R_comp_breaks  <- rev(R_comp_breaks_desc)
n_R_comp_bins  <- length(R_comp_breaks) - 1L
R_comp_cols    <- sprintf("R_%.3f_%.3f",
                           R_comp_breaks[-length(R_comp_breaks)],
                           R_comp_breaks[-1L])

# In from_output mode, CSV column names (r_comp_col_names) are used as R_comp_cols.
# Because R_Stat.R bin boundaries (ascending from 0) may not align with R_Graph.R recalculation (descending from R_MAX),
# CSV column names are treated as authoritative and R_comp_breaks is back-calculated from them.
if (mode == "from_output" && exists("r_comp_col_names") && length(r_comp_col_names) > 0) {
  R_comp_cols   <- r_comp_col_names
  n_R_comp_bins <- length(R_comp_cols)
  # Extract boundary values from column names such as "R_0.000_0.025"
  bounds_list   <- lapply(R_comp_cols, function(col) {
    parts <- strsplit(col, "_")[[1]]
    as.numeric(parts[2:3])
  })
  lowers        <- sapply(bounds_list, function(x) x[1])
  uppers        <- sapply(bounds_list, function(x) x[2])
  R_comp_breaks <- unique(sort(c(lowers, uppers)))
}

R_inner_breaks <- R_comp_breaks[-c(1L, length(R_comp_breaks))]

# R bin color palette
#
# R 0.000_0.413 (most angular): red (low_col)
# legend_bins (bins >= R_COLOR_THRESHOLD): rainbow spectrum
#   - first bin (lowest roundness): red tones
#   - last bin (highest roundness = R_MAX): blue
# Bin boundary values are taken directly from column names (avoids floating-point error)

bin_lower_from_name <- function(bin_name) {
  parts <- strsplit(bin_name, "_")[[1]]
  as.numeric(parts[length(parts) - 1])
}
bin_upper_from_name <- function(bin_name) {
  parts <- strsplit(bin_name, "_")[[1]]
  as.numeric(parts[length(parts)])
}

r_bin_lowers <- sapply(R_comp_cols, bin_lower_from_name)
r_bin_uppers <- sapply(R_comp_cols, bin_upper_from_name)

low_col <- "#d7191c"   # most angular consolidated bin (red)

# Bins shown individually in the legend: bin_lower >= R_COLOR_THRESHOLD
legend_bins <- R_comp_cols[r_bin_lowers >= R_COLOR_THRESHOLD]
n_legend    <- length(legend_bins)

# Rainbow spectrum: first (low-R end) = red, last (high-R end = R_MAX) = blue
legend_colors <- if (n_legend > 0) {
  colorRampPalette(c("#e41a1c", "#ff7f00", "#ffff00", "#4daf4a", "#2171b5"))(n_legend)
} else {
  character(0)
}

# Full bin color map (used to compute hist_r_s$R_bin_col for Fig 3.1)
all_cols     <- ifelse(r_bin_uppers <= R_COLOR_THRESHOLD,
                       low_col,
                       legend_colors[match(R_comp_cols, legend_bins)])
R_bin_colors <- setNames(all_cols, R_comp_cols)

# Color mapping for legend (Fig 3.2 only)
R_bin_colors_gs <- c(
  "Not analyzed"  = "grey70",
  "R 0.000_0.413" = low_col,
  if (n_legend > 0) setNames(legend_colors, legend_bins) else character(0)
)

message(paste0("Legend bins: n = ", n_legend,
               "  [", legend_bins[1], " ... ", legend_bins[n_legend], "]"))

message(paste0("R bins: n = ", n_R_comp_bins,
               ",  width = ", bin_width_R_comp,
               ",  breaks = [0, ", paste(R_comp_breaks[-1], collapse=", "), "]"))
message("Block 1 complete.")


# ============================================================
# Helper: build the Fig 3.1 R-histogram ggplot object
# ============================================================
# Shared by the R_Scale sample loop (Block 2) and the R_Eye block, so the
# histogram's appearance is defined in exactly one place. The caller supplies a
# hist_r frame already realigned to R_MAX-anchored bins and carrying the columns
# bin_lower, bin_upper, bin_mid, count_weighted, freq_weighted. For R_Eye these
# "weighted" columns hold plain counts/frequencies (uniform weight), so the same
# code renders both. Statistics (mean/median/mode) and labels are passed in.
#   y_axis_label lets the caller distinguish weighted vs. count-based frequency.
build_R_histogram_plot <- function(hist_r, R_mean_v, R_p50_v, R_mode_v,
                                    n_total_v, sample_label,
                                    y_axis_label = "Weighted frequency [%]") {

  # Assign fill colors (same rule as the original Fig 3.1 code).
  r_col_idx       <- findInterval(hist_r$bin_mid,
                                  R_comp_breaks[-length(R_comp_breaks)],
                                  rightmost.closed = TRUE)
  r_col_idx       <- pmax(1L, pmin(r_col_idx, n_R_comp_bins))
  hist_r$R_bin_col <- ifelse(hist_r$bin_upper <= R_COLOR_THRESHOLD,
                             low_col,
                             R_bin_colors[r_col_idx])

  hist_r$freq_pct <- hist_r$freq_weighted * 100

  # X-axis display range (exclude bins below R_COLOR_THRESHOLD).
  hist_r_plot <- hist_r[hist_r$bin_lower >= R_COLOR_THRESHOLD, ]

  y_max_31     <- max(hist_r_plot$freq_pct, na.rm = TRUE)
  y_ceiling_31 <- y_max_31 * 1.15

  # Dispersion (MAD) on the R scale, weighted by count_weighted.
  R_mad_31 <- sum(hist_r$count_weighted * abs(R_p50_v - hist_r$bin_mid)) /
              sum(hist_r$count_weighted)

  annot_31 <- paste0(
    "n = ",                n_total_v, "\n",
    "Mean = ",             sprintf("%.3f", round_half_up(R_mean_v, 3)), "\n",
    "Md = ",               sprintf("%.3f", round_half_up(R_p50_v,  3)), "\n",
    "Dispersion (MAD) = ", sprintf("%.3f", round_half_up(R_mad_31, 3)), "\n",
    "Mode = ",             sprintf("%.3f", round_half_up(R_mode_v, 3))
  )

  ggplot(hist_r_plot,
         aes(xmin = bin_lower, xmax = bin_upper,
             ymin = 0,         ymax = freq_pct,
             fill = R_bin_col)) +
    geom_rect(colour = "black", linewidth = 0.2, na.rm = TRUE) +
    scale_fill_identity() +
    geom_vline(aes(xintercept = R_mean_v, colour = "Mean"),
               linewidth = 0.25, key_glyph = draw_key_stat_line) +
    geom_vline(aes(xintercept = R_p50_v,  colour = "Median"),
               linewidth = 0.25, key_glyph = draw_key_stat_line) +
    geom_vline(aes(xintercept = R_mode_v, colour = "Mode"),
               linewidth = 0.25, key_glyph = draw_key_stat_line) +
    annotate("text", x = R_COLOR_THRESHOLD + 0.005, y = y_max_31,
             label = annot_31, size = 3, hjust = 0, vjust = 1, colour = "black") +
    scale_x_continuous(
      limits = c(R_COLOR_THRESHOLD, R_MAX),
      breaks = sort(unique(c(hist_r_plot$bin_lower, hist_r_plot$bin_upper))),
      expand = expansion(mult = c(0, 0.01))
    ) +
    scale_y_continuous(
      limits = c(0, y_ceiling_31),
      breaks = pct_breaks(y_ceiling_31),
      expand = expansion(mult = c(0, 0))
    ) +
    scale_colour_manual(
      name   = NULL,
      values = STAT_LINE_COLORS
    ) +
    labs(
      title = title_with_R(paste0(sample_label, "  \u2014  "), " histogram"),
      x     = R_AXIS,
      y     = y_axis_label
    ) +
    theme_histo +
    theme(
      legend.position = "bottom",
      axis.text.x     = element_text(angle = 90, hjust = 1, vjust = 0.5,
                                     size = 7, colour = "black"),
      axis.text.y     = element_text(size = 7, colour = "black"),
      plot.margin     = margin(t = 5, r = 5, b = 10, l = 5, unit = "mm")
    )
}


# ============================================================
# R_Eye block: Fig 3.1 only (count-based R histogram)
# ============================================================
# For R_Eye data there is no grain-size information, so only Fig 3.1 is drawn,
# using the shared helper build_R_histogram_plot(). Each sample's
# Histogram_R_Eye_<s>.csv (already R_MAX-anchored, count-based) is loaded, the
# unweighted statistics are taken from Stats_R_Eye_Summary.csv, and the figure
# is saved as <s>_Fig3.1_R_histogram_R_Eye. After this block the R_Scale logic
# (Block 2 onward) is skipped via the data_source guards.

if (data_source == "eye") {

  for (s in samples_to_process) {

    message(paste0("\n--- Plotting sample (R_Eye): ", s, " ---"))

    hist_path <- file.path(output_dir, paste0("Histogram_R_Eye_", s, ".csv"))
    if (!file.exists(hist_path)) {
      warning(paste0("Histogram_R_Eye_", s, ".csv not found; skipped."))
      next
    }
    hist_r_s <- read.csv(hist_path, stringsAsFactors = FALSE)

    # The helper expects count_weighted / freq_weighted columns. R_Eye is
    # unweighted, so map the count-based columns onto those names directly.
    hist_r_s$count_weighted <- hist_r_s$count
    hist_r_s$freq_weighted  <- hist_r_s$freq

    # Statistics from Stats_R_Eye_Summary.csv (unweighted; simple names).
    srow     <- summary_df[summary_df$SampleName == s, ]
    R_mean_e <- srow$R_mean[1]
    R_p50_e  <- srow$R_p50[1]
    R_mode_e <- srow$R_mode[1]
    n_tot_e  <- srow$n_total[1]

    p31_eye <- build_R_histogram_plot(
      hist_r       = hist_r_s,
      R_mean_v     = R_mean_e,
      R_p50_v      = R_p50_e,
      R_mode_v     = R_mode_e,
      n_total_v    = n_tot_e,
      sample_label = s,
      y_axis_label = "Frequency [%]"   # count-based, not weighted
    )

    save_fig(file.path(histo_dir, paste0(s, "_Fig3.1_R_histogram_R_Eye")), p31_eye)
  }

  message("\nR_Eye plotting complete (Fig 3.1 only).")
}


# ========== Block 2: Sample Loop ==========
#
# from_output mode: load aggregated CSVs from output_R_Stat/ and plot.
# from_raw mode: compute minimal statistics from sieve_df / particle_df and plot.
#
# For each sample, create 3 figures and save PNG and PDF to histo_dir.
# Folk & Ward statistics are printed to the console in a batch after the loop.


# ---- Helper: get R bin color from an R value (for Fig 3.3 violin) ----
# Values below R_COLOR_THRESHOLD are mapped to low_col (the color of "R 0.000_0.413").
# Values at or above use the corresponding color from R_bin_colors based on R_comp_breaks intervals.
r_to_color_fn <- function(r_val) {
  if (is.na(r_val)) return(NA_character_)
  if (r_val < R_COLOR_THRESHOLD) {
    return(unname(R_bin_colors_gs[["R 0.000_0.413"]]))
  }
  idx <- findInterval(r_val, R_comp_breaks, rightmost.closed = TRUE)
  idx <- max(1L, min(idx, length(R_comp_cols)))
  bin_name <- R_comp_cols[idx]
  unname(R_bin_colors[[bin_name]])
}


# ---- Helper: build color-violin polygons from weighted data ----
#
# df       : data.frame with columns (class_label, R_value, wt)
# classes_chr : class labels (character vector in ascending order)
# max_width   : maximum half-width of the violin (in X-axis units)
# n_grid      : density estimation resolution (number of grid points on the R axis)
#
# Return value: list(polys, outlines)
#   polys    : data.frame(x, y, quad_id, fill_color)
#              Each quad_id has 4 rows (4 vertices of a trapezoid), one fill segment between adjacent grid points.
#              fill_color is the R bin color corresponding to the trapezoid midpoint R value.
#   outlines : data.frame(x, y, group)
#              Outline polygon for each violin (closed), for drawing in black.
#
# [Preventing thin tails]
#   Setting density() from/to to fixed values (R_COLOR_THRESHOLD/R_MAX) causes kernel
#   bleed-through into regions with no data, producing thin tails.
#   Setting from/to to the actual data range of each class,
#     and zeroing grid points where density is below 1% of the peak, removes them.
build_colored_violin <- function(df, classes_chr,
                                  max_width = 0.4, n_grid = 200) {
  all_quads    <- list()
  all_outlines <- list()
  quad_id      <- 0L

  for (i in seq_along(classes_chr)) {
    cls <- classes_chr[i]
    sub <- df[as.character(df$class_label) == cls, ]
    sub <- sub[!is.na(sub$R_value) & sub$wt > 0, ]

    if (nrow(sub) < 2 || length(unique(sub$R_value)) < 2) next

    # Normalize weights
    w_norm <- sub$wt / sum(sub$wt)

    # Density estimation range: restrict to the actual data range (clamped to R_COLOR_THRESHOLD..R_MAX)
    from_v <- max(R_COLOR_THRESHOLD, min(sub$R_value))
    to_v   <- min(R_MAX,             max(sub$R_value))
    if (from_v >= to_v) next

    # Explicitly specify bandwidth (default bw.nrd0 ignores weights and produces a warning)
    # No theoretically optimal bandwidth exists for weighted data,
    # so compute a Silverman's rule equivalent bandwidth from the weighted standard deviation.
    wt_mean <- sum(w_norm * sub$R_value)
    wt_sd   <- sqrt(sum(w_norm * (sub$R_value - wt_mean)^2))
    bw_val  <- if (wt_sd > 0) {
      1.06 * wt_sd * length(sub$R_value)^(-0.2)  # Silverman's rule of thumb
    } else {
      bw.nrd0(sub$R_value)
    }

    d <- tryCatch(
      density(sub$R_value, weights = w_norm,
              bw   = bw_val,
              from = from_v, to = to_v,
              n = n_grid),
      error = function(e) NULL
    )
    if (is.null(d)) next

    max_d <- max(d$y)
    if (max_d <= 0) next

    # Zero out density below 1% of peak to remove thin tails
    d$y[d$y < max_d * 0.01] <- 0

    hw <- d$y / max_d * max_width

    # ---- Fill segments (trapezoids) ----
    for (k in seq_len(n_grid - 1L)) {
      r1  <- d$x[k];     r2  <- d$x[k + 1L]
      hw1 <- hw[k];      hw2 <- hw[k + 1L]

      if (hw1 + hw2 <= 0) next  # skip zero-width trapezoids

      r_mid <- (r1 + r2) / 2
      color <- r_to_color_fn(r_mid)

      quad_id <- quad_id + 1L
      all_quads[[quad_id]] <- data.frame(
        x          = c(i + hw1, i + hw2, i - hw2, i - hw1),
        y          = c(r1,      r2,      r2,      r1),
        quad_id    = quad_id,
        fill_color = color,
        stringsAsFactors = FALSE
      )
    }

    # ---- Outline (closed polygon): right side -> left side -> close at right start ----
    all_outlines[[i]] <- data.frame(
      x     = c(i + hw,        rev(i - hw)),
      y     = c(d$x,           rev(d$x)),
      group = i,
      stringsAsFactors = FALSE
    )
  }

  polys    <- if (length(all_quads) > 0L)    do.call(rbind, all_quads)    else NULL
  outlines <- if (length(all_outlines) > 0L) do.call(rbind, all_outlines) else NULL
  list(polys = polys, outlines = outlines)
}


# ---- Collector lists ----
# fw_table_rows : Folk & Ward statistics for console output
# r_stats_rows  : for the Block 3 comparison plot (summary_df is absent in from_raw mode)
# quartile_rows : for Fig 3.4 (R and grain-size quartiles)
fw_table_rows  <- vector("list", length(samples_to_process))
r_stats_rows   <- vector("list", length(samples_to_process))
quartile_rows  <- vector("list", length(samples_to_process))
names(fw_table_rows)  <- samples_to_process
names(r_stats_rows)   <- samples_to_process
names(quartile_rows)  <- samples_to_process


# R_Eye data was fully handled above (Fig 3.1 only). The R_Scale figures below
# (Fig 3.2/3.3/3.4 and the comparison plot) are grain-size based, so for R_Eye
# this loop runs over an empty set and the post-loop sections are guarded too.
samples_for_scale_plots <- if (data_source == "eye") character(0) else samples_to_process

for (s in samples_for_scale_plots) {

  message(paste0("\n--- Plotting sample: ", s, " ---"))

  sieve_s <- sieve_df[sieve_df$SampleName == s, ]
  # sieve_r (R-analyzed classes) is set inside each mode block below,
  # based on which sieve classes actually have particle data.
  # (R_analyzed flag has been removed from Sieve_Analysis.csv.)


  # ============================================================
  # Fetch data (mode-specific)
  # ============================================================

  if (mode == "from_output") {

    # Load aggregated CSVs
    hist_r_s <- read.csv(
      file.path(output_dir, paste0("Histogram_R_Scale_", s, ".csv")),
      stringsAsFactors = FALSE
    )
    class_stats_s <- read.csv(
      file.path(output_dir, paste0("Stats_R_Scale_ByClass_", s, ".csv")),
      stringsAsFactors = FALSE
    )
    hist_gs_full_s <- read.csv(
      file.path(output_dir, paste0("Histogram_GrainSize_Scale_", s, ".csv")),
      stringsAsFactors = FALSE
    )

    # Retrieve R composition column names (pattern e.g. "R_0.000_0.113")
    r_comp_col_names <- grep("^R_[0-9]", colnames(hist_gs_full_s), value = TRUE)

    # Retain grain-size histogram base columns separately
    hist_gs_s <- hist_gs_full_s[, c("sieve_phi_lower", "sieve_phi_upper",
                                     "sieve_phi_mid",   "wt_percent")]

    # R-analyzed classes = sieve classes that appear in the ByClass CSV
    # (these are the classes that had particle data in R_Stat.R).
    phi_with_particles <- round(class_stats_s$sieve_phi, 2)
    sieve_r <- sieve_s[round(sieve_s$sieve_phi, 2) %in% phi_with_particles &
                       sieve_s$wt_percent > 0, ]

    # Retrieve statistics from Stats_R_Stat_Summary
    # Column names follow R_Stat.R output (particle-level statistics).
    st        <- summary_df[summary_df$SampleName == s, ]
    R_mean_w  <- st$R_mean_particle
    R_sd_w    <- st$R_sd_particle
    R_p50     <- st$R_p50_particle
    R_mode    <- st$R_mode_particle
    n_total   <- st$n_total
    Mz_phi    <- st$Mz_phi
    sigma_phi <- st$sigma_phi
    Sk_phi    <- st$Sk_phi
    Kg_phi    <- st$Kg_phi
    Mz_mm     <- st$Mz_mm
    sigma_mm  <- st$sigma_mm

    # Compute R_p25 and R_p75 from hist_r_s (weighted cumulative distribution)
    # Note: including zero-frequency bins causes duplicate cumsum values and approx() warnings,
    #     so only bins with freq_weighted > 0 are used to build the cumulative distribution.
    hist_r_sorted <- hist_r_s[order(hist_r_s$bin_mid), ]
    hr_nz <- hist_r_sorted[hist_r_sorted$freq_weighted > 0, ]
    if (nrow(hr_nz) >= 2) {
      cumsum_freq <- cumsum(hr_nz$freq_weighted)
      R_p25 <- approx(x = cumsum_freq, y = hr_nz$bin_mid, xout = 0.25)$y
      R_p75 <- approx(x = cumsum_freq, y = hr_nz$bin_mid, xout = 0.75)$y
    } else {
      R_p25 <- NA_real_
      R_p75 <- NA_real_
    }

  } else {

    # from_raw: compute the minimum statistics needed for visualization

    particle_s <- particle_df[particle_df$SampleName == s, ]

    # R-analyzed classes = sieve classes that have particle data
    # (R_analyzed flag has been removed; presence of particle data is the criterion).
    phi_with_particles <- unique(round(particle_s$sieve_phi, 2))
    sieve_r <- sieve_s[round(sieve_s$sieve_phi, 2) %in% phi_with_particles &
                       sieve_s$wt_percent > 0, ]

    # ---- Weighting (same logic as R_Stat.R Block 4.1) ----
    n_class_df           <- as.data.frame(table(particle_s$sieve_phi),
                                           stringsAsFactors = FALSE)
    colnames(n_class_df) <- c("sieve_phi", "n_in_class")
    n_class_df$sieve_phi <- round(as.numeric(n_class_df$sieve_phi), 2)

    wt_lookup <- merge(
      sieve_r[, c("sieve_phi", "wt_percent")],
      n_class_df, by = "sieve_phi", all.x = TRUE
    )
    wt_lookup$weight <- ifelse(
      !is.na(wt_lookup$n_in_class) & wt_lookup$n_in_class > 0,
      wt_lookup$wt_percent / wt_lookup$n_in_class,
      NA_real_
    )
    particle_s <- merge(
      particle_s, wt_lookup[, c("sieve_phi", "weight")],
      by = "sieve_phi", all.x = TRUE
    )
    particle_s <- particle_s[!is.na(particle_s$weight), ]

    # ---- R statistics ----
    n_total  <- nrow(particle_s)
    sum_w    <- sum(particle_s$weight)
    R_mean_w <- sum(particle_s$R * particle_s$weight) / sum_w
    R_var_w  <- sum(particle_s$weight * (particle_s$R - R_mean_w)^2) / sum_w
    R_sd_w   <- sqrt(R_var_w)
    R_p25    <- weighted_percentile(particle_s$R, particle_s$weight, 25)
    R_p50    <- weighted_percentile(particle_s$R, particle_s$weight, 50)
    R_p75    <- weighted_percentile(particle_s$R, particle_s$weight, 75)
    R_mode   <- weighted_mode_fn(particle_s$R, particle_s$weight, bin_width_R, x_max = R_MAX)

    # ---- R-value histogram ----
    # Bin boundaries: generated by subtracting bin_width_R from R_MAX (0.913) downward.
    # Same approach as R_comp_breaks (R_MAX as the upper anchor).
    # If R_MAX is not an exact multiple of bin_width_R, the first bin [0, ...] is smaller than the rest.
    breaks_R_desc <- seq(R_MAX, 0, by = -bin_width_R)
    if (tail(breaks_R_desc, 1) > 0) breaks_R_desc <- c(breaks_R_desc, 0)
    breaks_R <- rev(breaks_R_desc)
    n_bins_R <- length(breaks_R) - 1L
    hist_r_s <- data.frame(
      bin_lower      = breaks_R[-length(breaks_R)],
      bin_upper      = breaks_R[-1L],
      bin_mid        = round_half_up((breaks_R[-length(breaks_R)] + breaks_R[-1L]) / 2, 4),
      count          = integer(n_bins_R),
      count_weighted = numeric(n_bins_R),
      freq_weighted  = numeric(n_bins_R)
    )
    bin_idx_r <- findInterval(particle_s$R, breaks_R, rightmost.closed = TRUE)
    bin_idx_r <- pmax(1L, pmin(bin_idx_r, n_bins_R))
    for (j in seq_len(n_bins_R)) {
      mask                       <- bin_idx_r == j
      hist_r_s$count[j]          <- sum(mask)
      hist_r_s$count_weighted[j] <- sum(particle_s$weight[mask])
    }
    total_cw             <- sum(hist_r_s$count_weighted)
    hist_r_s$freq_weighted <- if (total_cw > 0) hist_r_s$count_weighted / total_cw else 0

    # ---- Grain-size histogram ----
    phi_sorted_all <- sort(unique(sieve_s$sieve_phi))
    class_int      <- min(diff(phi_sorted_all))
    sieve_sorted   <- sieve_s[order(sieve_s$sieve_phi), ]
    hist_gs_s <- data.frame(
      sieve_phi_lower = sieve_sorted$sieve_phi - class_int,
      sieve_phi_upper = sieve_sorted$sieve_phi,
      sieve_phi_mid   = sieve_sorted$sieve_phi - class_int / 2,
      wt_percent      = sieve_sorted$wt_percent
    )

    # ---- R composition (same logic as R_Stat.R Block 4.5) ----
    R_comp_breaks_desc <- round(seq(R_MAX, 0, by = -bin_width_R_comp), 4)
    if (tail(R_comp_breaks_desc, 1) > 0) {
      R_comp_breaks_desc <- c(R_comp_breaks_desc, 0)
    }
    R_comp_breaks_fr <- rev(R_comp_breaks_desc)
    n_R_comp_bins_fr <- length(R_comp_breaks_fr) - 1L
    r_comp_col_names <- sprintf("R_%.3f_%.3f",
                                R_comp_breaks_fr[-length(R_comp_breaks_fr)],
                                R_comp_breaks_fr[-1L])

    hist_gs_full_s <- hist_gs_s
    for (col in r_comp_col_names) hist_gs_full_s[[col]] <- NA_real_

    for (i in seq_len(nrow(hist_gs_s))) {
      phi_val <- hist_gs_s$sieve_phi_upper[i]
      # Include only classes that have particle data (R_analyzed removed).
      if (!round(phi_val, 2) %in% phi_with_particles) next
      sub <- particle_s[particle_s$sieve_phi == phi_val, ]
      if (nrow(sub) == 0) next
      total_w <- sum(sub$weight)
      if (total_w <= 0) next
      bin_idx_comp <- findInterval(sub$R, R_comp_breaks_fr, rightmost.closed = TRUE)
      bin_idx_comp <- pmax(1L, pmin(bin_idx_comp, n_R_comp_bins_fr))
      for (j in seq_len(n_R_comp_bins_fr)) {
        mask <- bin_idx_comp == j
        hist_gs_full_s[i, r_comp_col_names[j]] <- sum(sub$weight[mask]) / total_w
      }
    }

    # ---- R statistics by grain-size class ----
    class_list <- lapply(sieve_r$sieve_phi, function(phi_val) {
      sub <- particle_s[particle_s$sieve_phi == phi_val, ]
      n_c <- nrow(sub)
      data.frame(
        sieve_phi  = phi_val,
        n          = n_c,
        wt_percent = sieve_r$wt_percent[sieve_r$sieve_phi == phi_val],
        R_mean     = if (n_c > 0)  mean(sub$R)   else NA_real_,
        R_sd       = if (n_c > 1)  sd(sub$R)     else NA_real_,
        R_p50      = if (n_c > 0)  median(sub$R) else NA_real_
      )
    })
    class_stats_s <- do.call(rbind, class_list)

    # ---- Folk & Ward grain-size statistics ----
    sieve_fw  <- sieve_s[order(sieve_s$sieve_phi), ]
    cpf_fw    <- cumsum(sieve_fw$wt_percent)
    phi_fw    <- sieve_fw$sieve_phi
    fw_p5     <- folk_ward_phi_at(phi_fw, cpf_fw,  5)
    fw_p16    <- folk_ward_phi_at(phi_fw, cpf_fw, 16)
    fw_p25    <- folk_ward_phi_at(phi_fw, cpf_fw, 25)
    fw_p50    <- folk_ward_phi_at(phi_fw, cpf_fw, 50)
    fw_p75    <- folk_ward_phi_at(phi_fw, cpf_fw, 75)
    fw_p84    <- folk_ward_phi_at(phi_fw, cpf_fw, 84)
    fw_p95    <- folk_ward_phi_at(phi_fw, cpf_fw, 95)
    Mz_phi    <- (fw_p16 + fw_p50 + fw_p84) / 3
    sigma_phi <- (fw_p84 - fw_p16) / 4 + (fw_p95 - fw_p5) / 6.6
    Sk_phi    <- (fw_p16 + fw_p84 - 2 * fw_p50) / (2 * (fw_p84 - fw_p16)) +
                 (fw_p5  + fw_p95 - 2 * fw_p50) / (2 * (fw_p95 - fw_p5))
    Kg_phi    <- (fw_p95 - fw_p5) / (2.44 * (fw_p75 - fw_p25))
    Mz_mm     <- 2^(-Mz_phi)
    sigma_mm  <- 2^(sigma_phi)

  }  # end mode branch


  # ---- Compute Folk & Ward P25, P50, P75 (common to both modes) ----
  # For the new Fig 3.4 graph (obtain Median and Q1/Q3)
  # sieve_s is available in both modes.
  {
    sieve_fw_c <- sieve_s[order(sieve_s$sieve_phi), ]
    cpf_fw_c   <- cumsum(sieve_fw_c$wt_percent)
    phi_fw_c   <- sieve_fw_c$sieve_phi
    fw_p25     <- folk_ward_phi_at(phi_fw_c, cpf_fw_c, 25)
    fw_p50     <- folk_ward_phi_at(phi_fw_c, cpf_fw_c, 50)
    fw_p75     <- folk_ward_phi_at(phi_fw_c, cpf_fw_c, 75)
  }


  # ---- Fig 3.1: realign hist_r_s to R_MAX-anchored bins (both modes) ----
  #
  # from_raw mode:
  #   breaks_R is already generated by subtracting from R_MAX -> hist_r_s is correct. No change needed.
  #
  # from_output mode:
  #   CSV was generated by R_Stat.R ascending from 0 (0, 0.025, ..., 0.875, 0.900).
  #   As a result, the maximum bin upper bound is 0.900 instead of 0.913, and 0.413 is
  #   not a bin boundary (it falls between 0.400 and 0.425).
  #   Reaggregate using R_MAX-anchored bin boundaries (breaks_R_31),
  #     to align the maximum bin to [0.888, 0.913] and the minimum display bin to [0.413, 0.438].
  #
  # Reaggregation logic:
  #   Use findInterval to determine which new bin [lo, hi] each CSV bin midpoint (bin_mid) falls into,
  #   then accumulate freq_weighted and count_weighted.

  breaks_R_31_desc <- round(seq(R_MAX, 0, by = -bin_width_R), 8)
  if (tail(breaks_R_31_desc, 1) > 0) breaks_R_31_desc <- c(breaks_R_31_desc, 0)
  breaks_R_31 <- rev(breaks_R_31_desc)

  if (mode == "from_output") {
    n_bins_31 <- length(breaks_R_31) - 1L
    hist_r_31 <- data.frame(
      bin_lower      = breaks_R_31[-length(breaks_R_31)],
      bin_upper      = breaks_R_31[-1L],
      bin_mid        = round_half_up((breaks_R_31[-length(breaks_R_31)] + breaks_R_31[-1L]) / 2, 4),
      count_weighted = numeric(n_bins_31),
      freq_weighted  = numeric(n_bins_31),
      stringsAsFactors = FALSE
    )
    for (j in seq_len(nrow(hist_r_s))) {
      mid_j  <- hist_r_s$bin_mid[j]
      freq_j <- hist_r_s$freq_weighted[j]
      if (is.na(mid_j) || is.na(freq_j) || freq_j == 0) next
      idx <- findInterval(mid_j, breaks_R_31, rightmost.closed = TRUE)
      idx <- max(1L, min(idx, n_bins_31))
      hist_r_31$freq_weighted[idx]  <- hist_r_31$freq_weighted[idx]  + freq_j
      if ("count_weighted" %in% colnames(hist_r_s)) {
        hist_r_31$count_weighted[idx] <- hist_r_31$count_weighted[idx] +
                                           hist_r_s$count_weighted[j]
      }
    }
    hist_r_s <- hist_r_31
  }
  # In from_raw mode, hist_r_s already uses the same bin structure as
  # breaks_R_31, so no rebinning is needed.


  # ---- Recompute all statistics from reaggregated hist_r_s (both modes) ----
  #
  # Purpose:
  #   Ensure the bin definitions used for hist_r_s (plotting) and for statistics
  #   (annotations/vertical lines) are fully aligned. This resolves inconsistencies between
  #   particle-level values (from R_Stat.R) and bin-midpoint-based values.
  #
  # Statistics to recompute:
  #   R_mode    = midpoint of the modal bin
  #   R_mean_w  = weighted mean (sum(bin_mid * freq) / sum(freq))
  #   R_p50     = linear interpolation at cumulative 50% (Median)
  #   R_p25     = linear interpolation at cumulative 25%
  #   R_p75     = linear interpolation at cumulative 75%
  #
  # Interpolation: R_p25, R_p50, R_p75 are linearly interpolated on the CDF.
  #   The CDF is evaluated at the midpoint of each bin.
  if (nrow(hist_r_s) > 0 && sum(hist_r_s$freq_weighted) > 0) {

    # Mode: midpoint of the modal bin
    mode_idx <- which.max(hist_r_s$freq_weighted)
    R_mode   <- hist_r_s$bin_mid[mode_idx]

    # Mean: weighted average (weighted mean of bin midpoints)
    total_freq <- sum(hist_r_s$freq_weighted)
    R_mean_w   <- sum(hist_r_s$bin_mid * hist_r_s$freq_weighted) / total_freq

    # Median / p25 / p75: linear interpolation of cumulative distribution
    bin_mid_vec <- hist_r_s$bin_mid

    # bin_percentile() is in R_Utils.R (shared with R_Stat.R)
    R_p50 <- bin_percentile(hist_r_s$freq_weighted, bin_mid_vec, 0.50)
    R_p25 <- bin_percentile(hist_r_s$freq_weighted, bin_mid_vec, 0.25)
    R_p75 <- bin_percentile(hist_r_s$freq_weighted, bin_mid_vec, 0.75)
  }


  # ---- (Fig 3.1 fill colors are now assigned inside build_R_histogram_plot) ----


  # ---- Determine which classes are R-analyzed (for color coding in Fig 3.2) ----
  # R_analyzed flag has been removed. A class is "analyzed" when its R
  # composition columns contain data (not all NA). The R composition columns
  # live in hist_gs_full_s (hist_gs_s holds only the base columns), so the
  # flag is computed there. Both frames are sorted by sieve_phi_upper first
  # to keep their row order aligned.
  hist_gs_s      <- hist_gs_s[order(hist_gs_s$sieve_phi_upper), ]
  hist_gs_full_s <- hist_gs_full_s[order(hist_gs_full_s$sieve_phi_upper), ]
  analyzed_flag  <- sapply(seq_len(nrow(hist_gs_full_s)), function(i) {
    vals <- as.numeric(hist_gs_full_s[i, r_comp_col_names])
    if (all(is.na(vals))) 0L else 1L
  })
  hist_gs_s$R_analyzed <- analyzed_flag


  # ============================================================
  # Convert R composition to long format (for Fig 3.2 stacked bars)
  # ============================================================
  #
  # Use R bin names (r_comp_col_names) directly as R_bin.
  # Height = wt_percent * R_prop
  # Classes with no particle data (analyzed flag == 0) are grouped as "Not analyzed".
  # Segments with the same phi and R_bin are summed by aggregate().

  rows_long <- lapply(seq_len(nrow(hist_gs_s)), function(i) {
    wt_pct  <- hist_gs_s$wt_percent[i]
    r_flag  <- hist_gs_s$R_analyzed[i]

    if (is.na(r_flag) || r_flag != 1) {
      data.frame(
        sieve_phi_mid = hist_gs_s$sieve_phi_mid[i],
        bar_width     = hist_gs_s$sieve_phi_upper[i] - hist_gs_s$sieve_phi_lower[i],
        R_bin         = "Not analyzed",
        height        = wt_pct,
        stringsAsFactors = FALSE
      )
    } else {
      props <- as.numeric(hist_gs_full_s[i, r_comp_col_names])
      data.frame(
        sieve_phi_mid = hist_gs_s$sieve_phi_mid[i],
        bar_width     = hist_gs_s$sieve_phi_upper[i] - hist_gs_s$sieve_phi_lower[i],
        R_bin         = r_comp_col_names,
        height        = wt_pct * props,
        stringsAsFactors = FALSE
      )
    }
  })
  hist_gs_long <- do.call(rbind, rows_long)

  hist_gs_long <- aggregate(
    height ~ sieve_phi_mid + bar_width + R_bin,
    data = hist_gs_long, FUN = sum, na.action = na.omit
  )

  # Remove NA and zero values (eliminate visual noise)
  hist_gs_long <- hist_gs_long[!is.na(hist_gs_long$height) & hist_gs_long$height > 0, ]

  # CRITICAL: aggregate() converts R_bin to factor,
  # so convert back to character before assigning the new value "R 0.000_0.413".
  # Assigning a value not in factor levels would produce NA.
  hist_gs_long$R_bin <- as.character(hist_gs_long$R_bin)

  # Bin names to consolidate into "R 0.000_0.413" = all bins not in legend_bins
  low_bin_names <- R_comp_cols[!(R_comp_cols %in% legend_bins)]
  hist_gs_long$R_bin[hist_gs_long$R_bin %in% low_bin_names] <- "R 0.000_0.413"

  # Define all levels to show in the legend
  all_legend_levels <- c("Not analyzed", "R 0.000_0.413",
                         if (n_legend > 0) legend_bins else character(0))

  # Add dummy rows for legend levels absent from the data.
  # Dummy rows have height 0 and X coordinate outside the data range (-9999) -> hidden by coord_cartesian.
  # This solves a problem that cannot be addressed with scale_fill_manual(drop = FALSE):
  # legend color swatches for levels absent from the data would otherwise appear blank.
  existing_bins <- unique(hist_gs_long$R_bin)
  missing_bins  <- setdiff(all_legend_levels, existing_bins)
  if (length(missing_bins) > 0) {
    dummy_df <- data.frame(
      sieve_phi_mid = -9999,
      bar_width     = 0,
      R_bin         = missing_bins,
      height        = 0,
      stringsAsFactors = FALSE
    )
    hist_gs_long <- rbind(hist_gs_long, dummy_df)
  }

  # Set factor levels in the correct order
  hist_gs_long$R_bin <- factor(hist_gs_long$R_bin, levels = all_legend_levels)


  # ============================================================
  # Fig 3.1: R-value histogram (weighted) -- built via shared helper
  # ============================================================
  # Color assignment, MAD, annotation, and the ggplot are all inside
  # build_R_histogram_plot() so the R_Scale and R_Eye paths render identically.
  p31 <- build_R_histogram_plot(
    hist_r       = hist_r_s,
    R_mean_v     = R_mean_w,
    R_p50_v      = R_p50,
    R_mode_v     = R_mode,
    n_total_v    = n_total,
    sample_label = s,
    y_axis_label = "Weighted frequency [%]"
  )

  save_fig(file.path(histo_dir, paste0(s, "_Fig3.1_R_histogram_R_Scale")), p31)


  # ============================================================
  # Fig 3.2: grain-size histogram (phi scale)
  # ============================================================
  #
  # x-axis : sieve_phi_mid (phi value)
  # y-axis : weight percent [%]
  # bars  : no particle data  -> solid gray ("Not analyzed")
  #        has particle data  -> stacked by R bin (R_bin_colors)
  # annotation: Mz[phi], sigma[phi], Mz[mm] (top-right of panel)
  # bar width: class interval * 0.85 (gap for readability)

  y_max_32  <- max(aggregate(height ~ sieve_phi_mid,
                              data = hist_gs_long, FUN = sum)$height,
                   na.rm = TRUE)

  # Statistics annotation: Md, Sorting (MAD), Mode
  #
  # Md   = fw_p50 [phi] (Folk & Ward median, phi scale)
  # Mode = sieve_phi_mid [phi] of the modal class (midpoint of the class with the highest weight fraction)
  #
  # Sorting (MAD) = phi-scale weighted mean absolute deviation
  #   MAD_phi = sum(X_i * |Md_phi - phi_i|) / sum(X_i)
  #   A sorting index analogous to Folk & Ward sigma_I.
  #   Because phi is a log scale, the negative-value issue that arises with mm normalization does not occur.
  #   Unit: [phi].
  mode_idx_32  <- which.max(hist_gs_s$wt_percent)
  Mode_phi_32  <- hist_gs_s$sieve_phi_mid[mode_idx_32]

  # Mean: phi-scale weighted mean (weighted average of bin midpoints using wt_percent as weights)
  Mean_phi_32  <- sum(hist_gs_s$wt_percent * hist_gs_s$sieve_phi_mid) /
                  sum(hist_gs_s$wt_percent)

  mad_phi_32 <- sum(hist_gs_s$wt_percent * abs(fw_p50 - hist_gs_s$sieve_phi_mid)) /
                sum(hist_gs_s$wt_percent)

  annot_32 <- paste0(
    "Mean = ",          sprintf("%.3f", round_half_up(Mean_phi_32,  3)), " phi\n",
    "Md = ",            sprintf("%.3f", round_half_up(fw_p50,       3)), " phi\n",
    "Sorting (MAD) = ", sprintf("%.3f", round_half_up(mad_phi_32,   3)), " phi\n",
    "Mode = ",          sprintf("%.3f", round_half_up(Mode_phi_32,  3)), " phi"
  )

  p32 <- ggplot(hist_gs_long,
                aes(x = sieve_phi_mid, y = height, fill = R_bin,
                    width = bar_width)) +
    geom_col(colour = "black", linewidth = 0.25, 
             position = position_stack()) +
    geom_vline(aes(xintercept = Mean_phi_32, colour = "Mean"),
               linewidth = 0.25, key_glyph = draw_key_stat_line) +
    geom_vline(aes(xintercept = fw_p50,      colour = "Median"),
               linewidth = 0.25, key_glyph = draw_key_stat_line) +
    geom_vline(aes(xintercept = Mode_phi_32, colour = "Mode"),
               linewidth = 0.25, key_glyph = draw_key_stat_line) +
    annotate("text",
             x = max(hist_gs_long$sieve_phi_mid),
             y = y_max_32 * 0.98,
             label = annot_32, size = 3, hjust = 1, vjust = 1, colour = "black") +
    scale_x_continuous(breaks = sort(unique(sieve_s$sieve_phi))) +
    scale_y_continuous(
      breaks = pct_breaks(y_max_32 * 1.05),
      expand = expansion(mult = c(0, 0.05))
    ) +
    # Each bar spans sieve_phi_lower to sieve_phi_upper. Start the axis at the
    # lower edge of the coarsest class so that its whole bar is visible.
    coord_cartesian(xlim = c(min(hist_gs_s$sieve_phi_lower),
                             max(hist_gs_s$sieve_phi_upper))) +
    scale_fill_manual(
      values = R_bin_colors_gs,
      breaks = names(R_bin_colors_gs),
      labels = R_bin_legend_text(names(R_bin_colors_gs)),
      name   = quote(italic(R) ~ "bin"),
      guide  = guide_legend(ncol = 1, order = 1)     # always above Mean/Median/Mode
    ) +
    scale_colour_manual(
      name   = NULL,
      values = STAT_LINE_COLORS,
      guide  = guide_legend(order = 2)
    ) +
    labs(
      title = paste0(s, "  \u2014  Grain-size histogram"),
      x     = "Grain size [phi]",
      y     = "Weight percent [%]"
    ) +
    theme_histo +
    theme(legend.position    = "right",
          legend.text        = element_text(size = 6,   colour = "black"),
          legend.key.height  = unit(2.5, "mm"),
          legend.key.width   = unit(3,   "mm"),
          legend.spacing.y   = unit(0,   "mm"),
          legend.margin      = margin(0, 0, 0, 2, "mm"),
          axis.text.x        = element_text(angle = 90, hjust = 1, vjust = 0.5,
                                            size = 7, colour = "black"),
          axis.text.y        = element_text(size = 7, colour = "black"))

  save_fig(file.path(histo_dir, paste0(s, "_Fig3.2_GrainSize_histogram_R_Scale")), p32)


  # ============================================================
  # Fig 3.3: color violin plot of R by grain-size class
  # ============================================================
  #
  # X-axis : grain-size class interval [phi] ("lower / upper" format, ascending)
  # Y-axis : R value (range 0.413 to 0.913, aligned with Fig 3.1)
  # Each class: violin shape from weighted density estimation of R distribution.
  #           Fill colors correspond to R values on the Y-axis (same spectrum as Fig 3.2).
  # Data:
  #   from_raw    -> individual particle R values from particle_s (high resolution)
  #   from_output -> R_bin midpoints and weights from hist_gs_long (coarse resolution)

  if (mode == "from_raw") {

    # Build violin directly from individual particle data
    vd_src <- particle_s[!is.na(particle_s$R) & particle_s$R > 0, ]
    phi_vals_chr  <- as.character(round(vd_src$sieve_phi, 2))
    phi_levels_chr <- as.character(sort(unique(round(vd_src$sieve_phi, 2))))
    violin_df <- data.frame(
      class_label = factor(phi_vals_chr, levels = phi_levels_chr),
      R_value     = vd_src$R,
      wt          = vd_src$weight,
      stringsAsFactors = FALSE
    )

  } else {

    # Use aggregated hist_gs_long. Compute numeric midpoints from R_bin names.
    # Note: hist_gs_long$R_bin was converted to factor at line 783,
    #     so as.character() conversion is required inside the function.
    bin_mid_from_name <- function(bin_name) {
      bin_name <- as.character(bin_name)
      if (bin_name == "Not analyzed") return(NA_real_)
      if (bin_name == "R 0.000_0.413") return(R_COLOR_THRESHOLD / 2)
      parts <- strsplit(bin_name, "_")[[1]]
      np    <- length(parts)
      lo    <- as.numeric(parts[np - 1])
      hi    <- as.numeric(parts[np])
      (lo + hi) / 2
    }

    # Exclude dummy rows (sieve_phi_mid = -9999)
    hgl_real <- hist_gs_long[hist_gs_long$sieve_phi_mid > -9000, ]
    r_vals   <- sapply(as.character(hgl_real$R_bin), bin_mid_from_name)
    keep_idx <- !is.na(r_vals) & hgl_real$height > 0
    hgl_real <- hgl_real[keep_idx, ]
    r_vals   <- r_vals[keep_idx]

    phi_vals_chr   <- as.character(round(hgl_real$sieve_phi_mid, 2))
    phi_levels_chr <- as.character(sort(unique(round(hgl_real$sieve_phi_mid, 2))))
    violin_df <- data.frame(
      class_label = factor(phi_vals_chr, levels = phi_levels_chr),
      R_value     = r_vals,
      wt          = hgl_real$height,
      stringsAsFactors = FALSE
    )
  }

  # ---- X-axis labels: display bin interval as [-lower, -upper] (coarse phi is negative) ----
  # Create interval labels from sieve_phi_lower / sieve_phi_upper.
  # e.g. sieve_phi_lower = -5.0, upper = -4.5 -> "[-5.0, -4.5]"
  classes_chr <- levels(violin_df$class_label)
  class_x_labels <- vapply(classes_chr, function(mid_str) {
    mid <- as.numeric(mid_str)
    idx <- which(abs(round(hist_gs_s$sieve_phi_mid, 2) - mid) < 0.005)
    if (length(idx) >= 1L) {
      sprintf("[%.1f, %.1f]",
              hist_gs_s$sieve_phi_lower[idx[1]],
              hist_gs_s$sieve_phi_upper[idx[1]])
    } else {
      mid_str
    }
  }, character(1))

  # ---- Build color-violin polygons and outlines ----
  violin_result <- build_colored_violin(violin_df, classes_chr,
                                         max_width = 0.4, n_grid = 200)

  if (is.null(violin_result$polys)) {
    message(paste0("  Fig 3.3 skipped (insufficient data): ", s))
  } else {

    violin_polys    <- violin_result$polys
    violin_outlines <- violin_result$outlines

    p33 <- ggplot(violin_polys, aes(x = x, y = y, group = quad_id)) +
      geom_polygon(aes(fill = fill_color), colour = NA) +
      scale_fill_identity() +
      # Outline: 0.25 pt black line
      geom_path(data        = violin_outlines,
                aes(x = x, y = y, group = group),
                colour      = "black",
                linewidth   = 0.25,
                inherit.aes = FALSE) +
      scale_x_continuous(
        breaks = seq_along(classes_chr),
        labels = class_x_labels,
        expand = expansion(add = 0.6)
      ) +
      scale_y_continuous(
        limits = c(R_COLOR_THRESHOLD, R_MAX),
        breaks = R_comp_breaks[R_comp_breaks >= R_COLOR_THRESHOLD],
        expand = expansion(mult = c(0, 0.02))
      ) +
      labs(
        title = title_with_R(paste0(s, "  \u2014  "), " distribution by grain-size class"),
        x     = "Grain size [phi]",
        y     = R_AXIS
      ) +
      theme_histo +
      theme(
        axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5,
                                    size = 7, colour = "black"),
        axis.text.y = element_text(size = 7, colour = "black")
      )

    save_fig(file.path(histo_dir, paste0(s, "_Fig3.3_R_violin_by_grainsize_R_Scale")), p33)
  }


  # ============================================================
  # Collect into collector lists
  # ============================================================

  fw_table_rows[[s]] <- data.frame(
    SampleName = s,
    Mz_phi     = round(Mz_phi,    3),
    sigma_phi  = round(sigma_phi, 3),
    Sk_phi     = round(Sk_phi,    3),
    Kg_phi     = round(Kg_phi,    3),
    Mz_mm      = round(Mz_mm,     3),
    sigma_mm   = round(sigma_mm,  3)
  )

  r_stats_rows[[s]] <- data.frame(
    SampleName      = s,
    R_mean_weighted = round(R_mean_w, 4),
    R_sd            = round(R_sd_w,   4)
  )

  quartile_rows[[s]] <- data.frame(
    SampleName = s,
    R_p25      = round(R_p25, 4),
    R_p50      = round(R_p50, 4),
    R_p75      = round(R_p75, 4),
    GS_p25     = round(fw_p25, 3),
    GS_p50     = round(fw_p50, 3),
    GS_p75     = round(fw_p75, 3)
  )

}  # end sample loop


# ============================================================
# The remaining figures (Fig 3.4 and the Block 3 comparison plot) are
# grain-size based and apply to R_Scale data only. For R_Eye, skip them.
# ============================================================
if (data_source != "eye") {


# ============================================================
# Fig 3.4: Median R vs. Median grain size (quartiles shown as error bars)
# ============================================================
#
# X-axis: Median R (error bars = Q1 to Q3 range)
#      Range: 0.413 to 0.913, aligned with Fig 3.1
# Y-axis: Median grain size [phi] (error bars = Q1 to Q3 range)
#      Range: full sieve_phi range across all samples, aligned with Fig 3.2
#      Reversed scale (coarse to fine displayed top to bottom), ticks every 0.5 phi
# Each point: one sample, identified by color (legend shown)
# Error bar end caps: adjusted for the figure aspect ratio
#                     to appear visually equal in length.
# Reference: Takashimizu & Iiyoshi (2016) Fig. 12

quartile_df <- do.call(rbind, quartile_rows)

# ---- Compute sieve_phi range across all samples (aligned with Fig 3.2) ----
all_phi   <- sieve_df$sieve_phi[!is.na(sieve_df$sieve_phi)]
phi_min   <- min(all_phi)
phi_max   <- max(all_phi)
phi_range <- phi_max - phi_min

# Y-axis ticks: every 0.5 phi (from floor containing phi_min to ceiling containing phi_max)
phi_breaks_05 <- seq(floor(phi_min * 2) / 2, ceiling(phi_max * 2) / 2, by = 0.5)

# ---- Adjust end cap length for error bars ----
# X-axis (R) range = 0.5, Y-axis (phi) range = phi_range.
# Figure width FIG_WIDTH_MM = 180, height FIG_HEIGHT_MM = 130.
# For end caps to appear visually equal in length:
#   cap_height (phi units) / phi_range / FIG_HEIGHT_MM
#     == cap_width (R units) / r_range  / FIG_WIDTH_MM
# must hold. Using cap_frac = 0.03 (3% of axis range) as the reference
# and applying the aspect-ratio correction.
r_range    <- R_MAX - R_COLOR_THRESHOLD
cap_frac   <- 0.03
cap_height <- cap_frac * phi_range
cap_width  <- cap_frac * r_range * (FIG_HEIGHT_MM / FIG_WIDTH_MM)

# Convert sample names to factor to fix legend order
quartile_df$SampleName <- factor(quartile_df$SampleName,
                                   levels = samples_to_process)

p34 <- ggplot(quartile_df,
              aes(x = R_p50, y = GS_p50)) +
  # Draw error bars first (placed below points)
  geom_errorbar(aes(xmin = R_p25, xmax = R_p75),
                orientation = "y",
                width = cap_height, colour = "black", linewidth = 0.2) +
  geom_errorbar(aes(ymin = GS_p25, ymax = GS_p75),
                width = cap_width,   colour = "black", linewidth = 0.2) +
  # Draw points afterward (placed above error bars)
  geom_point(aes(fill = SampleName),
             shape = 21, size = 3,
             colour = "black", stroke = 0.1) +
  scale_fill_brewer(palette = "Set1", name = "Sample") +
  scale_x_continuous(
    limits = c(R_COLOR_THRESHOLD, R_MAX),
    breaks = R_comp_breaks[R_comp_breaks >= R_COLOR_THRESHOLD],
    expand = expansion(mult = c(0, 0))
  ) +
  scale_y_reverse(
    limits = c(max(phi_breaks_05), min(phi_breaks_05)),
    breaks = phi_breaks_05,
    expand = expansion(mult = c(0.05, 0.05))
  ) +
  labs(
    title = title_with_R("Median ", " vs. Median grain size  (error bars: Q1\u2013Q3)"),
    x     = R_AXIS,
    y     = "Grain size [phi]"
  ) +
  theme_histo +
  theme(
    legend.position   = "right",
    legend.text       = element_text(size = 7, colour = "black"),
    legend.title      = element_text(size = 7, colour = "black"),
    legend.key.height = unit(3, "mm"),
    legend.key.width  = unit(3, "mm"),
    axis.text.x       = element_text(angle = 90, hjust = 1, vjust = 0.5,
                                      size = 7, colour = "black"),
    axis.text.y       = element_text(size = 7, colour = "black")
  )

save_fig(file.path(histo_dir, paste0(paste(samples_to_process, collapse = "_"),
                                    "_Fig3.4_R_vs_GrainSize_quartiles_R_Scale")), p34)



cat("\n")
cat("============================================================\n")
cat("Folk & Ward Grain-Size Statistics\n")
cat("============================================================\n")
fw_table <- do.call(rbind, fw_table_rows)
print(fw_table, row.names = FALSE)
cat("============================================================\n\n")

message("Block 2 complete.")


# ========== Block 3: Multi-Sample Comparison ==========
#
# Executed only when the number of samples >= 2.
# Side-by-side bar chart of R_mean_weighted (error bars = R_sd).

if (length(samples_to_process) >= 2) {

  message("\n--- Plotting multi-sample comparison ---")

  # Comparison data frame (from_output uses summary_df; from_raw builds from collected lists)
  if (mode == "from_output") {
    comp_df <- summary_df[
      summary_df$SampleName %in% samples_to_process,
      c("SampleName", "R_mean_particle", "R_sd_particle")
    ]
    colnames(comp_df) <- c("SampleName", "R_mean_weighted", "R_sd")
  } else {
    comp_df <- do.call(rbind, r_stats_rows)
  }
  comp_df$SampleName <- factor(comp_df$SampleName,
                                 levels = samples_to_process)

  p_comp <- ggplot(comp_df,
                   aes(x = SampleName, y = R_mean_weighted)) +
    geom_hline(yintercept = R_inner_breaks,
               colour = "grey65", linewidth = 0.4, linetype = "dashed") +
    geom_errorbar(aes(ymin = R_mean_weighted - R_sd,
                      ymax = R_mean_weighted + R_sd),
                  width = 0.15, colour = "grey40", linewidth = 0.6) +
    geom_col(fill = "steelblue", colour = "white", linewidth = 0.3) +
    geom_text(aes(label = sprintf("%.3f", R_mean_weighted)),
              vjust = -0.4, size = 3) +
    scale_y_continuous(
      limits = c(0, R_MAX),
      breaks = R_comp_breaks,
      expand = expansion(mult = c(0, 0.08))
    ) +
    labs(
      title = title_with_R("Sample comparison  \u2014  Weighted mean ", ""),
      x     = "Sample",
      y     = quote("Weighted mean" ~ italic(R))
    ) +
    theme_histo +
    theme(axis.text.y = element_text(size = 7))

  save_fig(file.path(histo_dir, "Compare_R_mean"), p_comp)

}

message("Block 3 complete.")

}  # end if (data_source != "eye")  -- grain-size figures (Fig 3.4 + Block 3)


# ========== Block 4: Final Message ==========

cat("\n============================================================\n")
cat("R_Graph completed.\n")
cat(paste0("Output folder: ", histo_dir, "\n"))
cat(paste0("Samples processed: ",
           paste(samples_to_process, collapse = ", "), "\n"))
cat("============================================================\n\n")
