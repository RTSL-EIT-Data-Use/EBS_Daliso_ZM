# EBS 1-2-2 Operational Review (ZNPHI)

Monthly review of the EBS 1-2-2 timeline by district, produced in R from two DHIS2 line lists.

## Each month
1. In DHIS2 (Line Listing app), open and download as CSV:
   - **EBS 1-2-2 Review | Main line list** → save as `data/data.raw.csv`
   - **EBS 1-2-2 Review | Risk Assessment line list** → save as `data/ra.raw.csv`
2. Open the project folder in RStudio and run `run_all.R`.
   It reviews the previous month by default. To choose a month, run first:
   `REVIEW_MONTH <- "2026-10"; DOWNLOAD_DATE <- as.Date("2026-11-28")`
3. Outputs appear in `output/<YYYY-MM>/`: the Word report, the action workbook (lists A–D), the cleaning workbook and the figure PNGs.

## Modules (run in order; each can be run on its own to inspect results)
| Module | What it does | Main objects created |
|---|---|---|
| `R/00_setup.R` | Loads packages with `pacman::p_load`, sets the review month, 1-2-2 limits and the report contributors | `REVIEW_MONTH`, `month_start`, `out_dir` |
| `R/01_import.R` | Imports the two line lists with `import(here(...))` and the shapefile with `st_read(here(...))`; checks columns; sets the download date | `data.raw`, `ra.raw`, `districts.raw`, `DOWNLOAD_DATE` |
| `R/02_clean.R` | Cleaning steps D1–D6 and R1–R4, link (L1); prints every step | `data.clean`, `ra.clean`, `ebs`, `excluded.data`, `excluded.ra`, `cleaning.log` |
| `R/03_indicators.R` | 1-2-2 indicators, action flags, monthly history | `nat.122`, `dist.122`, `flag.*`, `count.*`, `history` |
| `R/04_outputs.R` | Maps and charts (Figures 1–7), action and cleaning workbooks | `districts.shp`, `fig1`–`fig7` |
| `R/05_report.R` | Builds the Word report on the ZNPHI template | report `.docx` |

## Indicators (denominator: verified signals and events registered in the month)
- **Signals verified within 1 day of onset**: Verification date 0–1 day after Event start date
- **Events risk assessed within 2 days**: first risk assessment 0–2 days after verification
- **Events escalated within 2 days**: Date Reported National 0–2 days after verification
- **Full 1-2-2**: all three met. A missing or out-of-order date counts as not met ("Date missing").

## Fixed reference files (do not change monthly)
- `geo/cod_ab/zmb_admin2.*`: OCHA COD-AB Zambia v02 district boundaries (DMMU, CC BY-IGO)
- `template/znphi_template.docx`: ZNPHI report template
- `history/ebs_122_history.csv`: one row per month; created on the first run, then updated each run

## Requirements
R 4.1 or later. `pacman` installs any missing packages automatically.

## What is (and is not) in this repository
Shared: the R code, the monthly Word report and figures (district-level aggregates), the ZNPHI template and the
district boundaries (OCHA COD-AB Zambia v02, DMMU, CC BY-IGO; source: https://data.humdata.org/dataset/cod-ab-zmb).

Never shared (blocked by `.gitignore`): the line lists in `data/` and any data file anywhere in the project
(csv, xlsx, rds, RData and similar), the action and cleaning workbooks (they list individual records), and the
`history/` file. To run the review, add the two DHIS2 line lists to `data/` (access through ZNPHI);
`history/` is created on the first run.

Before every commit, run `gert::git_status()` and confirm no data file is listed.
