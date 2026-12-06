# =============================================================================
# EBS OPERATIONAL REVIEW
# Module 05 - Word report (ZNPHI template)
# -----------------------------------------------------------------------------
# Input : results of Modules 03 and 04
# Creates: output/<month>/EBS_Operational_Review_<month>.docx
# Layout: Highlights | About this review | 1 National performance overview (Figures 1-2) |
#         2 Operational review summary (Figures 3-7) | 3 Contributors
# =============================================================================
cat("\n== Module 05 Report ==\n")
asof_lab   <- format(DOWNLOAD_DATE, "%d %B %Y")
window_lab <- sprintf("%s–%s", format(window_start, "%B"), month_lab)
trend_lab  <- sprintf("%s–%s", format(as.Date(paste0(min(history$month[history$month > format(month_start %m-% months(12), "%Y-%m")]), "-01")), "%B"), month_lab)

# ---- 5.1 Highlights boxes ------------------------------------------------------------------
tile_fill <- function(x) ifelse(x >= 80, "#E3F1E6", ifelse(x >= 60, "#FDF0E0", "#FBE3E3"))
tile_ink  <- function(x) ifelse(x >= 80, pal$green, ifelse(x >= 60, "#B8650A", pal$red))
change    <- function(k) if (is.null(prev)) "" else {
  d <- round(nat.ind[[k]] - prev[[k]]); sprintf("%s %d %s", ifelse(d >= 0, "▲", "▼"), abs(d), ifelse(abs(d) == 1, "pt", "pts")) }
of <- function(a, b) sprintf("%s of %s", fmt_n(a), fmt_n(b))
tiles <- data.frame(
  c1 = c("Signals verified\nwithin 1 day\nof receipt", fmt_pct(nat.ind$S1), paste(of(nat.ind$S1_n, nat.ind$verified), change("S1"), sep = "\n")),
  c2 = c("Events risk\nassessed\nwithin 2 days",    fmt_pct(nat.ind$S2), paste(of(nat.ind$S2_n, nat.ind$verified), change("S2"), sep = "\n")),
  c3 = c("Events\nescalated\nwithin 2 days",        fmt_pct(nat.ind$S3), paste(of(nat.ind$S3_n, nat.ind$verified), change("S3"), sep = "\n")),
  c4 = c("\nOverall\n",          fmt_pct(nat.ind$S4), paste(of(nat.ind$S4_n, nat.ind$verified), change("S4"), sep = "\n")),
  c5 = c("Records\nreviewed\nthis month",           fmt_n(nat.ind$records), sprintf("%s verified", fmt_n(nat.ind$verified))),
  c6 = c("Districts\nreporting\nthis month",        districts_reporting, sprintf("of 116 (%d%%)", round(100 * districts_reporting / 116))))
pcts <- c(nat.ind$S1, nat.ind$S2, nat.ind$S3, nat.ind$S4)
tiles_ft <- flextable(tiles) |> delete_part("header") |> border_remove() |> width(width = 1.1) |>
  align(align = "center", part = "body") |> font(fontname = "Arial") |>
  fontsize(i = 1, size = 7.5) |> fontsize(i = 2, size = 18) |> fontsize(i = 3, size = 7.5) |>
  bold(i = 2) |> color(i = c(1, 3), color = pal$quiet) |> padding(padding.top = 3, padding.bottom = 3) |>
  bg(j = 5:6, bg = "#F2F2F2") |> border_inner_v(border = fp_border(color = "white", width = 3))
for (j in 1:4) tiles_ft <- tiles_ft |> bg(j = j, bg = tile_fill(pcts[j])) |> color(i = 2, j = j, color = tile_ink(pcts[j]))

# ---- 5.2 District table under each flag map (two halves side by side) ------------------------------
count_table <- function(cnt, label) {
  rows <- transmute(cnt, District = district, Province = province, n = as.character(n))
  half <- ceiling(nrow(rows) / 2)
  pad  <- function(x) { x <- as.data.frame(x); if (nrow(x) < half) x[(nrow(x) + 1):half, ] <- ""; x }
  t <- cbind(pad(rows[seq_len(half), ]), pad(rows[-seq_len(half), ]))
  names(t) <- c("d1", "p1", "n1", "d2", "p2", "n2"); t[is.na(t)] <- ""
  flextable(t) |>
    set_header_labels(d1 = "District", p1 = "Province", n1 = label, d2 = "District", p2 = "Province", n2 = label) |>
    font(fontname = "Arial", part = "all") |> fontsize(size = 7.5, part = "all") |>
    bold(part = "header") |> bg(part = "header", bg = "#F2F2F2") |> align(j = c(3, 6), align = "right", part = "all") |>
    width(j = c(1, 4), width = 1.25) |> width(j = c(2, 5), width = 1.1) |> width(j = c(3, 6), width = 0.6) |>
    padding(padding.top = 0, padding.bottom = 0, part = "all") |> height_all(height = 0.16) |> hrule(rule = "exact", part = "all") |>
    border_remove() |> hline(part = "body", border = fp_border(color = "#EEEEEE")) |>
    hline_top(part = "all", border = fp_border(color = "#BDBDBD")) |> vline(j = 3, border = fp_border(color = "#BDBDBD"), part = "all")
}

# ---- 5.3 Helpers to add a figure (title, note, image) ---------------------------------------------
add_figure <- function(doc, num, title, note, file, h, counts = NULL, label = NULL) {
  doc <- doc |>
    body_add_fpar(fpar(ftext(paste0("Figure ", num, ". "), fp_text(bold = TRUE, color = "#1E8C45", font.size = 9, font.family = "Arial")),
                       ftext(title, fp_text(bold = TRUE, font.size = 9, font.family = "Arial"))), style = "Figure Title") |>
    (\(d) if (nchar(note)) body_add_par(d, note, style = "Figure Note") else d)() |>
    body_add_img(file, width = 6.6, height = h, style = "Figure")
  if (!is.null(counts) && nrow(counts)) doc <- body_add_flextable(doc, count_table(counts, label), align = "center")
  doc
}
in_words  <- function(x) c("one", "two", "three", "four", "five")[x]

# ---- 5.4 Build the report: period line, highlights -----------------------------------------------------------------------
doc <- read_docx(TEMPLATE) |> cursor_begin() |>
  body_add_par(sprintf("Reporting period: 1-%s %s", format(month_end, "%d"), month_lab), style = "Report Period") |>
  body_add_par("Highlights this month", style = "heading 2") |>
  body_add_flextable(tiles_ft, align = "center") |>
  body_add_par(sprintf("Records registered in %s (arrows compare with the previous month). Districts reporting: districts with at least one record registered in the month.", month_lab), style = "Figure Note") |>
  body_add_par("About this review", style = "heading 2")

# ---- 5.5 About this review: fixed wording; values in sprintf() update automatically each month ----
about_par <- function(doc, label, text) body_add_fpar(doc, fpar(
  ftext(paste0(label, " "), fp_text(bold = TRUE, font.size = 9.5, font.family = "Arial")),
  ftext(text, fp_text(font.size = 9.5, font.family = "Arial"))), style = "About Box")
doc <- doc |>
  about_par("Purpose.", sprintf(paste(
    "This monthly review provides district-level operational intelligence on EBS performance for %s,",
    "using data captured in the DHIS2 Event Management System (EMS) tracker. It identifies overdue processes",
    "and incomplete records requiring follow-up to strengthen the timeliness, completeness and documentation",
    "of key EBS workflow components."), month_lab)) |>
  about_par("Key findings.", sprintf(paste(
    "A total of %s records (%s signals and %s events) were reviewed across %d of %d districts.",
    "The review identified outstanding gaps, including %s signals pending verification, %s verified events",
    "without risk assessments, %s events without documented escalation dates, and %s with missing",
    "Agent/syndrome information."),
    fmt_n(nat.ind$records), fmt_n(n_signals), fmt_n(n_events), districts_reporting, nrow(districts.shp),
    fmt_n(nrow(flag.pending)), fmt_n(nrow(flag.no_ra)), fmt_n(nrow(flag.not_esc)), fmt_n(nrow(flag.agent)))) |>
  about_par("Required action.", paste(
    "District surveillance teams should prioritise verification of pending signals, completion of outstanding",
    "risk assessments, documentation of dates when events were reported to the national level, and accurate",
    "recording of the Agent/syndrome. Provincial surveillance teams should coordinate and monitor district",
    "follow-up, confirm that corrections have been made in the EMS tracker and ensure outstanding issues are",
    "resolved before the next monthly review.")) |>
  body_add_par(sprintf(paste(
    "How it is measured: signals verified within %d day of receipt (Verification date 0-%d day after the Signal/Event received date,",
    "used in place of a detection or onset date, which the system does not record); events risk assessed within %d days and",
    "escalated within %d days (first risk assessment and Date Reported National, 0-%d days after verification).",
    "Overall: all three on time. Denominator: verified signals and events; a missing or out-of-order date counts as not met."),
    VERIFY_DAYS, VERIFY_DAYS, RA_DAYS, ESC_DAYS, RA_DAYS), style = "Figure Note")

# ---- 5.6 Section 1: national performance ----------------------------------------------------
doc <- doc |> body_add_par("1 National performance overview", style = "heading 1")
doc <- add_figure(doc, 1,
  sprintf("Timeliness and documentation of key EBS workflow steps among verified signals and events, Zambia, %s (n = %s)", month_lab, fmt_n(nat.ind$verified)),
  "Each bar is one indicator. Grey = date missing: a date needed for the indicator is blank (received, verification, risk assessment or national reporting date) or the dates are out of order.",
  fig1_file, 2.3)
doc <- add_figure(doc, 2,
  sprintf("Monthly trends in verification, risk assessment, escalation and overall EBS workflow compliance, Zambia, %s", trend_lab),
  sprintf("Dashed line = %d%% target.", TARGET_PCT), fig2_file, 2.6)

# ---- 5.7 Section 2: operational review by district (Figures 3-7) ------------------------------------
doc <- doc |> body_add_par("2 Operational review summary", style = "heading 1")
doc <- add_figure(doc, 3,
  sprintf("District-level performance in timely signal verification, risk assessment and escalation of events, Zambia, %s", window_lab),
  "", fig3_file, 3.1)
doc <- add_figure(doc, 4,
  sprintf("District distribution of EBS events with missing Agent/syndrome information, Zambia, %s (n = %s)", month_lab, fmt_n(nrow(flag.agent))),
  sprintf(paste("Events refer to records classified as Type of Entry = Event. The map shows districts with at least one event missing",
                "Agent/syndrome information. No report = no signal or event registered in %s. District-level counts are provided in",
                "the accompanying table, ordered from highest to lowest."), month_lab),
  fig4_file, 2.8, count.agent, "Events")
doc <- add_figure(doc, 5,
  sprintf("District distribution of signals pending verification more than %s day after registration, Zambia, %s (n = %s)", in_words(VERIFY_DAYS), month_lab, fmt_n(nrow(flag.pending))),
  "Signals refer to records classified as Type of Entry = Signal, with verification status recorded as Pending verification.",
  fig5_file, 2.8, count.pending, "Signals")
doc <- add_figure(doc, 6,
  sprintf("District distribution of verified events without risk assessment more than %s days after verification, Zambia, %s (n = %s)", in_words(RA_DAYS), month_lab, fmt_n(nrow(flag.no_ra))),
  "", fig6_file, 2.8, count.no_ra, "Events")
doc <- add_figure(doc, 7,
  sprintf("District distribution of verified events without date of escalation more than %s days after verification, Zambia, %s (n = %s)", in_words(ESC_DAYS), month_lab, fmt_n(nrow(flag.not_esc))),
  sprintf(paste("Events should be reported to the national level within %s days of verification. The map identifies districts with at least one",
                "verified event without a documented national reporting date beyond this timeframe."), in_words(ESC_DAYS)),
  fig7_file, 2.8, count.not_esc, "Events")

# ---- 5.8 Section 3: contributors (names and roles set in Module 00) ---------------------------------
contributors_ft <- flextable(CONTRIBUTORS) |>
  font(fontname = "Arial", part = "all") |> fontsize(size = 9.5, part = "all") |>
  bold(part = "header") |> color(part = "header", color = "white") |> bg(part = "header", bg = "#1E8C45") |>
  bold(j = 1, part = "body") |> width(j = 1, width = 2.2) |> width(j = 2, width = 3.6) |>
  padding(padding.top = 4, padding.bottom = 4, padding.left = 6, part = "all") |>
  border_remove() |> hline(part = "body", border = fp_border(color = "#DDDDDD")) |>
  hline_bottom(part = "body", border = fp_border(color = "#1E8C45", width = 1.2)) |>
  bg(i = seq(2, nrow(CONTRIBUTORS), by = 2), bg = "#F3F8F4", part = "body")
doc <- doc |> body_add_break() |> body_add_par("3 Contributors", style = "heading 1") |>
  body_add_par("Members supporting the EBS operational review:", style = "Body Text") |>
  body_add_flextable(contributors_ft, align = "left")

report_file <- file.path(out_dir, sprintf("EBS_Operational_Review_%s.docx", REVIEW_MONTH))
print(doc, target = report_file)
cat("Report written:", report_file, "\n")
rm(tiles, pcts, j, of, change, in_words)
