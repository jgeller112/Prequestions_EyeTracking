# Collect the fitted Bayesian models for archiving on Zenodo
#
# Copies each fit used by the analysis documents from analysis/brms_cache/ (the .rds files
# brms saves, unchanged) into models/, in one folder per analysis report
# (prequestions/, final_test/, eye_tracking/, and review/ for the analyses added in
# review), with codebooks/fitted_models.md as
# models/README.md. Upload the 22 .rds files and README.md to Zenodo (Zenodo lists files
# flat, without folders); scripts/download_models.R downloads the fits into
# analysis/brms_cache/, where brms reuses them instead of refitting. models/ is not
# tracked by git.
#
# The prior-only models (*_prior.rds) are not exported: the analysis documents regenerate
# them when they are missing (a few minutes per model).
#
# Run from the project root after the fits have changed: Rscript scripts/export_brms_cache.R

cache_dir <- here::here("analysis", "brms_cache")
model_dir <- here::here("models")

# Fits used by the analysis documents, by the report that fits them
fits <- list(
  prequestions = "bayes_preq_betabin",
  # beta-binomial, and the binomial model it was compared with
  final_test   = c("bayes_status_final_test_bb", "bayes_cond_topic_final_test_bb",
                   "bayes_status_final_test_binomial"),
  # status models and Group x Topic models
  eye_tracking = c("bayes_status_total_fix", "bayes_cond_topic_total_fix",
                   "bayes_status_go_past_exg", "bayes_cond_topic_go_past_exg",
                   "bayes_status_regressed_in", "bayes_cond_topic_regressed_in",
                   "bayes_status_reread_after", "bayes_cond_topic_reread_after"),
  # analyses added in review: look-backs and recall (reread_recall.qmd), the preregistered
  # posttest checks (final_test_prereg.qmd), the posttest without questions answered before
  # reading (final_test_preq_correct.qmd), re-reading time per sentence (reread_hurdle.qmd),
  # and the eye-movement measures without drift correction (drift_sensitivity.qmd). The
  # prior-width robustness refits (bf_robustness.qmd, about 68 GB) are not archived.
  review       = c("bayes_lookback_recall_bb", "prereg_whole_test_bb",
                   "prereg_status_topic12_binomial",
                   "review_status_final_test_bb_drop_preq_any",
                   "review_status_final_test_bb_drop_preq_full",
                   "review_status_reread_hurdle",
                   "uncorrected_status_total_fix", "uncorrected_status_go_past_exg",
                   "uncorrected_status_regressed_in", "uncorrected_status_reread_after")
)

src <- file.path(cache_dir, paste0(unlist(fits), ".rds"))
missing <- src[!file.exists(src)]
if (length(missing) > 0) stop("Not in ", cache_dir, ": ", paste(basename(missing), collapse = ", "),
                              ". Render the analysis documents first (targets::tar_make()).")

# models/ holds only the archive's contents: start from an empty folder
unlink(model_dir, recursive = TRUE)
for (folder in names(fits)) {
  dir.create(file.path(model_dir, folder), recursive = TRUE)
  from <- file.path(cache_dir, paste0(fits[[folder]], ".rds"))
  to   <- file.path(model_dir, folder, basename(from))
  if (!all(file.copy(from, to, copy.date = TRUE))) stop("Could not copy the fits in ", folder)
  stopifnot(unname(tools::md5sum(to)) == unname(tools::md5sum(from)))
}
file.copy(here::here("codebooks", "fitted_models.md"), file.path(model_dir, "README.md"))

out <- list.files(model_dir, "[.]rds$", recursive = TRUE)
message(sprintf("%d fits (%.1f GB) and README.md in %s/: upload them to Zenodo",
                length(out), sum(file.size(file.path(model_dir, out))) / 1e9, model_dir))
