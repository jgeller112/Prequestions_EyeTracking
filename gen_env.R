# Generate default.nix: a reproducible Nix environment for this project (rix,
# https://docs.ropensci.org/rix/)
#
# Pins R 4.6.1 and the CRAN packages to the 2026-10-13 rstats-on-nix snapshot (the last
# with R 4.6.1), the GitHub packages to the commits the results were produced with, and
# Quarto. Regenerate default.nix after changing this file:
#   Rscript gen_env.R
# Then enter the environment and run the pipeline:
#   nix-shell
#   Rscript -e 'targets::tar_make()'
#
# stanli needs its runtime library (libstanli), which it downloads from GitHub rather than
# bundling. The shell hook installs it on entering nix-shell: stanli_install() fetches the
# release that matches the pinned stanli version into the user cache, and does nothing if
# it is already there.

library(rix)

rix(
  date = "2026-10-13",
  r_pkgs = c(
    # data handling, figures, text
    "tidyverse", "janitor", "here", "png", "patchwork", "scales", "viridisLite",
    "knitr", "rmarkdown", "xfun", "quarto", "jsonlite", "openxlsx",
    # pipeline
    "targets", "tarchetypes", "callr",
    # models and summaries
    "easystats", "lme4", "lmerTest", "glmmTMB", "car", "reformulas", "parameters",
    "bayestestR", "modelbased", "marginaleffects", "insight", "priorsense", "posterior",
    "extraDistr", "ggdist", "ggtext", "irr",
    # suggested dependencies, not installed with the packages that use them: collapse
    # (modelbased/marginaleffects averaged estimates), logspline (bayestestR Bayes
    # factors), emmeans and xtable (loaded by modelbased), htmlwidgets (HTML reports)
    "collapse", "logspline", "emmeans", "xtable", "htmlwidgets",
    # text analysis of the materials
    "quanteda", "quanteda.textstats", "udpipe"
  ),
  git_pkgs = list(
    # brms with the stanli backend (development version, after brms 2.23.0)
    list(package_name = "brms",
         repo_url = "https://github.com/paul-buerkner/brms",
         commit = "426188cdb88b194676af43731fc88b8259d3bae7"),
    # ex-Gaussian family (cogmod 0.3.3)
    list(package_name = "cogmod",
         repo_url = "https://github.com/DominiqueMakowski/cogmod",
         commit = "991dd991e9c52479f817e2dba76026f633797404"),
    # Stan interpreter used to sample the models (stanli 0.31.0)
    list(package_name = "stanli",
         repo_url = "https://github.com/seantalts/stanli",
         commit = "f29a7cfc808ee5a5d7d14884ab4b85931eee156f")
  ),
  system_pkgs = c("quarto"),
  shell_hook = "Rscript -e 'stanli::stanli_install(quiet = TRUE)'",
  ide = "none",
  project_path = ".",
  overwrite = TRUE,
  print = FALSE
)

# The stanli R package is in the r/ subfolder of its repository, which rix's git_pkgs
# cannot express: build it from there
nix <- readLines("default.nix")
i <- grep('name = "stanli";', nix, fixed = TRUE)
stopifnot(length(i) == 1)
nix <- append(nix, '      postUnpack = "sourceRoot=$sourceRoot/r";', after = i)
writeLines(nix, "default.nix")
