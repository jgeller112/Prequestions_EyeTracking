# =====================================================================================
# pyemread consistency check, part 1: export word-level region files
# =====================================================================================
# Re-runs Steps 1-2 of scripts/derive_et_measures.R (text layout + screen geometry from
# the page images), so pyemread gets exactly the same text positions as our pipeline,
# and writes one pyemread region file per page (pageN.region.csv, pixels, 1920 x 1080).
# Each word box spans its letters +/- half a character, so neighbouring boxes touch.
# `sentence_id` = our sentence_index, so pyemread's sentence measures use our sentences.
#
# Run from the project root:  Rscript analysis/pyemread_check/make_regions.R
# Nothing in data/ is written.

suppressMessages(library(tidyverse))
out_dir <- here::here("analysis", "pyemread_check", "regions")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# Steps 1-2 only (lines 1-334 of the derivation script; reads the data, writes nothing)
src <- readLines(here::here("scripts", "derive_et_measures.R"))
end_step2 <- grep("^line_y <- select\\(image_lines", src)
stopifnot(length(end_step2) == 1)
eval(parse(text = src[seq_len(end_step2)]))

W <- 1920; H <- 1080

words <- layout |>
  arrange(page, line, col) |>
  group_by(page, line) |>
  mutate(word_in_line = cumsum(char != " " & lag(char, default = " ") == " ")) |>
  filter(char != " ") |>
  group_by(page, line, word_in_line) |>
  summarise(word = paste(char, collapse = ""), first_col = min(col), last_col = max(col),
            sentence_id = first(sentence_index),
            n_sent = n_distinct(sentence_index), .groups = "drop") |>
  left_join(line_y, by = c("page", "line")) |>
  left_join(line_spacing, by = "page")
stopifnot(all(words$n_sent == 1))   # no word straddles two sentences

walk(1:4, \(p) {
  words |>
    filter(page == p) |>
    arrange(line, first_col) |>
    transmute(Name = paste0("page", p), Language = "English",
              WordID = row_number(), Word = word, length = nchar(word),
              height = round(0.6 * spacing * H), baseline = round(y * H),
              line_no = line,
              x1_pos = round((left_margin + (first_col - 0.5) * char_width) * W, 1),
              y1_pos = round((y - 0.3 * spacing) * H, 1),
              x2_pos = round((left_margin + (last_col + 1.5) * char_width) * W, 1),
              y2_pos = round((y + 0.3 * spacing) * H, 1),
              b_x1 = x1_pos, b_y1 = round((y - 0.5 * spacing) * H, 1),
              b_x2 = x2_pos, b_y2 = round((y + 0.5 * spacing) * H, 1),
              sentence_id) |>
    write_csv(file.path(out_dir, sprintf("page%d.region.csv", p)))
})
cat(sprintf("Wrote %d word regions on %d pages to %s\n", nrow(words), 4, out_dir))
