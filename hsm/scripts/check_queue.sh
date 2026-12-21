#!/bin/bash
# E4Warning — writes the state of your SLURM jobs and your CPU limits to a text file,
# to find out why array tasks are pending (e.g. QOSGrpCpuLimit).
# Not a SLURM job: run it on the login node, from the parent of e4w/ (/u/ascharf):
#   bash e4w/scripts/check_queue.sh
# Output: e4w/messages/queue_status_<date_time>.txt (copy it to the local machine)

out=e4w/messages/queue_status_$(date +%Y%m%d_%H%M).txt
mkdir -p e4w/messages

{
  echo "=== $(date) — user $USER"

  echo
  echo "=== Number of your tasks running / pending"
  echo "running: $(squeue -u $USER -h -t RUNNING | wc -l)"
  echo "pending: $(squeue -u $USER -h -t PENDING -r | wc -l)"

  echo
  echo "=== Cores and memory in use by your running tasks"
  squeue -u $USER -h -t RUNNING -o "%C %m" |
    awk '{n++; c += $1} END {print n+0 " tasks, " c+0 " cores"}'

  echo
  echo "=== Reasons why tasks are pending (count, reason)"
  squeue -u $USER -h -t PENDING -r -o "%r" | sort | uniq -c

  echo
  echo "=== Your jobs (first 40 lines)"
  squeue -u $USER -o "%.18i %.10j %.8T %.10M %.10l %.5C %.8m %.20R" | head -n 40

  echo
  echo "=== Your account(s) and QOS"
  sacctmgr -n -P show assoc user=$USER format=user,account,partition,qos,grptres,maxtres,maxjobs,maxsubmit

  echo
  echo "=== QOS limits (GrpTRES = limit for the whole group, MaxTRESPU = per user)"
  sacctmgr -n -P show qos format=name,priority,grptres,maxtres,maxtrespu,maxjobspu,maxsubmitpu

  echo
  echo "=== Cores in use by all running jobs of your account(s)"
  for acc in $(sacctmgr -n -P show assoc user=$USER format=account | sort -u); do
    squeue -A "$acc" -h -t RUNNING -o "%u %C" |
      awk -v a="$acc" '{c[$1] += $2; t += $2} END {print "account " a ": " t+0 " cores"; for (u in c) print "  " u ": " c[u]}'
  done

  echo
  echo "=== Finished tasks of your jobs in the last 2 days (time, CPU time; memory use: see seff below)"
  sacct -u $USER -S $(date -d "2 days ago" +%Y-%m-%d) -X \
        -o JobID%20,JobName%12,State%12,Elapsed,TotalCPU,AllocCPUS,ReqMem | head -n 60

  echo
  echo "=== seff of the 5 most recent completed tasks (CPU efficiency, memory use)"
  for j in $(sacct -u $USER -S $(date -d "2 days ago" +%Y-%m-%d) -X -n -s COMPLETED -o JobID | tail -n 5); do
    seff "$j"
    echo "---"
  done
} > "$out" 2>&1

echo "Written: $out"
