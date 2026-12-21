#!/usr/bin/env bash
### E4Warning
### Spillover
### Run the whole chain for ONE site
### Authors: Anne K Scharf
###
### Summary:
###   The report covers four sites, not all of Europe. Each is one entry in
###   `sites` in 00_settings.R and is selected with --site=NAME, which every
###   script understands. This driver runs them in order for one site so a site
###   is one command instead of ten.
###
###   Usage, from the project folder (E4W):
###     spillover/scripts/run_site.sh Donana [YEAR] [--from NN] [--layers] [--date=D]
###
###     YEAR      land-cover year for 02, the checks and the figures (default 2020).
###               NOT the outbreak date - that is `date` in the site's entry.
###     --layers  also build the starting cells with 02 (and run the check
###               scripts). Needed ONCE per site; without it the run starts at
###               04 and reuses the layers 02 has already written.
###     --from NN start at step NN (02, c1, c2, c3, 04, 05, 06, 07, 08, 09, 10,
###               11), e.g. --from 07. Starting at 02 or a check turns --layers
###               on by itself: asking to start there and then not running it
###               would be a silent no-op.
###     --date=YYYY-MM-DD  run for another outbreak date than the site's own; it
###               changes the suitability month and the run folder (00_settings.R)
###
###   Examples (from the project folder E4W/):
###     # first run of a site: build the starting cells (02 + checks), then 04-11
###     spillover/scripts/run_site.sh Donana 2020 --layers
###     # layers already built: run the model only (04-11), land-cover year 2020
###     spillover/scripts/run_site.sh Donana
###     # restart part way, e.g. after 07 failed or its settings changed
###     spillover/scripts/run_site.sh Donana 2020 --from 07
###     # rebuild only the layers and checks onwards (turns --layers on)
###     spillover/scripts/run_site.sh Donana 2020 --from 02
###     # another outbreak date than the site's own (2025-07-15 for Donana)
###     spillover/scripts/run_site.sh Donana 2020 --date=2025-08-01
###     # combined: other date, from step 08 onwards
###     spillover/scripts/run_site.sh Donana 2020 --from 08 --date=2025-08-01
###     # show this help
###     spillover/scripts/run_site.sh
###   Sites are the entries of `sites` in 00_settings.R: now only Donana; SITE2,
###   SITE3 and SITE4 are placeholders until their Ramsar ids are filled in.
###
###   Not included, because none of them is per-site - run them by hand:
###     01        the simulated epidemiology table; once for all sites, and again
###               only when the outbreak MONTH changes (it sets has_hsm_month)
###     03        the GHSL download; once for all sites
###     check_4   the wet-source comparison; needs 02 run once per --wet= source
###     check_5   kernel cases and assertions; per kernel set, not per site
###     check_6   the roost-chain check; per kernel set, not per site
###     reserve/  the parked Copernicus scripts
###
###   04 is also region-independent (it reads spillover/data/raw/kernels and writes to a
###   step_hash folder, not a site folder), but it is cheap and is left in the
###   chain so a site can be run from one command; a second site re-runs it for
###   nothing.
###
###   Logs go to spillover/local/logs/{site}_{step}_{date}.log, because a run of
###   the full species set prints more than a terminal keeps.

set -euo pipefail

usage () {                                    # the whole ### header, however long
  # This used to be `sed -n '7,25p'`, a fixed line range, which cut the text off
  # mid-sentence as soon as the header grew. Printed by content instead, so
  # editing the header can no longer truncate the usage message.
  awk 'NR >= 7 && /^###/ { sub(/^### ?/, ""); print }' "$0"
}

if [ $# -lt 1 ]; then
  usage
  exit 1
fi

SITE="$1"; shift
YEAR=2020
LAYERS=0
FROM=""
DATE=""

while [ $# -gt 0 ]; do
  case "$1" in
    --layers) LAYERS=1; shift ;;
    --from)   FROM="$2"; shift 2 ;;
    --from=*) FROM="${1#--from=}"; shift ;;
    --date)   DATE="--date=$2"; shift 2 ;;
    --date=*) DATE="$1"; shift ;;
    # Only a bare four-digit year is accepted here. The catch-all used to assign
    # ANY unrecognised word to YEAR, so a typo like `--layer` became the year,
    # arrived in R as as.integer("--layer") = NA, and the run carried on.
    [0-9][0-9][0-9][0-9]) YEAR="$1"; shift ;;
    *)        echo "unknown argument: $1" >&2
              echo "usage: run_site.sh SITE [YEAR] [--layers] [--from STEP] [--date=YYYY-MM-DD]" >&2
              exit 2 ;;
  esac
done

# default start: the layer step when --layers was given, otherwise the model
[ -n "$FROM" ] || { if [ "$LAYERS" -eq 1 ]; then FROM="02"; else FROM="04"; fi; }

# 02 and the checks only run with --layers, so `--from 02` on its own used to
# start at 04 instead - the driver did something other than what was asked and
# said nothing. Asking to start there is taken as asking for them.
case "$FROM" in
  02|c1|c2|c3)
    if [ "$LAYERS" -eq 0 ]; then
      LAYERS=1
      echo "note: --from $FROM turns --layers on (02 and the checks run only with it)"
    fi ;;
esac

cd "$(dirname "$0")/../.."                   # project folder (E4W)
LOGDIR="spillover/local/logs"
mkdir -p "$LOGDIR"
STAMP=$(date +%Y%m%d)

run () {                                      # run <step-id> <script> [year]
  local step="$1" script="$2" year="${3:-}"
  local log="$LOGDIR/${SITE}_${step}_${STAMP}.log"
  echo "--- $step  ($script)  -> $log"
  if [ -n "$year" ]; then
    Rscript "spillover/scripts/$script" "$year" "--site=$SITE" ${DATE:+"$DATE"} >"$log" 2>&1
  else
    Rscript "spillover/scripts/$script" "--site=$SITE" ${DATE:+"$DATE"} >"$log" 2>&1
  fi
  tail -n 3 "$log"
}

# steps in order; `after` is the first step to run. c1-c3 are checks, not
# pipeline steps: they only run with --layers, and nothing downstream reads them.
order="02 c1 c2 c3 04 05 06 07 08 09 10 11"
# An unknown --from used to match no step, so `started` stayed 0, every step was
# skipped and the driver printed "site done" and exited 0 having run nothing.
case " $order " in
  *" $FROM "*) ;;
  *) echo "--from: unknown step '$FROM' - one of: $order" >&2; exit 2 ;;
esac
started=0
for step in $order; do
  [ "$step" = "$FROM" ] && started=1
  case "$step" in                            # layers and checks only on request
    02|c1|c2|c3) [ "$LAYERS" -eq 1 ] || continue ;;
  esac
  [ "$started" -eq 1 ] || continue           # and only from FROM onwards
  case "$step" in
    02)  run 02  02_ramsar_wetlands.R "$YEAR" ;;
    c1)  run c1  check_1_built_patches.R "$YEAR" ;;
    c2)  run c2  check_2_plot_layers.R "$YEAR" ;;
    c3)  run c3  check_3_patch_summary.R "$YEAR" ;;
    04)  run 04  04_kernel_step_stats.R ;;
    05)  run 05  05_kernel_day1_surface.R "$YEAR" ;;
    06)  run 06  06_validate_convolution.R "$YEAR" ;;
    07)  run 07  07_species_days.R "$YEAR" ;;
    08)  run 08  08_community_surface.R "$YEAR" ;;
    09)  run 09  09_urban_arrival.R "$YEAR" ;;
    10)  run 10  10_run_summary.R "$YEAR" ;;
    11)  run 11  11_result_figures.R "$YEAR" ;;
  esac
done

echo
echo "site $SITE done; logs in $LOGDIR"
