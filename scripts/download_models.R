# Download the fitted Bayesian models from Zenodo
#
# The fits are archived at https://doi.org/10.5281/zenodo.23985341 (the concept DOI, which
# always resolves to the latest version) as the .rds files brms saves (<name>.rds; collected
# by scripts/export_brms_cache.R), with a README.md that describes each model. This script
# downloads every fit into analysis/brms_cache/, where brms reuses them instead of
# refitting, skipping files that are already there and intact, and checks each against
# Zenodo's MD5 checksum.
#
# Run from the project root before targets::tar_make():
#   Rscript scripts/download_models.R
# About 3.3 GB.

record_id <- "23985341"   # concept record: the latest version
cache_dir <- here::here("analysis", "brms_cache")
dir.create(cache_dir, showWarnings = FALSE)
options(timeout = max(3600, getOption("timeout")))

record <- jsonlite::fromJSON(sprintf("https://zenodo.org/api/records/%s", record_id))
files <- record$files
files <- files[grepl("^bayes_.*[.]rds$", files$key), ]
if (nrow(files) == 0) stop("No fitted models (bayes_*.rds) in Zenodo record ", record$id)
message(sprintf("Zenodo record %s (%s): %d fitted models, %.1f GB", record$id, record$doi,
                nrow(files), sum(files$size) / 1e9))

md5_ok <- function(path, checksum) {
  file.exists(path) && unname(tools::md5sum(path)) == sub("^md5:", "", checksum)
}

for (i in seq_len(nrow(files))) {
  dest <- file.path(cache_dir, files$key[i])
  if (md5_ok(dest, files$checksum[i])) next
  message(sprintf("[%d/%d] %s", i, nrow(files), files$key[i]))
  download.file(files$links$self[i], dest, mode = "wb", quiet = TRUE)
  if (!md5_ok(dest, files$checksum[i])) {
    unlink(dest)
    stop("Checksum mismatch for ", files$key[i], "; rerun the script to retry.")
  }
}
message("All fitted models are in ", cache_dir,
        ". Run targets::tar_make(); brms reuses them instead of refitting.")
