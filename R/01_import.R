# =============================================================================
# EBS OPERATIONAL REVIEW
# Module 01 - Import the three datasets
# -----------------------------------------------------------------------------
# Creates in the environment:
#   data.raw       main line list (one row per signal/event record)
#   ra.raw         risk assessment line list (one row per risk assessment)
#   districts.raw  district boundaries (116 districts)
# Files (same names every month; only the two line lists are replaced monthly):
#   data/data.raw.csv           DHIS2 saved line list: EBS 1-2-2 Review | Main line list
#   data/ra.raw.csv             DHIS2 saved line list: EBS 1-2-2 Review | Risk Assessment line list
#   geo/cod_ab/zmb_admin2.shp   OCHA COD-AB Zambia v02 (DMMU), admin level 2 - fixed reference
# Line-list columns are read as text, so nothing is changed on import; types are set in Module 02.
# =============================================================================
cat("\n== Module 01 Import ==\n")

# ---- 1.1 Main line list ----------------------------------------------------------
data.raw <- import(here("data", "data.raw.csv"),
                   colClasses = "character", na.strings = c("", "NA")) |> as_tibble()
cat(sprintf(" data.raw      : %s rows, %s columns, registered %s to %s\n",
            nrow(data.raw), ncol(data.raw),
            min(substr(data.raw$`Signal/Event Registration Date`, 1, 10), na.rm = TRUE),
            max(substr(data.raw$`Signal/Event Registration Date`, 1, 10), na.rm = TRUE)))

# ---- 1.2 Risk assessment line list -------------------------------------------------
ra.raw <- import(here("data", "ra.raw.csv"),
                 colClasses = "character", na.strings = c("", "NA")) |> as_tibble()
cat(sprintf(" ra.raw        : %s rows, %s columns, assessed %s to %s\n",
            nrow(ra.raw), ncol(ra.raw),
            min(substr(ra.raw$`Date of Risk Assessment`, 1, 10), na.rm = TRUE),
            max(substr(ra.raw$`Date of Risk Assessment`, 1, 10), na.rm = TRUE)))

# ---- 1.3 District boundaries (shapefile) -------------------------------------------
# rio does not read shapefiles, so sf::st_read is used, with the same here() path style.
districts.raw <- st_read(here("geo", "cod_ab", "zmb_admin2.shp"), quiet = TRUE)
cat(sprintf(" districts.raw : %s districts in %s provinces\n",
            nrow(districts.raw), n_distinct(districts.raw$adm1_name)))

# ---- 1.4 Check the columns the review needs are present ------------------------------
cols_data <- c("Enrollment", "Organisation unit name hierarchy", "EMS ID",
               "Signal/Event Registration Date", "Type of Entry",
               "Signal/Event verification status", "Signal/Event received date", "Event start date",
               "Verification date", "Date Reported National",
               "Agent/syndrome", "Agent/syndrome Label")
cols_ra   <- c("Event", "EMS ID", "Date of Risk Assessment",
               "HRA Final Risk Assessment", "ARA Final Risk Assessment",
               "HRA Auto Risk Assessment",  "ARA Auto Risk Assessment")
cols_geo  <- c("adm2_name", "adm1_name")
missing <- c(setdiff(cols_data, names(data.raw)), setdiff(cols_ra, names(ra.raw)),
             setdiff(cols_geo, names(districts.raw)))
if (length(missing)) stop("Columns missing from the input files: ", paste(missing, collapse = ", "))
cat(" All required columns present.\n")

# ---- 1.5 Download date --------------------------------------------------------------
# All "as at" flags are counted up to this date. Default = date data.raw.csv was saved.
if (!exists("DOWNLOAD_DATE") || is.na(DOWNLOAD_DATE)) DOWNLOAD_DATE <- as.Date(file.info(here("data", "data.raw.csv"))$mtime)
DOWNLOAD_DATE <- as.Date(DOWNLOAD_DATE)
cat(" Download date :", format(DOWNLOAD_DATE), "\n")
if (month_end > DOWNLOAD_DATE) warning("The review month ends after the download date: results will be incomplete.")

# Tidy up helper objects (keeps the environment readable)
rm(cols_data, cols_ra, cols_geo, missing)
