# =============================================================================
# EBS OPERATIONAL REVIEW
# Module 03 - Timeliness indicators and action flags
# -----------------------------------------------------------------------------
# Input : ebs (Module 02)
# Creates:
#   ebs.ind      ebs with the timeliness outcome of each verified record
#   ebs.month    records registered in the review month
#   ebs.window   records registered in the district window (last 3 months)
#   nat.ind      national indicators for the review month
#   causes.ind   why records missed each indicator (Met / Late / Date missing)
#   dist.ind     indicators by district (district window)
#   flag.pending, flag.no_ra, flag.not_esc, flag.agent   flagged records (review month)
#   count.*      the same flags counted by district
#   history      monthly results (trend chart); prev = previous month
#   n_signals, districts_reporting   counts used in the report text
# =============================================================================
cat("\n== Module 03 Indicators ==\n")

# ---- 3.1 Timeliness outcome of each verified record ---------------------------------------
# Verification is timed from the Signal/Event received date (SMS received by eIDSR, media
# report published, call received): the system has no signal detection or onset date, so the
# received date is used in its place.
# Met = action dated 0 to LIMIT days after the start date; Late = more than LIMIT days;
# Date missing = either date blank, or dates in the wrong order (cannot be scored).
step_outcome <- function(from, to, limit) {
  d <- as.numeric(to - from)
  case_when(is.na(d) | d < 0 ~ "Date missing", d <= limit ~ "Met", TRUE ~ "Late")
}
ebs.ind <- ebs |>
  mutate(s1 = if_else(verified, step_outcome(received, ver,   VERIFY_DAYS), NA_character_),  # signals verified within 1 day of receipt
         s2 = if_else(verified, step_outcome(ver,   ra_first, RA_DAYS),     NA_character_),  # events risk assessed within 2 days
         s3 = if_else(verified, step_outcome(ver,   national, ESC_DAYS),    NA_character_),  # events escalated within 2 days
         s4 = if_else(verified, s1 == "Met" & s2 == "Met" & s3 == "Met", NA))                # overall: all three on time

# ---- 3.2 Records for the review month and the district window -------------------------------
ebs.month  <- filter(ebs.ind, reg >= month_start,  reg <= month_end)
ebs.window <- filter(ebs.ind, reg >= window_start, reg <= month_end)
if (nrow(ebs.month) == 0) stop("No records registered in ", month_lab)

# ---- 3.3 National indicators (denominator = verified records) ---------------------------------
summarise_ind <- function(d) d |>
  summarise(records = n(), verified = sum(verified),
            S1_n = sum(s1 %in% "Met"), S2_n = sum(s2 %in% "Met"),
            S3_n = sum(s3 %in% "Met"), S4_n = sum(s4 %in% TRUE), .groups = "drop") |>
  mutate(S1 = 100 * S1_n / verified, S2 = 100 * S2_n / verified,
         S3 = 100 * S3_n / verified, S4 = 100 * S4_n / verified)

nat.ind <- summarise_ind(ebs.month)

causes.ind <- ebs.month |> filter(verified) |> select(s1, s2, s3) |>
  pivot_longer(everything(), names_to = "step", values_to = "outcome") |>
  count(step, outcome) |>
  group_by(step) |> mutate(pct = 100 * n / sum(n), total = sum(n)) |> ungroup()

# ---- 3.4 District indicators (district window, for Figure 3) -------------------------------------
dist.ind <- ebs.window |> group_by(district) |> summarise_ind()

# ---- 3.5 Action flags for the review month (as at the download date) ------------------------------
# Overdue clock for verified events starts at the later of registration and verification.
days_since <- function(x) as.numeric(DOWNLOAD_DATE - x)
since_ver  <- function(d) pmax(d$reg, d$ver, na.rm = TRUE)

flag.pending <- ebs.month |>                       # A: signals pending verification > 1 day
  filter(entry == "ENTRY_TYPE_SIGNAL", status %in% "VERIFICATION_STATUS_PENDING",
         days_since(reg) > VERIFY_DAYS)
flag.no_ra   <- ebs.month |> filter(verified, is.na(ra_first)) |>        # B: verified, no risk assessment > 2 days
  (\(d) d[days_since(since_ver(d)) > RA_DAYS, ])()
flag.not_esc <- ebs.month |> filter(verified, is.na(national)) |>        # C: verified, not escalated > 2 days
  (\(d) d[days_since(since_ver(d)) > ESC_DAYS, ])()
flag.agent   <- ebs.month |> filter(entry == "ENTRY_TYPE_EVENT", is.na(agent_code))   # D: events, Agent/syndrome blank
n_events     <- sum(ebs.month$entry == "ENTRY_TYPE_EVENT")

by_district <- function(d) d |> count(province, district, name = "n") |> arrange(desc(n), district)
count.pending <- by_district(flag.pending)
count.no_ra   <- by_district(flag.no_ra)
count.not_esc <- by_district(flag.not_esc)
count.agent   <- by_district(flag.agent)

# ---- 3.6 Monthly history (drives the trend chart) ------------------------------------------------
# First run: earlier months of the year are calculated from this download.
# Later runs: the review month is added (or replaced if re-run).
history_row <- function(m) {
  s <- ebs.ind |> filter(format(reg, "%Y-%m") == m) |> summarise_ind()
  tibble(month = m, records = s$records, verified = s$verified,
         S1 = round(s$S1, 1), S2 = round(s$S2, 1), S3 = round(s$S3, 1), S4 = round(s$S4, 1),
         source = paste("download of", DOWNLOAD_DATE))
}
if (file.exists(HISTORY)) {
  history <- import(HISTORY, colClasses = list(character = c("month", "source"))) |> as_tibble() |>
    filter(month != REVIEW_MONTH) |> bind_rows(history_row(REVIEW_MONTH))
} else {
  months_ytd <- format(seq(floor_date(month_start, "year"), month_start, by = "month"), "%Y-%m")
  history <- bind_rows(lapply(months_ytd, history_row))
}
history <- arrange(history, month)
dir.create(dirname(HISTORY), showWarnings = FALSE, recursive = TRUE)
export(history, HISTORY)
prev <- filter(history, month == format(month_start %m-% months(1), "%Y-%m"))
if (!nrow(prev)) prev <- NULL

# ---- 3.7 Numbers used in the report text ------------------------------------------------------
fmt_pct <- function(x) ifelse(is.na(x), "-", paste0(round(x), "%"))
fmt_n   <- function(x) format(x, big.mark = ",")
n_signals           <- sum(ebs.month$entry == "ENTRY_TYPE_SIGNAL")
districts_reporting <- n_distinct(ebs.month$district)

# ---- 3.8 Summary -----------------------------------------------------------------------------------
cat(sprintf("Review month %s: %d records, %d verified, %d districts reporting\n",
            month_lab, nat.ind$records, nat.ind$verified, districts_reporting),
    sprintf("  Signals verified within %d day of receipt: %s (%d)\n", VERIFY_DAYS, fmt_pct(nat.ind$S1), nat.ind$S1_n),
    sprintf("  Events risk assessed within %d days     : %s (%d)\n", RA_DAYS, fmt_pct(nat.ind$S2), nat.ind$S2_n),
    sprintf("  Events escalated within %d days         : %s (%d)\n", ESC_DAYS, fmt_pct(nat.ind$S3), nat.ind$S3_n),
    sprintf("  Overall                                 : %s (%d)\n", fmt_pct(nat.ind$S4), nat.ind$S4_n),
    sprintf("  Flags: A pending %d | B no RA %d | C not escalated %d | D Agent/syndrome blank %d of %d events\n",
            nrow(flag.pending), nrow(flag.no_ra), nrow(flag.not_esc), nrow(flag.agent), n_events))

# Tidy up helper objects (keeps the environment readable)
if (exists("months_ytd")) rm(months_ytd)
