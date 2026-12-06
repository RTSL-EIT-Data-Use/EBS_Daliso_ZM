# =============================================================================
# EBS OPERATIONAL REVIEW
# Module 02 - Clean and link the line lists
# -----------------------------------------------------------------------------
# Input : data.raw, ra.raw (Module 01)
# Creates:
#   data.clean     one row per signal/event kept for the review
#   ra.clean       one row per EMS ID with its first risk assessment date and risk level
#   ebs            data.clean linked to ra.clean (used by all later modules)
#   excluded.data  records removed from data.raw, with the reason
#   excluded.ra    risk assessments removed from ra.raw, with the reason
#   cleaning.log   every step: records in, records affected, records out
# Nothing is removed silently: each step is printed and written to the log.
# =============================================================================

# Helper: add one step to the cleaning log and print it
cleaning.log <- tibble(dataset = character(), step = character(), detail = character(),
                       records_in = integer(), affected = integer(), records_out = integer())
log_step <- function(dataset, step, detail, n_in, affected, n_out) {
  cleaning.log <<- add_row(cleaning.log, dataset = dataset, step = step, detail = detail,
                           records_in = n_in, affected = affected, records_out = n_out)
  cat(sprintf("  %-4s %-48s affected %5d | remaining %5d\n", step, detail, affected, n_out))
}

# Display names from the Line Listing app -> system codes (codes pass through unchanged)
code_map <- c("Event" = "ENTRY_TYPE_EVENT", "Signal" = "ENTRY_TYPE_SIGNAL",
              "Preparedness" = "ENTRY_TYPE_PREPAREDNESS",
              "Verified" = "VERIFICATION_STATUS_VERIFIED",
              "Pending verification" = "VERIFICATION_STATUS_PENDING",
              "Not an event" = "VERIFICATION_STATUS_NOT_EVENT",
              "Very Low" = "RISK_SCORE_VERY_LOW", "Low" = "RISK_SCORE_LOW",
              "Moderate" = "RISK_SCORE_MODERATE", "High" = "RISK_SCORE_HIGH",
              "Very High" = "RISK_SCORE_VERY_HIGH")
to_code <- function(x) { x <- str_trim(x); unname(ifelse(x %in% names(code_map), code_map[x], x)) }
to_date <- function(x) as.Date(substr(str_trim(x), 1, 10), format = "%Y-%m-%d")

cat("\n== Module 02 Cleaning ==\n-- data.raw --\n")

# ---- 2.1 data.raw: remove duplicate records ------------------------------------------
n <- nrow(data.raw)
data.clean <- distinct(data.raw, Enrollment, .keep_all = TRUE)
log_step("data.raw", "D1", "Remove duplicate enrollments", n, n - nrow(data.clean), nrow(data.clean))

# ---- 2.2 data.raw: keep the review columns, set codes and dates ------------------------
# District = 3rd level of the org unit hierarchy (National / Province / District / ...)
data.clean <- data.clean |>
  mutate(.hier = str_split(`Organisation unit name hierarchy`, " / ")) |>
  transmute(
    enrollment   = Enrollment,
    ems_id       = na_if(str_trim(`EMS ID`), ""),
    province     = str_trim(map_chr(.hier, ~ .x[2] %||% NA_character_)),
    district     = str_trim(map_chr(.hier, ~ .x[3] %||% NA_character_)),
    district_raw = map_chr(.hier, ~ .x[3] %||% NA_character_),
    entry        = to_code(`Type of Entry`),
    status       = to_code(`Signal/Event verification status`),
    reg          = to_date(`Signal/Event Registration Date`),
    received     = to_date(`Signal/Event received date`),   # date the signal reached the surveillance system
    onset        = to_date(`Event start date`),
    ver          = to_date(`Verification date`),
    national     = to_date(`Date Reported National`),
    agent_code   = na_if(str_trim(`Agent/syndrome`), ""),
    agent_label  = na_if(str_trim(`Agent/syndrome Label`), ""))
log_step("data.raw", "D2", "Trim spaces in district names",
         nrow(data.clean), sum(data.clean$district != data.clean$district_raw, na.rm = TRUE), nrow(data.clean))
data.clean <- select(data.clean, -district_raw)

# ---- 2.3 data.raw: implausible dates set to missing --------------------------------------
# A date before MIN_VALID_DATE or after the download date is a typing error.
for (v in c("received", "onset", "ver", "national")) {
  bad <- !is.na(data.clean[[v]]) & (data.clean[[v]] < MIN_VALID_DATE | data.clean[[v]] > DOWNLOAD_DATE)
  data.clean[[v]][bad] <- NA
  log_step("data.raw", "D3", paste("Implausible date set to missing:", v), nrow(data.clean), sum(bad), nrow(data.clean))
}

# ---- 2.4 data.raw: exclude preparedness entries -------------------------------------------
excluded.data <- data.clean |> filter(entry %in% "ENTRY_TYPE_PREPAREDNESS") |> mutate(reason = "Preparedness entry")
n <- nrow(data.clean)
data.clean <- filter(data.clean, !entry %in% "ENTRY_TYPE_PREPAREDNESS")
log_step("data.raw", "D4", "Exclude preparedness entries", n, n - nrow(data.clean), nrow(data.clean))

# ---- 2.5 data.raw: exclude records with no Type of Entry ------------------------------------
# These include records with neither a type nor a verification status (incomplete entries).
no_type <- data.clean |> filter(is.na(entry)) |>
  mutate(reason = ifelse(is.na(status), "No Type of Entry and no verification status", "No Type of Entry"))
excluded.data <- bind_rows(excluded.data, no_type)
n <- nrow(data.clean)
data.clean <- filter(data.clean, !is.na(entry))
log_step("data.raw", "D5", sprintf("Exclude no Type of Entry (%d also no status)", sum(is.na(no_type$status))),
         n, n - nrow(data.clean), nrow(data.clean))

# ---- 2.6 data.raw: records without EMS ID (kept) ---------------------------------------------
log_step("data.raw", "D6", "Note: EMS ID blank (kept; cannot link to RA)",
         nrow(data.clean), sum(is.na(data.clean$ems_id)), nrow(data.clean))

cat("-- ra.raw --\n")

# ---- 2.7 ra.raw: remove duplicate assessments -----------------------------------------------
n <- nrow(ra.raw)
ra.clean <- distinct(ra.raw, Event, .keep_all = TRUE)
log_step("ra.raw", "R1", "Remove duplicate assessments", n, n - nrow(ra.clean), nrow(ra.clean))

# ---- 2.8 ra.raw: keep the review columns ------------------------------------------------------
# Risk level = Final score if set, otherwise Auto score; human (HRA) before animal (ARA).
ra.clean <- ra.clean |>
  transmute(event   = Event,
            ems_id  = na_if(str_trim(`EMS ID`), ""),
            ra_date = to_date(`Date of Risk Assessment`),
            risk    = coalesce(to_code(`HRA Final Risk Assessment`), to_code(`ARA Final Risk Assessment`),
                               to_code(`HRA Auto Risk Assessment`),  to_code(`ARA Auto Risk Assessment`)))

# ---- 2.9 ra.raw: exclude assessments that cannot be linked or dated ------------------------------
excluded.ra <- ra.clean |> filter(is.na(ems_id)) |> mutate(reason = "No EMS ID (cannot be linked)")
n <- nrow(ra.clean); ra.clean <- filter(ra.clean, !is.na(ems_id))
log_step("ra.raw", "R2", "Exclude assessments without EMS ID", n, n - nrow(ra.clean), nrow(ra.clean))

bad <- is.na(ra.clean$ra_date) | ra.clean$ra_date < MIN_VALID_DATE | ra.clean$ra_date > DOWNLOAD_DATE
excluded.ra <- bind_rows(excluded.ra, ra.clean[bad, ] |> mutate(reason = "Assessment date missing or implausible"))
n <- nrow(ra.clean); ra.clean <- ra.clean[!bad, ]
log_step("ra.raw", "R3", "Exclude missing/implausible assessment dates", n, n - nrow(ra.clean), nrow(ra.clean))

# ---- 2.10 ra.raw: one row per EMS ID ----------------------------------------------------------
# An event can be assessed more than once: keep the FIRST assessment date (for timeliness)
# and the LATEST recorded risk level.
n <- nrow(ra.clean); n_multi <- sum(table(ra.clean$ems_id) > 1)
ra.clean <- ra.clean |>
  arrange(ems_id, ra_date) |>
  group_by(ems_id) |>
  summarise(ra_first      = min(ra_date),
            n_assessments = n(),
            risk          = last(na.omit(risk)) %||% NA_character_,
            .groups = "drop")
log_step("ra.raw", "R4", sprintf("One row per EMS ID (%d had >1 assessment)", n_multi), n, n - nrow(ra.clean), nrow(ra.clean))

# ---- 2.11 Link risk assessments to records ---------------------------------------------------------
cat("-- link --\n")
ebs <- data.clean |>
  left_join(ra.clean, by = "ems_id") |>
  mutate(verified  = status %in% "VERIFICATION_STATUS_VERIFIED",
         high_risk = risk %in% c("RISK_SCORE_HIGH", "RISK_SCORE_VERY_HIGH"))
log_step("linked", "L1", sprintf("Records linked to an RA (%d of %d RA EMS IDs matched)",
                                 sum(ra.clean$ems_id %in% data.clean$ems_id), nrow(ra.clean)),
         nrow(ebs), sum(!is.na(ebs$ra_first)), nrow(ebs))

cat(sprintf("\nebs: %d records (%d verified) | excluded.data: %d | excluded.ra: %d\n",
            nrow(ebs), sum(ebs$verified), nrow(excluded.data), nrow(excluded.ra)))

# Tidy up helper objects (keeps the environment readable)
rm(n, v, bad, no_type, n_multi)
