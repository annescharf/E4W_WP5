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
###     YEAR      land-cover year for 03, the checks and the figures (default 2020).
###               NOT the outbreak date - that is `date` in the site's entry.
###     --layers  also build the starting cells with 03 (and run the check
###               scripts). Needed ONCE per site; without it the run starts at
###               04 and reuses the layers 03 has already written.
###     --from NN start at step NN (03, c1, c2, c3, 04, 05, 06, 07, 08, 09, 10,
###               11, 12, 13), e.g. --from 07. Starting at 03 or a check turns
###               --layers on by itself: asking to start there and then not
###               running it would be a silent no-op.
###     --weights=LIST which community weightings to run, comma separated
###               (default step1,ap - the two the comparison needs). 09 and
###               everything after it is run once per weighting, and 13
###               compares them at the end. The per-species surfaces of 07 are
###               shared, so a second weighting costs nothing before 09.
###     --date=YYYY-MM-DD  run for another outbreak date than the site's own; it
###               changes the suitability month and the run folder (00_settings.R)
###     --run=ID  continue an existing run folder instead of starting one, e.g.
###               after a step failed. Without it, a call that runs 05 or 07
###               starts ONE new folder and every step of this call writes into
###               it; a call that only reads (e.g. --from 11) joins the newest
###               run with the same settings. The folder is
###               spillover/results/kernels/{site}/runs/{YYYY-MM-DD_HHMM}_{hash}/
###               and runs_index.csv beside it lists what is on disk.
###
###   Examples (from the project folder E4W/):
###     # first run of a site: build the starting cells (03 + checks), then 04-13
###     spillover/scripts/run_site.sh Donana 2020 --layers
###     # layers already built: run the model only (04-13), land-cover year 2020
###     spillover/scripts/run_site.sh Donana
###     # restart part way, e.g. after 07 failed or its settings changed
###     spillover/scripts/run_site.sh Donana 2020 --from 07
###     # rebuild only the layers and checks onwards (turns --layers on)
###     spillover/scripts/run_site.sh Donana 2020 --from 03
###     # another outbreak date than the site's own (2025-07-15 for Donana)
###     spillover/scripts/run_site.sh Donana 2020 --date=2025-08-01
###     # combined: other date, from the community onwards
###     spillover/scripts/run_site.sh Donana 2020 --from 09 --date=2025-08-01
###     # model already run: rebuild the community onwards for one weighting
###     spillover/scripts/run_site.sh Donana 2020 --from 08 --weights=ap
###     # show this help
###     spillover/scripts/run_site.sh
###   Sites are the entries of `sites` in 00_settings.R: now only Donana; SITE2,
###   SITE3 and SITE4 are placeholders until their Ramsar ids are filled in.
###
###   Not included, because none of them is per-site - run them by hand:
###     01        the epidemiology table, from the estimated WNV infection
###               parameters; once for all sites, and again only when the
###               outbreak MONTH changes (it sets has_hsm_month)
###     02        the PROBA and GHSL downloads; once for all sites, before 03
###     check_4   the wet-source comparison; needs 03 run once per --wet= source
###     check_5   kernel cases and assertions; per kernel set, not per site
###     check_6   the roost-chain check; per kernel set, not per site
###     reserve/  the parked Copernicus scripts and the retired simulated
###               epidemiology table of before 2026-12-22
###
###   04 is also region-independent (it reads spillover/data/kernels and writes to a
###   step_hash folder, not a site folder), but it is cheap and is left in the
###   chain so a site can be run from one command; a second site re-runs it for
###   nothing.
###
###   Logs go to spillover/local/logs/{site}_{step}_{date}.log, because a run of
###   the full species set prints more than a terminal keeps.
###
###   Timings: every step's start, end, duration and exit status are recorded,
###   to know how long the next run will take. At the end of a run (also a
###   failed one) the table of that run is printed with a total and written to
###   spillover/local/logs/{site}_timings_{run_id}.tsv; every row is also
###   appended to spillover/local/logs/timings.tsv, which keeps all runs.
###   run_id is the start time of the run (YYYYmmdd_HHMMSS). The number of
###   species is not in it (the shell cannot see it): read it from the run's
###   run_settings.csv (n_species, species_subset) before comparing two runs.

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
WEIGHTS="step1,ap"

while [ $# -gt 0 ]; do
  case "$1" in
    --layers) LAYERS=1; shift ;;
    --from)   FROM="$2"; shift 2 ;;
    --from=*) FROM="${1#--from=}"; shift ;;
    --date)   DATE="--date=$2"; shift 2 ;;
    --date=*) DATE="$1"; shift ;;
    --weights)   WEIGHTS="$2"; shift 2 ;;
    --weights=*) WEIGHTS="${1#--weights=}"; shift ;;
    # Only a bare four-digit year is accepted here. The catch-all used to assign
    # ANY unrecognised word to YEAR, so a typo like `--layer` became the year,
    # arrived in R as as.integer("--layer") = NA, and the run carried on.
    [0-9][0-9][0-9][0-9]) YEAR="$1"; shift ;;
    *)        echo "unknown argument: $1" >&2
              echo "usage: run_site.sh SITE [YEAR] [--layers] [--from STEP] [--date=YYYY-MM-DD] [--weights=LIST]" >&2
              exit 2 ;;
  esac
done

# default start: the layer step when --layers was given, otherwise the model
[ -n "$FROM" ] || { if [ "$LAYERS" -eq 1 ]; then FROM="03"; else FROM="04"; fi; }

# 03 and the checks only run with --layers, so `--from 03` on its own used to
# start at 04 instead - the driver did something other than what was asked and
# said nothing. Asking to start there is taken as asking for them.
case "$FROM" in
  03|c1|c2|c3)
    if [ "$LAYERS" -eq 0 ]; then
      LAYERS=1
      echo "note: --from $FROM turns --layers on (03 and the checks run only with it)"
    fi ;;
esac

cd "$(dirname "$0")/../.."                   # project folder (E4W)
LOGDIR="spillover/local/logs"
mkdir -p "$LOGDIR"
STAMP=$(date +%Y%m%d)

# --- timing table (added 2026-12-21) -----------------------------------------
# One row per step: how long it took and whether it failed. The run's own table
# is printed and written at exit (trap below), so a failed run still shows how
# far it got and how long that took; timings.tsv collects the rows of all runs.
RUN_ID=$(date +%Y%m%d_%H%M%S)
# ONE DRIVER CALL = ONE RUN FOLDER. Every R step below joins the same folder
# because they all see this variable; without it each step would resolve its own
# (07 would start a new one, 09-13 would join the newest). The id is the name of
# the folder under spillover/results/kernels/{site}/runs/ and is built the same
# way 00_settings.R builds it: start time + the settings hash, which the first
# step appends by itself. See "ONE RUN = ONE FOLDER" in 00_settings.R.
# --run=ID on the driver continues an existing folder instead of starting one.
for a in "$@"; do case "$a" in --run=*) E4W_RUN_ID="${a#--run=}" ;; esac; done
# Does this call run a step that CREATES a run (05 or 07)? If it starts later -
# e.g. --from 11, which only summarises - there is no new run to name, and the
# steps join the newest matching one by themselves. Inventing an id here would
# make an empty folder and then fail, which is what --from 11 did at first.
case " ${FROM} " in
  " 03 "|" c1 "|" c2 "|" c3 "|" 04 "|" 05 "|" 06 "|" 07 ") STARTS_RUN=1 ;;
  *) STARTS_RUN=0 ;;
esac
if [ -z "${E4W_RUN_ID:-}" ] && [ "$STARTS_RUN" -eq 1 ]; then
  # Ask R for the name, so the folder carries the SETTINGS HASH of this very run
  # and not just the time: {YYYY-MM-DD_HHMM}_{run_hash}. One extra R start, ~2 s.
  E4W_RUN_ID=$(Rscript -e 'run_role <- "none"; suppressMessages(source(file.path("spillover","scripts","00_settings.R"))); cat(paste0(format(Sys.time(), "%Y-%m-%d_%H%M"), "_", run_hash))' \
               "$YEAR" "--site=$SITE" ${DATE:+"$DATE"} 2>/dev/null) || E4W_RUN_ID=""
  [ -n "$E4W_RUN_ID" ] || E4W_RUN_ID="$(date +%Y-%m-%d_%H%M)_${SITE}"
fi
export E4W_RUN_ID
if [ -n "${E4W_RUN_ID:-}" ]; then
  echo "run folder: spillover/results/kernels/$SITE/runs/$E4W_RUN_ID"
else
  echo "no new run folder: --from $FROM only reads, so each step joins the newest matching run"
fi
TIMINGS="$LOGDIR/timings.tsv"
RUN_TIMINGS="$LOGDIR/${SITE}_timings_${RUN_ID}.tsv"
TIMING_HEADER=$'run_id\tsite\toutbreak_date\tyear\tweights\tstep\tscript\tweighting\tstart\tend\tseconds\telapsed\tstatus'
[ -f "$TIMINGS" ] || echo "$TIMING_HEADER" >"$TIMINGS"
echo "$TIMING_HEADER" >"$RUN_TIMINGS"
OUTBREAK="${DATE#--date=}"; OUTBREAK="${OUTBREAK:-site default}"

hms () { printf '%d:%02d:%02d' $(( $1 / 3600 )) $(( $1 % 3600 / 60 )) $(( $1 % 60 )); }

print_timings () {                            # the table of THIS run, with a total
  # no step ran (e.g. an unknown --from): drop the header-only file
  [ "$(wc -l <"$RUN_TIMINGS")" -gt 1 ] || { rm -f "$RUN_TIMINGS"; return 0; }
  local total
  total=$(awk -F'\t' 'NR > 1 { s += $11 } END { print s + 0 }' "$RUN_TIMINGS")
  echo
  echo "timings of run $RUN_ID (also in $RUN_TIMINGS and $TIMINGS):"
  { cut -f 6-8,11-13 "$RUN_TIMINGS"
    printf 'total\t\t\t%s\t%s\t\n' "$total" "$(hms "$total")"
  } | column -t -s $'\t'
}
trap print_timings EXIT

run () {                                      # run <step-id> <script> [year] [extra arg]
  local step="$1" script="$2" year="${3:-}" extra="${4:-}"
  local log="$LOGDIR/${SITE}_${step}_${STAMP}.log"
  local t0 t1 start status=0 row
  echo "--- $step  ($script)  -> $log"
  t0=$(date +%s); start=$(date '+%F %T')
  # `|| status=$?` keeps set -e from stopping the driver before the failed
  # step's row is written; it stops below instead, with the same exit status.
  if [ -n "$year" ]; then
    Rscript "spillover/scripts/$script" "$year" "--site=$SITE" ${DATE:+"$DATE"} ${extra:+"$extra"} >"$log" 2>&1 || status=$?
  else
    Rscript "spillover/scripts/$script" "--site=$SITE" ${DATE:+"$DATE"} ${extra:+"$extra"} >"$log" 2>&1 || status=$?
  fi
  t1=$(date +%s)
  row=$(printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s' \
        "$RUN_ID" "$SITE" "$OUTBREAK" "$YEAR" "$WEIGHTS" "$step" "$script" \
        "${extra#--weights=}" "$start" "$(date -d "@$t1" '+%F %T')" \
        "$(( t1 - t0 ))" "$(hms $(( t1 - t0 )))" \
        "$([ "$status" -eq 0 ] && echo ok || echo "failed ($status)")")
  echo "$row" >>"$RUN_TIMINGS"
  echo "$row" >>"$TIMINGS"
  tail -n 3 "$log"
  if [ "$status" -ne 0 ]; then
    echo "step $step failed (exit $status) after $(hms $(( t1 - t0 ))); see $log" >&2
    exit "$status"
  fi
}

# The community and everything after it is run once per weighting (08 writes
# the weights for all of them in one go, so it is outside the loop). The log and
# the output files carry the weighting, so two weightings cannot overwrite each
# other.
run_per_weighting () {                        # run_per_weighting <step-id> <script> <year>
  local step="$1" script="$2" year="$3" w
  for w in ${WEIGHTS//,/ }; do
    run "${step}_${w}" "$script" "$year" "--weights=$w"
  done
}

# steps in order; `after` is the first step to run. c1-c3 are checks, not
# pipeline steps: they only run with --layers, and nothing downstream reads them.
order="03 c1 c2 c3 04 05 06 07 08 09 10 11 12 13"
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
    03|c1|c2|c3) [ "$LAYERS" -eq 1 ] || continue ;;
  esac
  [ "$started" -eq 1 ] || continue           # and only from FROM onwards
  case "$step" in
    03)  run 03  03_ramsar_wetlands.R "$YEAR" ;;
    c1)  run c1  check_1_built_patches.R "$YEAR" ;;
    c2)  run c2  check_2_plot_layers.R "$YEAR" ;;
    c3)  run c3  check_3_patch_summary.R "$YEAR" ;;
    04)  run 04  04_kernel_step_stats.R ;;
    05)  run 05  05_kernel_day1_surface.R "$YEAR" ;;
    06)  run 06  06_validate_convolution.R "$YEAR" ;;
    07)  run 07  07_species_days.R "$YEAR" ;;
    08)  run 08  08_species_weights.R "$YEAR" ;;
    09)  run_per_weighting 09 09_community_surface.R "$YEAR" ;;
    10)  run_per_weighting 10 10_urban_arrival.R "$YEAR" ;;
    11)  run_per_weighting 11 11_run_summary.R "$YEAR" ;;
    12)  run_per_weighting 12 12_result_figures.R "$YEAR" ;;
    13)  run 13  13_compare_weighting.R "$YEAR" ;;
  esac
done

echo
echo "site $SITE done; logs in $LOGDIR"
