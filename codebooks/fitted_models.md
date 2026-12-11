# Fitted Bayesian models

The fitted models behind the results in "I Remember That Question: Using Eye Tracking to
See How Prequestions Shape Reading". Code, data and manuscript:
<https://anonymous.4open.science/r/Prequestions_EyeTracking-B118/>.

Each file is a `brmsfit` object, saved by brms as `.rds`. They are grouped below by the
analysis report in the repository's `analysis/` folder that fits and summarises them
(`scripts/export_brms_cache.R` puts them in one folder per report; on Zenodo they are
listed without folders). Archived on Zenodo [link masked for review].

## Use

To reproduce the analysis without refitting, run `Rscript scripts/download_models.R` from
the repository root (it downloads every fit into
`analysis/brms_cache/`), then `targets::tar_make()`.

To inspect a fit on its own:

```r
library(brms)
library(cogmod)   # needed for the ex-Gaussian models (family cogmod_exgaussian)
m <- readRDS("bayes_status_total_fix.rds")
summary(m)
```

## How they were fitted

- brms 2.23.2 with the stanli backend (stanli 0.31.0), R 4.6.1; the ex-Gaussian family is
  from cogmod 0.3.3. Exact versions: `codebooks/r_package_versions.csv` in the repository.
- 4 chains × 11,000 iterations (1,000 warmup): 40,000 posterior draws per model.
  `adapt_delta = 0.95`, `init = 0`, `seed = 2026`, all parameters saved
  (`save_pars(all = TRUE)`).
- Priors: `R/bayes_helpers.R` and the analysis reports; every effect of interest has the
  same prior within a model.
- The prior-only models used for the Savage–Dickey Bayes factors are not included; the
  analysis reports regenerate them (a few minutes each).

**Predictors.** `status`: the material's status for the reader (prequestioned,
non-prequestioned, or no-prequestion, labelled `Control`). `condition`: the reader's group
(Polio prequestions, TB prequestions, or no prequestions, `Control`). `topic`: Polio or TB.
Models named `bayes_status_*` pool the two prequestion groups (Status + Topic); models named
`bayes_cond_topic_*` are the preregistered Group × Topic models. Random effects are the
maximal structure the design allows: by-participant intercepts and Topic slopes, and
by-item (sentence or question) intercepts and Status or Group slopes.

Durations are in **seconds per word**.

## Prequestions (`prequestions/`)

| File | Outcome | Family | Formula | n |
|---|---|---|---|---|
| `bayes_preq_betabin.rds` | Points earned per prequestion, out of its maximum | beta-binomial | `points \| trials(max_points) ~ condition + (1 \| participant) + (1 \| question)` | 455 |

## Final test (`final_test/`)

| File | Outcome | Family | Formula | n |
|---|---|---|---|---|
| `bayes_status_final_test_bb.rds` | Points earned per final-test question, out of its maximum | beta-binomial | `points \| trials(max_points) ~ status + topic + (1 + topic \| participant) + (1 + status \| question)` | 1,380 |
| `bayes_cond_topic_final_test_bb.rds` | as above | beta-binomial | `points \| trials(max_points) ~ condition * topic + (1 + topic \| participant) + (1 + condition \| question)` | 1,380 |
| `bayes_status_final_test_binomial.rds` | as above; the binomial model the beta-binomial was compared with | binomial | as `bayes_status_final_test_bb` | 1,380 |

## Eye movements (`eye_tracking/`)

One row per participant × target sentence. For the ex-Gaussian models, μ and τ depend on
the predictors and σ has a by-participant intercept (`sigma ~ 1 + (1 | participant)`).

| File | Outcome | Family | Fixed effects (μ, and τ for ex-Gaussian) | n |
|---|---|---|---|---|
| `bayes_status_total_fix.rds` | Total gaze duration (`total_fix`) | ex-Gaussian (`cogmod_exgaussian`) | `status + topic` | 1,363 |
| `bayes_cond_topic_total_fix.rds` | Total gaze duration | ex-Gaussian | `condition * topic` | 1,363 |
| `bayes_status_go_past_exg.rds` | Selective regression-path duration (first-pass reading; `first_pass`) | ex-Gaussian | `status + topic` | 1,321 |
| `bayes_cond_topic_go_past_exg.rds` | Selective regression-path duration | ex-Gaussian | `condition * topic` | 1,321 |
| `bayes_status_regressed_in.rds` | Regression-in (look-back from later text; 0/1) | Bernoulli | `status + topic` | 1,321 |
| `bayes_cond_topic_regressed_in.rds` | Regression-in | Bernoulli | `condition * topic` | 1,321 |
| `bayes_status_reread_after.rds` | Re-reading time, when the sentence was re-read (`reread_time`) | Gamma | `status + topic` | 496 |
| `bayes_cond_topic_reread_after.rds` | Re-reading time | Gamma | `condition * topic` | 496 |

Measure definitions: `codebooks/derived_et_measures.md` in the repository.

## Analyses added in review (`review/`)

Fitted by the analysis reports added during peer review. Priors, families and sampling
settings are as in the main models unless noted; the prior-width robustness refits
(`analysis/bf_robustness.qmd`) are not archived.

| File | Report | Outcome | Family | Formula | n |
|---|---|---|---|---|---|
| `bayes_lookback_recall_bb.rds` | `reread_recall.qmd` | Points per posttest question, by whether the reader looked back to its answer sentence (`lookback`) | beta-binomial | `points \| trials(max_points) ~ status * lookback + topic + (1 + topic + lookback \| participant) + (1 + status * lookback \| question)` | 1,321 |
| `prereg_whole_test_bb.rds` | `final_test_prereg.qmd` | Points per posttest question; preregistered whole-test comparison (prequestions vs. none, `preq_group`) | beta-binomial | `points \| trials(max_points) ~ preq_group + topic + (1 + topic \| participant) + (1 + preq_group \| question)` | 1,380 |
| `prereg_status_topic12_binomial.rds` | `final_test_prereg.qmd` | Points out of 12 per topic (preregistered score) | binomial | `points \| trials(max_points) ~ status + topic + (1 + topic \| participant)` | 276 |
| `review_status_final_test_bb_drop_preq_any.rds` | `final_test_preq_correct.qmd` | As `bayes_status_final_test_bb`, without prequestioned questions on which any points were earned before reading | beta-binomial | as `bayes_status_final_test_bb` | 1,307 |
| `review_status_final_test_bb_drop_preq_full.rds` | `final_test_preq_correct.qmd` | As above, without prequestioned questions answered fully correctly before reading | beta-binomial | as `bayes_status_final_test_bb` | 1,353 |
| `review_status_reread_hurdle.rds` | `reread_hurdle.qmd` | Re-reading time per sentence read, with sentences not re-read as zero (`reread`) | hurdle-Gamma | `reread ~ status + topic + (1 + topic \| participant) + (1 + status \| sentence)`, and the same for `hu` | 1,321 |
| `uncorrected_status_total_fix.rds` | `drift_sensitivity.qmd` | Total gaze duration without drift correction | ex-Gaussian | as `bayes_status_total_fix` | 1,352 |
| `uncorrected_status_go_past_exg.rds` | `drift_sensitivity.qmd` | Selective regression-path duration without drift correction | ex-Gaussian | as `bayes_status_go_past_exg` | 1,313 |
| `uncorrected_status_regressed_in.rds` | `drift_sensitivity.qmd` | Regression-in without drift correction | Bernoulli | as `bayes_status_regressed_in` | 1,313 |
| `uncorrected_status_reread_after.rds` | `drift_sensitivity.qmd` | Re-reading time without drift correction | Gamma | as `bayes_status_reread_after` | 522 |
