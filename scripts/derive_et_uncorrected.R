# Eye-movement measures WITHOUT drift correction (sensitivity analysis requested in review,
# Reviewer 4, Comment 5).
#
# Runs derive_et_measures.R with drift_correction = FALSE: each chain of fixations is
# assigned to the text line nearest its recorded position, with no vertical offset or
# linear drift model; everything else (fixation filters, chains, sentence mapping, start
# of reading, measure definitions) is identical.
#
# Output: data/derived/et_measures_uncorrected.tsv  same columns as et_measures.tsv
#         data/derived/drift_assignment_check.rds   how often the correction changed the
#                                                   sentence a fixation was assigned to

drift_correction <- FALSE
source(here::here("scripts", "derive_et_measures.R"), local = TRUE)

corrected <- read_tsv(here::here("data", "derived", "fixations.tsv"), show_col_types = FALSE) |>
  select(recording, page, event_index, sentence_corrected)
cmp <- fix |>
  select(recording, page, event_index, sentence_uncorrected = sentence_corrected) |>
  inner_join(corrected, by = c("recording", "page", "event_index"))
stopifnot(nrow(cmp) == nrow(fix), nrow(cmp) == nrow(corrected))
# changed = assigned to a different sentence, or on the text in one version only
same <- \(u, k) (is.na(u) & is.na(k)) | (!is.na(u) & !is.na(k) & u == k)
cmp <- mutate(cmp, changed = !same(sentence_uncorrected, sentence_corrected))
by_page <- cmp |> group_by(recording, page) |> summarise(changed = mean(changed), .groups = "drop")
check <- list(changed_overall = mean(cmp$changed),
              changed_median_page = median(by_page$changed),
              changed_q = quantile(by_page$changed, c(.25, .75)),
              assigned_uncorrected = mean(!is.na(cmp$sentence_uncorrected)),
              assigned_corrected = mean(!is.na(cmp$sentence_corrected)))
saveRDS(check, here::here("data", "derived", "drift_assignment_check.rds"))
cat("\nSentence assignment changed by the drift correction:\n"); str(check)
