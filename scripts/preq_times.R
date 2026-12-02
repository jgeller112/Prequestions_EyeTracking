# Time spent on each prequestion (requested in review, Reviewer 1, Comment 1)
#
# Input:  data/raw/psychopy/prequestions/*.csv (PsychoPy output, one file per session)
# Output: data/derived/preq_times.csv  one row per participant x prequestion:
#         et_id, et_group, questnum, topic, response_type (Answer, "I don't know", Blank),
#         time_s (seconds from question onset until the participant moved on)
#
# Kept separate from grade_prequestions.R so that the scored files (and the analyses that
# depend on them) are unchanged. Same session/ID handling as the scoring.

source(here::here("scripts", "scoring_rubric.R"))

key <- read_csv(here::here("stimuli", "answer_key.csv"), show_col_types = FALSE)
et_ids <- load_et_ids()

raw <- read_psychopy(here::here("data", "raw", "psychopy", "prequestions")) |>
  filter(!str_squish(participant) %in% test_sessions)

# Onset and offset of each question screen (rows in the order score_responses keeps)
timing <- raw |>
  filter(!is.na(Question)) |>
  transmute(file, response_raw = str_squish(textbox_2.text),
            time_s = as.numeric(Preq_Phase.stopped) - as.numeric(Preq_Phase.started))

scored <- score_responses(raw, key)
stopifnot(nrow(scored) == nrow(timing), identical(scored$file, timing$file),
          identical(scored$response, timing$response_raw))

times <- bind_cols(scored, select(timing, time_s)) |>
  match_et_ids(et_ids) |>
  filter(!is.na(et_id), et_group != "Control") |>
  mutate(response_type = case_when(is.na(response) | response == "" ~ "Blank",
                                   blank ~ "I don't know",
                                   TRUE ~ "Answer")) |>
  select(et_id, et_group, questnum, topic, response_type, time_s)
stopifnot(!anyNA(times$time_s), all(times$time_s > 0))

write_csv(times, here::here("data", "derived", "preq_times.csv"))

cat("\nPrequestion times (s) by response type:\n")
print(times |> group_by(response_type) |>
        summarise(n = n(), median = median(time_s), M = mean(time_s), .groups = "drop"))
