# =============================================================================
# EBS 1-2-2 OPERATIONAL REVIEW - RUN THIS FILE ONLY
# -----------------------------------------------------------------------------
# Each month:
#   1. Download the two saved DHIS2 line lists as CSV and save them in the data folder,
#      replacing last month's files (same names every month):
#        data/data.raw.csv   EBS 1-2-2 Review | Main line list
#        data/ra.raw.csv     EBS 1-2-2 Review | Risk Assessment line list
#   2. Open EBS_Daliso_ZM.Rproj, then open this file.
#   3. Click "Source" (or press Ctrl+Shift+S).
# The report, action workbook and cleaning workbook appear in output/<YYYY-MM>/.
#
# The modules in the R/ folder are run from here, in order. There is no need to open
# or edit them for the monthly review.
# =============================================================================

rm(list = ls())   # start clean so settings from an earlier run are not reused

# ---- Optional settings ----------------------------------------------------------
# Leave these lines commented to review LAST month, using the date the files were saved.
# Remove the # to review a different month or fix the download date.
# REVIEW_MONTH  <- "2026-10"
# DOWNLOAD_DATE <- as.Date("2026-11-28")

# ---- Run the review --------------------------------------------------------------
source("R/00_setup.R")        # packages, settings, review period
source("R/01_import.R")       # data.raw, ra.raw, districts.raw
source("R/02_clean.R")        # data.clean, ra.clean, ebs, cleaning.log, excluded records
source("R/03_indicators.R")   # 1-2-2 indicators, flags, history
source("R/04_outputs.R")      # figures, maps, action and cleaning workbooks
source("R/05_report.R")       # Word report

cat("\nDone. Outputs for", month_lab, "are in", out_dir, "\n")
