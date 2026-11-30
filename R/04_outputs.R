# =============================================================================
# EBS 1-2-2 OPERATIONAL REVIEW
# Module 04 - Figures, maps and Excel workbooks
# -----------------------------------------------------------------------------
# Input : results of Module 03
# Creates:
#   districts.shp   district boundaries (from districts.raw), names matched to DHIS2
#   fig1 ... fig7   the report figures (ggplot objects), also saved as PNG
#   output/<month>/EBS_1-2-2_Action_Lists_<month>.xlsx   records to act on (lists A-D)
#   output/<month>/EBS_1-2-2_Cleaning_<month>.xlsx       cleaning log and excluded records
# =============================================================================
cat("\n== Module 04 Outputs ==\n")

# ---- 4.1 Colours and chart style ---------------------------------------------------------
pal <- list(green = "#1F8A3B", amber = "#F08C1E", red = "#D62828", flag = "#E4572E",
            noreport = "#DADADA", ink = "#222222", quiet = "#6B6B6B",
            cause = c("Met" = "#1F8A3B", "Late" = "#F08C1E", "Date missing" = "#8C8C8C"))
indicator_label <- c(s1 = "Signals verified within 1 day of onset",
                     s2 = "Events risk assessed within 2 days",
                     s3 = "Events escalated within 2 days")
theme_ebs <- theme_minimal(base_size = 10, base_family = FONT) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
        axis.title = element_text(colour = pal$quiet, size = 9), axis.text = element_text(colour = pal$ink),
        legend.position = "bottom", legend.title = element_blank(), plot.margin = margin(4, 8, 4, 4))
save_png <- function(plot, file, h) { ggsave(file.path(out_dir, file), plot, width = 6.6, height = h, dpi = 200, bg = "white"); file.path(out_dir, file) }

# ---- 4.2 District boundaries ---------------------------------------------------------------
# OCHA COD-AB Zambia v02 (DMMU), admin level 2. Names are matched to DHIS2 ignoring capitals;
# the crosswalk covers real spelling differences (shapefile name = DHIS2 name).
crosswalk <- c("Senga Hill" = "Senga")
sf::sf_use_s2(FALSE)
districts.shp <- districts.raw |>   # imported in Module 01
  st_simplify(preserveTopology = TRUE, dTolerance = 0.002) |> suppressWarnings() |> suppressMessages()
dhis2_names <- unique(ebs$district)
shp_names   <- recode(districts.shp$adm2_name, !!!crosswalk)
districts.shp$district <- ifelse(tolower(shp_names) %in% tolower(dhis2_names),
                                 dhis2_names[match(tolower(shp_names), tolower(dhis2_names))], shp_names)
districts.shp <- select(districts.shp, district, province = adm1_name)

no_boundary <- setdiff(dhis2_names, districts.shp$district)
log_step("geo", "G1", if (length(no_boundary)) paste("No boundary for:", paste(no_boundary, collapse = ", "))
                      else "All DHIS2 districts matched a boundary",
         length(dhis2_names), length(no_boundary), length(dhis2_names))

# ---- 4.3 Figure 1: national 1-2-2 by outcome (review month) -----------------------------------
fig1 <- causes.122 |>
  mutate(step = factor(indicator_label[step], levels = rev(indicator_label)),
         outcome = factor(outcome, levels = rev(names(pal$cause)))) |>
  ggplot(aes(pct, step, fill = outcome)) +
  geom_col(width = 0.62, colour = "white", linewidth = 0.4) +
  geom_text(aes(label = ifelse(pct >= 6, paste0(round(pct), "%"), "")),
            position = position_stack(vjust = 0.5), colour = "white", size = 3.3, fontface = "bold") +
  geom_vline(xintercept = TARGET_PCT, linetype = "dashed", linewidth = 0.4) +
  geom_text(data = distinct(causes.122, step, total) |> mutate(step = factor(indicator_label[step], levels = rev(indicator_label))),
            aes(x = 101, y = step, label = paste0("n = ", total)), inherit.aes = FALSE, hjust = 0, size = 3, colour = pal$quiet) +
  scale_fill_manual(values = pal$cause, breaks = names(pal$cause)) +
  scale_x_continuous(limits = c(0, 112), breaks = seq(0, 100, 20), labels = function(x) paste0(x, "%"), expand = c(0, 0)) +
  labs(x = "Share of verified signals and events (dashed line = 80% target)", y = NULL) + theme_ebs
fig1_file <- save_png(fig1, "fig1_122_by_outcome.png", 2.3)

# ---- 4.4 Figure 2: monthly trend (history file, last 12 months) ----------------------------------
trend <- history |> filter(month > format(month_start %m-% months(12), "%Y-%m"), month <= REVIEW_MONTH) |>
  mutate(date = as.Date(paste0(month, "-01"))) |>
  pivot_longer(c(S1, S2, S3, S4), names_to = "ind", values_to = "pct") |>
  mutate(ind = factor(ind, levels = c("S4", "S1", "S2", "S3"),
                      labels = c("Full 1-2-2", indicator_label)))
fig2 <- ggplot(trend, aes(date, pct, colour = ind, linewidth = ind)) +
  geom_hline(yintercept = TARGET_PCT, linetype = "dashed", linewidth = 0.4) +
  geom_line() + geom_point(size = 1.6) +
  geom_text_repel(data = filter(trend, date == max(date)), aes(label = paste0(round(pct), "%")),
                  nudge_x = 12, direction = "y", hjust = 0, size = 3.1, segment.size = 0.2,
                  box.padding = 0.3, min.segment.length = 0, xlim = c(max(trend$date) + 6, NA), show.legend = FALSE) +
  scale_colour_manual(values = setNames(c(pal$ink, "#4E79A7", "#E15759", "#B07AA1"), c("Full 1-2-2", indicator_label))) +
  scale_linewidth_manual(values = c(1.3, 0.7, 0.7, 0.7), guide = "none") +
  guides(colour = guide_legend(nrow = 2, byrow = TRUE)) +
  scale_y_continuous(limits = c(0, 100), labels = function(x) paste0(x, "%")) +
  scale_x_date(date_labels = "%b", breaks = unique(trend$date), expand = expansion(mult = c(0.02, 0.10))) +
  coord_cartesian(clip = "off") +
  labs(x = NULL, y = "Verified, on time") +
  theme_ebs + theme(panel.grid.major.y = element_line(colour = "#EEEEEE"))
fig2_file <- save_png(fig2, "fig2_122_trend.png", 2.6)

# ---- 4.5 Figure 3: district performance map, three panels (district window) ------------------------
perf_map <- lapply(c("S1", "S2", "S3"), function(k) mutate(districts.shp, ind = k)) |> bind_rows() |>
  left_join(dist.122 |> select(district, verified, S1, S2, S3) |>
              pivot_longer(c(S1, S2, S3), names_to = "ind", values_to = "pct"), by = c("district", "ind")) |>
  mutate(class = factor(case_when(is.na(verified) | verified == 0 ~ "No report",
                                  pct >= 80 ~ "80% or more", pct >= 60 ~ "60-79%", TRUE ~ "Below 60%"),
                        levels = c("80% or more", "60-79%", "Below 60%", "No report")),
         ind = factor(ind, levels = c("S1", "S2", "S3"), labels = indicator_label))
fig3 <- ggplot(perf_map) +
  geom_sf(aes(fill = class), colour = "white", linewidth = 0.15) +
  facet_wrap(~ind, nrow = 1, labeller = label_wrap_gen(width = 22)) +
  scale_fill_manual(values = c("80% or more" = pal$green, "60-79%" = pal$amber, "Below 60%" = pal$red, "No report" = "#E6E6E6"), drop = FALSE) +
  guides(fill = guide_legend(nrow = 1)) +
  labs(caption = "Boundaries: OCHA COD-AB Zambia (DMMU).") +
  theme_void(base_family = FONT, base_size = 9) +
  theme(legend.position = "bottom", legend.title = element_blank(), strip.text = element_text(size = 9, face = "bold"),
        plot.caption = element_text(size = 7, colour = "#6B6B6B", face = "italic", hjust = 1))
fig3_file <- save_png(fig3, "fig3_district_performance.png", 3.1)

# ---- 4.6 Figures 4-7: flag maps (review month) -----------------------------------------------------
# Orange = district with at least one flagged record; grey = no report; white = reported, nothing flagged.
flag_map <- function(counts, reporting, label) {
  d <- districts.shp |> left_join(select(counts, district, n), by = "district") |>
    mutate(class = factor(case_when(!is.na(n) ~ label, !district %in% reporting ~ "No report", TRUE ~ NA_character_),
                          levels = c(label, "No report")))
  ggplot(d) + geom_sf(aes(fill = class), colour = "#C8C8C8", linewidth = 0.15) +
    scale_fill_manual(values = setNames(c(pal$flag, pal$noreport), c(label, "No report")),
                      na.value = "white", na.translate = FALSE, drop = FALSE) +
    theme_void(base_family = FONT, base_size = 9) + theme(legend.position = "right", legend.title = element_blank())
}
reporting_all    <- unique(ebs.month$district)

fig4 <- flag_map(count.agent,   reporting_all,    "Events with Agent/syndrome blank")
fig5 <- flag_map(count.pending, reporting_all,    sprintf("Signals pending verification more than %d day", VERIFY_DAYS))
fig6 <- flag_map(count.no_ra,   reporting_all,    sprintf("Verified events with no risk assessment more than %d days", RA_DAYS))
fig7 <- flag_map(count.not_esc, reporting_all,    sprintf("Verified events not escalated more than %d days", ESC_DAYS))
fig4_file <- save_png(fig4, "fig4_agent_blank.png", 2.8)
fig5_file <- save_png(fig5, "fig5_pending_verification.png", 2.8)
fig6_file <- save_png(fig6, "fig6_no_risk_assessment.png", 2.8)
fig7_file <- save_png(fig7, "fig7_not_escalated.png", 2.8)

# ---- 4.7 Action workbook: one sheet per list, plus a district summary -------------------------------
list_sheet <- function(d) d |> arrange(province, district, reg) |>
  transmute(Province = province, District = district, `EMS ID` = ems_id,
            `Type of Entry` = sub("ENTRY_TYPE_", "", entry), Status = sub("VERIFICATION_STATUS_", "", status),
            Registered = reg, `Event start` = onset, Verified = ver, `Risk assessed` = ra_first,
            `Reported national` = national, Risk = sub("RISK_SCORE_", "", risk),
            `Agent/syndrome` = agent_code, `Agent/syndrome Label` = agent_label)
district_summary <- bind_rows(
    mutate(count.pending, list = "A Pending verification"), mutate(count.no_ra, list = "B No risk assessment"),
    mutate(count.not_esc, list = "C Not escalated"),        mutate(count.agent, list = "D Agent-syndrome blank")) |>
  pivot_wider(names_from = list, values_from = n, values_fill = 0) |>
  arrange(province, district) |> rename(Province = province, District = district)
write_xlsx(list(`District summary`       = district_summary,
                `A Pending verification` = list_sheet(flag.pending),
                `B No risk assessment`   = list_sheet(flag.no_ra),
                `C Not escalated`        = list_sheet(flag.not_esc),
                `D Agent-syndrome blank` = list_sheet(flag.agent)),
           file.path(out_dir, sprintf("EBS_1-2-2_Action_Lists_%s.xlsx", REVIEW_MONTH)))

# ---- 4.8 Cleaning workbook: log and every excluded record ---------------------------------------------
write_xlsx(list(`Cleaning log` = cleaning.log, `Excluded data.raw` = excluded.data, `Excluded ra.raw` = excluded.ra),
           file.path(out_dir, sprintf("EBS_1-2-2_Cleaning_%s.xlsx", REVIEW_MONTH)))

cat("Figures 1-7 saved; action and cleaning workbooks written to", out_dir, "\n")
if (length(no_boundary)) warning("Districts with no boundary in the shapefile: ", paste(no_boundary, collapse = ", "))
rm(crosswalk, dhis2_names, shp_names, trend, perf_map)
