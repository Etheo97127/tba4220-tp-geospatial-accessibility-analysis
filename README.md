# Whose 15-Minute City?

**Neighbourhood types and walkable access to everyday services in Singapore.**
TBA4220 Geospatial Analysis (NUS, AY2026/27 Sem 1), Group 3 Metropolitans.

For each of Singapore's 332 subzones we build an access score from six service
categories (OpenStreetMap, weighted by Household Expenditure Survey 2023 spending
shares), then ask three questions that build toward a neighbourhood typology.
Proposal: [`docs/proposal/proposal_submitted.docx`](docs/proposal/proposal_submitted.docx).

## Workstreams

| Stage | Owner | Question | Code | Plan |
|---|---|---|---|---|
| Score + coverage check | Qu Haotian | Build the access score; how uniformly does OSM cover preschools vs ECDA? | `R/01_prep/`, `R/02_coverage/`, `R/03_score/` | [score](docs/plans/score.md), [coverage](docs/plans/coverage_check.md) |
| Q1 | Hew Xing Yi | How is each category structured in space? (Moran's I per category) | `R/04_q1_spatial/` | [q1](docs/plans/q1_spatial.md) |
| Q2 | Zachary Chng Yao Wei | What explains access, and how much is just density? (OLS / spatial lag) | `R/05_q2_regression/` | [q2](docs/plans/q2_regression.md) |
| Q3 | Coltrane Yao Zhiming | What kinds of neighbourhood exist? (k-means, block bootstrap) | `R/06_q3_typology/` | [q3](docs/plans/q3_typology.md) |

**Bonus track (outside the project).** How far do people really walk compared with the
1 km straight line? Answered after the project, with GenAI assistance, on branch
`claude/score-a6-calibration-3fcbb3`. It is never merged into `master`; the project keeps
straight-line distance and the report lists it as a known caveat.

```
prep ──> coverage
  └────> score ──> Q1 ──> Q2 ──> Q3
                    └─────────────^   (Q1 blocks + Q2's density call feed Q3)
```

## Hand-off files

Each stage reads only from `data/output/processed/` (and the hand-built lookups in
`data/input/external/`) and writes its own outputs there. The one exception: coverage and
score also read prep's layers in `data/output/interim/` (subzones, OSM POIs, reference lists,
buildings); `run_all.R` runs prep first when they are missing. Join key is always `subzone_c`;
CRS is EPSG:3414. Column contracts are in each plan; H1–H8 are the hand-off IDs in
`docs/archive/team_plan.html` (the original schedule, archived). Decisions behind them are in `docs/consideration.md`.

| File (under `data/`) | ID | Written by | Read by |
|---|---|---|---|
| `input/external/town_maturity.csv` | H1 | Q3 (D1) | coverage, Q3 |
| `input/external/osm_crosswalk.csv` | | score (A3) | anyone auditing the categories |
| `input/external/coverage_validation_verdicts.csv` | | coverage (checked sample) | coverage, report |
| `output/processed/census2020_subzone.csv` | | prep | score, Q1, Q2, Q3, report |
| `output/processed/hes_weights.csv` | | prep | score |
| `output/processed/rail_stations.rds` | | prep | Q2 (distance to rail) |
| `input/external/rail_not_open.csv` | | prep | station opening status at the OSM snapshot; `not_open` rows are dropped |
| `output/processed/osm_contributors.csv` | | prep | Q2 (mapping-effort control) |
| `output/processed/residential_set.csv` | H2 | Q2 (C1) | all |
| `output/processed/subzone_quality_flag.csv` | | coverage | report (data and Q1 sections) |
| `output/processed/score_subzone.rds` | H4, H5 | score | Q1, Q2, Q3 |
| `output/processed/score_centres.rds` | | score (A4) | Q2 (distance to rail) |
| `output/processed/subzone_covariates.rds` | | Q2 (C2) | Q2 |
| `output/processed/q1_neighbours.rds`, `q1_blocks.csv` | H3 | Q1 | Q2, Q3 |
| `output/processed/q1_lisa.csv` | | Q1 | Q1 memo, report |
| `output/processed/q1_outliers.csv` | H6 | Q1 | Q3 (stops if it lists any subzone) |
| `output/processed/q2_adjusted_scores.csv` | H7 | Q2 | Q3 (always read; used only if Q2 calls for adjusted scores) |
| `output/processed/q3_clusters.csv` | H8 | Q3 | Q3 (tests, profiles) |

The rest of H6 (the Q1 memo) and of H7 (density share, raw-or-adjusted call) are
`data/output/tables/q1_memo.csv` and `data/output/tables/q2_density_share.csv`. H7's
residual file, `q2_residuals.csv`, fed only Q3's H₀(b), which was switched off on
2026-11-15 (it rejects by construction); its code is kept as comments marked
`[H0(b) off]`.

H2 `residential_set.csv` must hold all 332 subzones with `subzone_c` and a
`residential` column of `TRUE`/`FALSE` (0/1 is coerced; anything else stops the
score). Extra columns such as `pop` are fine.

## Layout

```
R/
  00_setup.R            shared paths, CRS, seed, helpers (sourced by every script)
  run_all.R             whole pipeline; `Rscript R/run_all.R q2 q3` runs selected stages
  01_prep/              subzone frame, reference lists, OSM, census, buildings
                        (00_fetch_*.R download raw data; run by hand, not by run_all)
  02_coverage/          OSM vs ECDA record linkage + uniformity tests
  03_score/  04_q1_spatial/  05_q2_regression/  06_q3_typology/
data/
  input/                read by the pipeline, never written by it        (committed)
    raw/sg/             downloads, byte-exact (md5 in docs/data_log.md)
    external/           hand-built lookups, e.g. town_maturity, rail_not_open
  output/               written by the scripts, never hand-edited, prefixed by stage
    interim/            intermediate objects                             (ignored, regenerated)
    processed/          hand-off tables between stages                   (committed)
    tables/  figures/   report tables and figures                        (committed)
report/                 report.Rmd and references.bib; built outputs (report.docx, the slide deck) land here
  sections/             one child .Rmd per report section (Introduction ... Reproducing the results)
  scripts/              render.R, the results loaders the sections read, and the slide builder
docs/                   proposal, consideration (brief + decisions), course knowledge, data log
  plans/                one working plan per workstream
  archive/              team_plan.html, the original schedule (not kept current)
```

## Getting started

1. Clone, then open `tba4220-tp-sg-geospatial-accessibility-analysis.Rproj` in RStudio
   (the working directory must be the repo root).
2. Install packages (R 4.6; tested on 4.6.1):
   `install.packages(c("sf", "dplyr", "tidyr", "stringr", "readr", "jsonlite", "ggplot2", "scales", "stringdist", "clue", "binom", "pwr", "spatstat", "spdep", "spatialreg", "cluster", "rmarkdown", "knitr"))`.
   These are exactly the packages the scripts load; MASS and tools ship with R.
3. `Rscript R/run_all.R` rebuilds everything under `data/output/`.
4. `Rscript report/scripts/render.R` writes `report/report.docx` (it finds the pandoc bundled with RStudio; or knit `report/report.Rmd` in RStudio).
5. `cd report/scripts && npm install && npm run build` writes `report/group3_project_slides.pptx`
   (Node.js; its numbers are typed from the rendered report, so recheck them after a rerun).

## Rules

- `data/input/raw/` is read-only. Every raw file gets a row in [`docs/data_log.md`](docs/data_log.md): source URL, download date, md5, licence.
- Raw data is committed so everyone works on the same OSM snapshot. Files over ~50 MB (e.g. the Geofabrik `.osm.pbf` for routing) are ignored and fetched by script.
- CRS: EPSG:3414 (SVY21), EPSG:4326 only for I/O.
- Scripts are numbered within their stage and idempotent; run from the repo root.
- Output files are prefixed by stage: `coverage_`, `score_`, `q1_`, `q2_`, `q3_`.
- Seeds are set in `00_setup.R` (`SEED <- 4220`); reset it at the top of any script that samples or permutes.
- Work on a branch per workstream (`score/...`, `q1/...`), open a PR to `master`, and don't edit another stage's folder without telling its owner.
