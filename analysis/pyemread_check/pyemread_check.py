"""
pyemread consistency check, part 2: run pyemread on our fixations and compare.

Compares scripts/derive_et_measures.R (our pipeline) with pyemread
(https://github.com/gtojty/pyemread, v2.2.3) on the same input:

  * Fixations: data/derived/fixations.tsv -- the same fixations our pipeline used
    (80-1000 ms, on screen), with the RECORDED (uncorrected) gaze position, so
    pyemread does its own line assignment.
  * Text positions: regions/pageN.region.csv from make_regions.R (our layout).

Three line-assignment routes are run through pyemread:
  SLICE     pyemread's default (Glandorf & Schroeder, 2021) -- independent of ours
  NEAREST   nearest line centre, no drift correction -- a naive baseline
  PROVIDED  our drift-corrected line numbers -- isolates word/sentence mapping and
            measure definitions from line assignment
  MATCHED   as PROVIDED, plus our off-text rule (chains > 0.5 line from any line)
            and our landing rule (fixations before reading starts count only toward
            total time) -- isolates the measure code itself

pyemread's own validity rules (merge <=50 ms fixations, drop last fixation) are
switched off so both pipelines see exactly the same fixations.

Run from the project root (Python >= 3.9 with pyemread installed):
    Rscript analysis/pyemread_check/make_regions.R
    python analysis/pyemread_check/pyemread_check.py
Outputs go to analysis/pyemread_check/output/. Nothing in data/ is written.
"""
import logging
import warnings
from pathlib import Path

import numpy as np
import pandas as pd
from pyemread import cal, ext, ext_generic

logging.disable(logging.WARNING)
warnings.filterwarnings("ignore")

ROOT = Path(__file__).resolve().parents[2]
HERE = ROOT / "analysis" / "pyemread_check"
REG_DIR = HERE / "regions"
OUT = HERE / "output"
OUT.mkdir(exist_ok=True)
W, H = 1920, 1080
EDGE_TOL_CHARS = 3  # edge_tolerance_chars in derive_et_measures.R
METHODS = ["SLICE", "NEAREST", "PROVIDED", "MATCHED"]

# ---- inputs ---------------------------------------------------------------------
regions = ext.load_regions(str(REG_DIR), [f"page{p}.region.csv" for p in range(1, 5)])
fix = pd.read_csv(ROOT / "data/derived/fixations.tsv", sep="\t")
ours = pd.read_csv(ROOT / "data/derived/et_measures.tsv", sep="\t")

fix = fix.sort_values(["recording", "page", "event_index"]).reset_index(drop=True)
fix["start"] = fix.groupby(["recording", "page"])["duration"].cumsum() - fix["duration"]
fix["x_px"] = fix["x"] * W
fix["y_px"] = fix["y_recorded"] * H
fix["trial_type"] = "page" + fix["page"].astype(str)


def edge_pad(reg):
    """add_char_sp that reproduces our 3-character edge tolerance.

    Our word boxes already extend half a character beyond the letters, and
    pyemread estimates the character width from the first word's box
    ((length + 1) characters wide), so convert accordingly."""
    n0 = reg["length"].iloc[0]
    return (EDGE_TOL_CHARS - 0.5) * n0 / (n0 + 1)


def run(method):
    """pyemread line + word assignment for every recording x page."""
    out = []
    for (rec, page), d in fix.groupby(["recording", "page"], sort=False):
        fx = ext_generic.read_fixations(
            d, column_map={"start": "start", "duration": "duration",
                           "x": "x_px", "y": "y_px", "trial_type": "trial_type"},
            subj=rec)
        fx["trial_id"] = page
        if method == "PROVIDED":
            fx["line_no"] = d["line"].to_numpy(float)
        if method == "MATCHED":
            fx["line_no"] = np.where(d["sentence_corrected"].notna(), d["line"], np.nan)
        reg = regions[f"page{page}"]
        _, _, f, _, _ = ext.classify_fixations(
            pd.DataFrame(columns=ext.SAC_COLUMNS), fx, regions,
            "PROVIDED" if method == "MATCHED" else method,
            add_char_sp=edge_pad(reg), check=False)
        w2s = dict(zip(reg["WordID"].astype(float), reg["sentence_id"]))
        f["sentence"] = f["region_no"].map(w2s)
        f["recording"], f["page"] = rec, page
        f["event_index"] = d["event_index"].to_numpy()
        # sentence measures (pyemread definitions) for this page
        sm = cal.compute_sentence_measures(f.assign(valid="yes"), reg)
        if method == "MATCHED":
            # pass-based measures from reading fixations only; total time from all
            rd = f.assign(valid=np.where(d["reading"].to_numpy(), "yes", "no"))
            sm_r = cal.compute_sentence_measures(rd, reg)
            sm = sm_r.drop(columns=["tfurt", "tfcount"]).assign(
                tfurt=sm["tfurt"], tfcount=sm["tfcount"])
        sm["recording"], sm["page"] = rec, page
        out.append((f[["recording", "page", "event_index", "line_no", "sentence"]], sm))
    fx_all = pd.concat([o[0] for o in out], ignore_index=True)
    sm_all = pd.concat([o[1] for o in out], ignore_index=True)
    return fx_all, sm_all


lines_out, rows = [], []
for m in METHODS:
    print(f"Running pyemread ({m}) ...", flush=True)
    f, sm = run(m)
    f.to_csv(OUT / f"fixations_{m}.tsv", sep="\t", index=False)
    sm.to_csv(OUT / f"sentence_measures_{m}.tsv", sep="\t", index=False)

    # ---- 1. fixation-level agreement --------------------------------------------
    j = fix.merge(f, on=["recording", "page", "event_index"])
    on_text = j["sentence_corrected"].notna() | j["sentence"].notna()
    lines_out.append({
        "method": m,
        "line_agree_all": np.mean(j["line"] == j["line_no"]),
        "line_agree_on_text": np.mean((j["line"] == j["line_no"])[j["sentence_corrected"].notna()]),
        "sentence_agree_on_text": np.mean(
            (j["sentence_corrected"].fillna(-1) == j["sentence"].fillna(-1))[on_text]),
        "ours_on_text": j["sentence_corrected"].notna().mean(),
        "pyemread_on_text": j["sentence"].notna().mean(),
    })

    # ---- 2. sentence-level measures --------------------------------------------
    k = ours.merge(sm.rename(columns={"sentence_id": "sentence_index"}),
                   on=["recording", "page", "sentence_index"], how="left")
    k["tfurt"] = k["tfurt"].fillna(0)
    pairs = [("total_duration", "tfurt", "total time (same definition)"),
             ("first_pass_duration", "fpurt", "first-pass duration"),
             ("selective_regression_path", "rpurt", "sel. reg. path vs reg. path (rpurt)"),
             ("rereading_duration", "spurt", "re-reading vs spurt")]
    for a, b, lab in pairs:
        ok = k[a].notna() & k[b].notna()
        x, y = k.loc[ok, a], k.loc[ok, b]
        rows.append({"method": m, "ours": a, "pyemread": b, "label": lab,
                     "n_both": int(ok.sum()),
                     "n_only_ours": int((k[a].notna() & k[b].isna()).sum()),
                     "n_only_pyemread": int((k[a].isna() & k[b].notna()).sum()),
                     "r": np.corrcoef(x, y)[0, 1] if ok.sum() > 2 else np.nan,
                     "exact_match": np.mean(np.isclose(x, y)),
                     "mean_diff_ms": (y - x).mean(),
                     "median_abs_diff_ms": (y - x).abs().median()})
    # skipping on first pass
    rows.append({"method": m, "ours": "first-pass skip", "pyemread": "fpurt NA",
                 "label": "skipped on first pass (agreement)",
                 "n_both": len(k),
                 "exact_match": np.mean(k["first_pass_duration"].isna() == k["fpurt"].isna())})

agree = pd.DataFrame(lines_out)
meas = pd.DataFrame(rows)
agree.to_csv(OUT / "fixation_agreement.tsv", sep="\t", index=False)
meas.to_csv(OUT / "measure_agreement.tsv", sep="\t", index=False)

pd.set_option("display.width", 200, "display.max_columns", 20)
print("\n== Fixation-level agreement with derive_et_measures.R ==")
print(agree.round(3).to_string(index=False))
print("\n== Sentence-level measures: ours vs pyemread ==")
print(meas.drop(columns=["ours", "pyemread"]).round(3).to_string(index=False))

# ---- 3. MATCHED: are the remaining differences only boundary fixations? -------------
f = pd.read_csv(OUT / "fixations_MATCHED.tsv", sep="\t")
j = fix.merge(f, on=["recording", "page", "event_index"])
diff = j["sentence_corrected"].fillna(-1) != j["sentence"].fillna(-1)
bad = j[diff]
print(f"\n== MATCHED: {len(bad)} fixations ({diff.mean():.2%}) get a different sentence; "
      f"{(abs(bad['sentence_corrected'] - bad['sentence']) == 1).mean():.0%} of them are "
      "neighbouring sentences (fixation on the space between two sentences: we give the "
      "space to the earlier sentence, pyemread's word boxes split it in half)")
dirty = set(map(tuple, bad[["recording", "page"]].drop_duplicates().to_numpy()))
sm = pd.read_csv(OUT / "sentence_measures_MATCHED.tsv", sep="\t")
k = ours.merge(sm.rename(columns={"sentence_id": "sentence_index"}),
               on=["recording", "page", "sentence_index"], how="left")
k["tfurt"] = k["tfurt"].fillna(0)
clean = ~pd.Series([(r, p) in dirty for r, p in zip(k["recording"], k["page"])])
kc = k[clean.to_numpy()]
print(f"On the {kc[['recording', 'page']].drop_duplicates().shape[0]} pages without such a "
      "fixation:")
for a, b in [("total_duration", "tfurt"), ("first_pass_duration", "fpurt")]:
    ok = kc[a].notna() & kc[b].notna()
    print(f"  {a} vs {b}: exact match {np.isclose(kc.loc[ok, a], kc.loc[ok, b]).mean():.2%}; "
          f"same NA (skipped) pattern {(kc[a].isna() == kc[b].isna()).mean():.2%}")
ok = kc["selective_regression_path"].notna() & np.isclose(kc["fpurt"], kc["rpurt"])
print("  selective_regression_path vs rpurt when the first pass did not regress: exact match "
      f"{np.isclose(kc.loc[ok, 'selective_regression_path'], kc.loc[ok, 'rpurt']).mean():.2%}")
