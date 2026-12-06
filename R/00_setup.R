# =============================================================================
# EBS OPERATIONAL REVIEW
# Module 00 - Setup: packages, settings and review period
# -----------------------------------------------------------------------------
# Run this first. It loads every package the review needs and sets the review
# month and the timeliness limits. This is the only file to edit.
# Open the project with ebs.Rproj: here() then finds every file from the project folder,
# whatever the working directory.
# =============================================================================

# If R was started one level above the project (the folder the zip was extracted to), move in.
if (!file.exists("ebs.Rproj") && file.exists(file.path("ebs", "ebs.Rproj"))) setwd("ebs")

# ---- 0.1 Packages ------------------------------------------------------------
# pacman installs any missing package, then loads it.
if (!requireNamespace("pacman", quietly = TRUE)) install.packages("pacman")
pacman::p_load(
  rio, here,                              # import (rio::import) and project file paths
  dplyr, tidyr, stringr, purrr, lubridate,# cleaning and indicators
  ggplot2, ggrepel, scales, sf,           # figures and maps
  officer, flextable, writexl             # Word report and Excel workbooks
)
if (.Platform$OS.type != "windows") invisible(Sys.setlocale("LC_ALL", "C.UTF-8"))

# ---- 0.2 Review month --------------------------------------------------------
# Default: the previous calendar month. To review another month, set it before running,
# e.g. REVIEW_MONTH <- "2026-10".
if (!exists("REVIEW_MONTH")) REVIEW_MONTH <- format(floor_date(Sys.Date(), "month") - 1, "%Y-%m")

# Download date: the date the line lists were downloaded. If not set here, Module 01 uses
# the date data.raw.csv was saved. To fix it, e.g. DOWNLOAD_DATE <- as.Date("2026-11-28").

# ---- 0.3 Timeliness limits (days) and target ----------------------------------
VERIFY_DAYS <- 1    # signals verified within 1 day of receipt (Signal/Event received date)
RA_DAYS     <- 2    # events risk assessed within 2 days of verification
ESC_DAYS    <- 2    # events escalated (Date Reported National) within 2 days of verification
TARGET_PCT  <- 80   # target for each timeliness indicator (%)

# ---- 0.4 Other settings -------------------------------------------------------
DISTRICT_WINDOW_MONTHS <- 3                                   # months used for district performance (Figure 3)
MIN_VALID_DATE <- as.Date("2020-01-01")                      # dates before this are treated as errors
TEMPLATE    <- here("template", "znphi_template.docx")        # ZNPHI report template (header, logos, styles)
HISTORY     <- here("history", "ebs_history.csv")             # monthly results, updated each run (trend chart)
FONT        <- if (.Platform$OS.type == "windows" || Sys.info()[["sysname"]] == "Darwin") "Arial" else "Liberation Sans"

# Contributors listed in section 3 of the report (edit names and roles here)
CONTRIBUTORS <- data.frame(
  Name = c("Dr. Davie Simwaba", "Dr. Priscilla Gardner", "Daliso Ngulube", "Geoffrey Mutiti"),
  Role = c("Director, Surveillance and Disease Intelligence", "Assistant Director, IDSR", "Epidemiologist", "Epidemiologist"))

# ---- 0.5 Review period (derived; do not edit) ---------------------------------
month_start  <- as.Date(paste0(REVIEW_MONTH, "-01"))
month_end    <- ceiling_date(month_start, "month") - 1
window_start <- month_start %m-% months(DISTRICT_WINDOW_MONTHS - 1)
month_lab    <- format(month_start, "%B %Y")
out_dir      <- here("output", REVIEW_MONTH)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

cat("\n== Module 00 Setup ==\n",
    "Project folder   :", here(), "\n",
    "Review month     :", month_lab, "\n",
    "District window  :", format(window_start, "%B"), "to", month_lab, "\n",
    "Outputs folder   :", out_dir, "\n")
