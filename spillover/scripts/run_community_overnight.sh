#!/usr/bin/env bash
###############################################################################
### The overnight community run: 07 for every site, one site at a time and
### unattended, then 09 measured once, so that the next morning is nothing but
### drawing.
###
### Written 2026-12-28, extended 2026-12-29 (Anne Scharf: "run over night the
### complete code of 7 for all sites without a max tail, and then tomorrow run
### the different plots in 7 and also in 9 without it needing to do any heavy
### calculations" / "I run each site at a time, but do not have to manually
### trigger each of them").
###
### ONE COMMAND, THE SITES IN SEQUENCE. Each site is a SEPARATE Rscript
### process, started only when the previous one has ended. That is deliberate
### and is the whole point of the loop:
###   - a site that fails, or is killed by the machine, does not take the
###     others with it: the loop reports it and starts the next one;
###   - terra's temporary rasters are cleaned when a process exits, so peak
###     temp disk is ONE site's worth, not three;
###   - memory is likewise released between sites.
###
### WHAT IT DOES
###   1. 07 once per site: --max-tail-km=Inf --skip-done and
###      --variants=kernel_hsm_viremia_abund, logged to
###      results/community/logs/. Every site writes its own rows to
###      community_stats.csv, community_contribution.csv and
###      community_species_urban.csv as it finishes (checkpoint_site in 07), so
###      what is finished is safe on disk before the next site starts.
###   2. 09 once, over the sites that succeeded: it MEASURES (day rasters plus
###      the GHSL layers) and caches the town outlines, which is what its own
###      `redraw` needs the next morning.
###
### IT STOPS ITSELF IF THE DISK IS RUNNING OUT. Before each site it checks the
### free space and refuses to start another one below MIN_FREE_GB (default 25).
### The sites already done stay valid and --skip-done will pass over them, so
### freeing space and running the same command again finishes the job.
###
### WHAT IT DELIBERATELY DOES NOT DO
###   - no figures at all: since 2026-12-29 the community figure is its own
###     script, plot_07_community.R, and 07 cannot draw one. Drawing is the
###     next morning's job and nothing here can slow the night down with it
###   - no 06 and no 08: those are the single-species chain, untouched by this
###   - it does not run 02-05. Run those first if the inputs have changed.
###
### Run from the project folder (E4W/):
###   bash spillover/scripts/run_community_overnight.sh
###
### UNATTENDED, SURVIVING A CLOSED TERMINAL (this is the one to use at night):
###   nohup bash spillover/scripts/run_community_overnight.sh \
###         > spillover/results/community/logs/night.out 2>&1 &
###   tail -f spillover/results/community/logs/night.out     # watch it
###   # and to stop it: kill the printed PID
###
### Options:
###   any argument REPLACES the defaults and is passed through to 07:
###     bash spillover/scripts/run_community_overnight.sh \
###          --max-tail-km=800 --variants=kernel_hsm_viremia_abund
###     bash spillover/scripts/run_community_overnight.sh --max-tail-km=Inf
###          # ^ all five variants again, because the argument replaces both
###   the defaults are --max-tail-km=Inf (no cap) and
###   --variants=kernel_hsm_viremia_abund (the only variant that is wanted).
###   Measured 2026-12-29 on a 3-species test site, one variant against five:
###   24 s against 39 s, 0.50 GB against 0.76 GB peak, 24 rasters against 107.
###   MIN_FREE_GB=40 bash spillover/scripts/run_community_overnight.sh
###     raises the free-space floor (default 25 GB).
###
### THE NEXT MORNING, as often as you like, computing nothing:
###   Rscript spillover/scripts/plot_07_community.R
###   Rscript spillover/scripts/09_urban_arrival_community.R redraw
### Add --sites=Donana to either to draw one site.
###
### Before the first uncapped night, read 07's HPC note: uncapped the
### accumulators sit near the full European grid, and the run is bounded by
### time and temp disk. Trying ONE site first still costs nothing:
###   Rscript spillover/scripts/07_community_spread.R --sites=Donana \
###           --max-tail-km=Inf --variants=kernel_hsm_viremia_abund --skip-done
###############################################################################

set -u -o pipefail

cd "$(dirname "$0")/../.." || exit 1          # the project folder, E4W/
if [ ! -d spillover/scripts ]; then
  echo "run this from the project folder (E4W/)" >&2; exit 1
fi

MIN_FREE_GB="${MIN_FREE_GB:-25}"
# THE DEFAULTS OF THE NIGHT RUN: no cap, and the one variant that is wanted
# (2026-12-29, Anne Scharf: "I actually only need to run the
# kernel_hsm_viremia_abund variant. all others are not relevant"). Anything
# given on the command line REPLACES both, so pass them again if you only mean
# to change one.
PASS_THROUGH=("$@")
if [ ${#PASS_THROUGH[@]} -eq 0 ]; then
  PASS_THROUGH=(--max-tail-km=Inf --variants=kernel_hsm_viremia_abund)
fi

LOG_DIR="spillover/results/community/logs"
mkdir -p "$LOG_DIR"
STAMP=$(date +%Y%m%d_%H%M)

free_gb () { df -BG --output=avail . | tail -1 | tr -dc '0-9'; }
hhmm    () { date +%H:%M; }

SITES=$(Rscript -e 'x <- data.table::fread("spillover/results/start_pixels/start_pixels_chosen.csv"); cat(paste(x$site, collapse="\n"))' 2>/dev/null)
if [ -z "$SITES" ]; then
  echo "no start pixels: run 05_start_pixels.R first" >&2; exit 1
fi

echo "=== community run, started $(date '+%Y-%m-%d %H:%M')"
echo "    sites:     $(echo "$SITES" | tr '\n' ' ')  (one at a time, in this order)"
echo "    07 args:   ${PASS_THROUGH[*]} --skip-done"
echo "    logs:      $LOG_DIR"
echo "    disk free: $(free_gb) GB, and it stops below ${MIN_FREE_GB} GB"
echo

OK_SITES=(); FAILED=(); SKIPPED=(); START_ALL=$(date +%s)

while IFS= read -r SITE; do
  [ -z "$SITE" ] && continue

  AVAIL=$(free_gb)
  if [ "$AVAIL" -lt "$MIN_FREE_GB" ]; then
    echo "!!! only ${AVAIL} GB free, below the ${MIN_FREE_GB} GB floor - NOT starting $SITE" >&2
    echo "    free some space and run the same command again: --skip-done will" >&2
    echo "    pass over the sites already done." >&2
    SKIPPED+=("$SITE")
    continue
  fi

  LOG="$LOG_DIR/07_${SITE// /_}_$STAMP.log"
  echo "--- 07 $SITE   start $(hhmm)   ${AVAIL} GB free   -> $LOG"
  T0=$(date +%s)
  if Rscript spillover/scripts/07_community_spread.R \
       "--sites=$SITE" "${PASS_THROUGH[@]}" --skip-done >"$LOG" 2>&1; then
    echo "    done  $(hhmm)  after $((($(date +%s)-T0)/60)) min, $(free_gb) GB free"
    OK_SITES+=("$SITE")
  else
    echo "    FAILED after $((($(date +%s)-T0)/60)) min - see $LOG. The next site still runs." >&2
    tail -5 "$LOG" >&2
    FAILED+=("$SITE")
  fi
done <<< "$SITES"

if [ ${#OK_SITES[@]} -eq 0 ]; then
  echo
  echo "no site finished, so 09 is not run" >&2
  exit 1
fi

JOINED=$(IFS=, ; echo "${OK_SITES[*]}")
LOG="$LOG_DIR/09_$STAMP.log"
echo
echo "--- 09 (measuring, so tomorrow's redraw has tables and cached outlines)"
echo "    sites: $JOINED   start $(hhmm)   -> $LOG"
if Rscript spillover/scripts/09_urban_arrival_community.R "--sites=$JOINED" >"$LOG" 2>&1; then
  echo "    done  $(hhmm)"
else
  echo "    09 FAILED - see $LOG. 07's output is safe; 09 can be re-run on its own." >&2
  tail -5 "$LOG" >&2
fi

echo
echo "=== finished $(date '+%Y-%m-%d %H:%M'), $((($(date +%s)-START_ALL)/60)) min in all"
echo "    computed:        ${OK_SITES[*]:-none}"
[ ${#FAILED[@]}  -gt 0 ] && echo "    FAILED:          ${FAILED[*]}"
[ ${#SKIPPED[@]} -gt 0 ] && echo "    not started (disk): ${SKIPPED[*]}"
echo "    disk free:       $(free_gb) GB"
echo
echo "    tomorrow, computing nothing:"
echo "      Rscript spillover/scripts/plot_07_community.R"
echo "      Rscript spillover/scripts/09_urban_arrival_community.R redraw"
