# Codebook: `analysis/results_*.rds`

**What they are.** The results the manuscript reads, written by the analysis reports
(`analysis/*.qmd`). Each report's file is a named list of
tables. Values are posterior summaries (40,000 draws): `Mean` = posterior mean, `CI_low`/
`CI_high` = 95% credible interval, `pd` = probability of direction, `ROPE_*` = bayestestR's
default ROPE output (not reported). Durations are in s per word; proportions 0–1.

Common keys: `model` = the measure (`final_test`, `prequestions`, `total_fix` = total gaze
duration, `first_pass` = selective regression-path duration, `regressed_in` = regression-in,
`reread_time` = re-reading time); `parameter` = `mu` (the mean, or the ex-Gaussian μ) or
`tau` (ex-Gaussian τ); `status` = `Prequestioned`, `Non-prequestioned`, `Control` (no
prequestions); `condition` = group (`Control`, `Polio`, `TB`); `topic` = `Polio`, `TB`.

| Element | Description |
|---|---|
| `bf` | Pooled models: Savage–Dickey Bayes factors for `Prequestioned - Control` and `Non-prequestioned - Control` (`log_BF`, `BF10`, `BF01`; `scale` = link or response scale). |
| `est` | Pooled models: the same comparisons' estimates (`Level1` − `Level2`). |
| `means`, `means_draws` | Pooled models: estimated means by status, and their posterior draws (`draw`, `value`). |
| `bf_topic`, `est_topic` | Group × Topic models: Bayes factors and estimates for `Polio - TB` within each group and the interaction (Polio group − TB group). |
| `means_topic`, `means_topic_draws` | Group × Topic models: means by group and topic (with the sentence's `status`), and their draws. |
| `diag` | Convergence: divergent transitions, maximum R-hat, minimum bulk ESS per model. |
| `sens` | priorsense power-scaling sensitivity per parameter (`prior`, `likelihood`, `diagnosis`). |
| `settings` | Sampler settings and prior widths (`s_log`, `s_logit`, `s_mu`). |
| `n_draws` | (eye tracking) Number of posterior draws. |
| `score_fit` | (final test) Posterior predictive check: observed and predicted share of each score (`lo`, `hi` = 95% interval) for the beta-binomial and binomial models. |
| `preq_means`, `preq_diff` | (prequestions) Mean proportion of points by condition and the Polio − TB difference. |

`analysis/results_bf_robustness.rds` (`analysis/bf_robustness.qmd`; read by the manuscript's
footnote on the prior width) holds `rob`: one row per reported comparison (`set` = `status`
or `topic` (Group × Topic), `model`, `parameter`, `comparison`), with `BF10_x0.5`, `BF10_x1`
(the main analysis) and `BF10_x2`, the BF10 with every effect prior at 0.5, 1 and 2 times
its width (one-sided for directional comparisons, as in the main analysis); `cat_x*` (the
evidence category), `concl_x*` (`H1` = BF10 > 3, `H0` = BF10 < 1/3, `anecdotal`),
`same_conclusion` (the same `concl` at all three widths) and `reversal` (BF10 > 3 at one
width and < 1/3 at another). `diag` has the refits' convergence diagnostics (`scale` = width).

`analysis/results_reread_hurdle.rds` (`analysis/reread_hurdle.qmd`; run outside
`tar_make()`) holds `diag` (convergence of the hurdle-Gamma model) and `est`: the expected
re-reading time per sentence with sentences not re-read counted as 0, in ms per word, for
each status and for the differences with the reading-only group (`comparison`, `Mean`,
`CI_low`/`CI_high` (95%), `CI90_low`/`CI90_high`, `pd`).
