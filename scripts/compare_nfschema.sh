#!/bin/bash
# Compare the nf-schema step: wrapper (<pipeline>-migrated) vs direct calls (<pipeline>-migrated-nfschema).
# Arg: the extracted results dir (holding runs/<version>/<pipeline>/<case>/).
R=$1
norm() { # drop run-specific values: run names, dates, durations, hashes, run dirs, ANSI codes, nf-schema download lines
  sed -E -e 's/\x1b\[[0-9;]*m//g' \
    -e 's/\[[a-z]+_[a-z]+\]/[RUN]/g; s/(runName|Run Name|runName *:)[^,<]*/\1 RUN/g' \
    -e 's/[0-9]{4}-[0-9]{2}-[0-9]{2}[ T_][0-9:.\-]+(Z|[+-][0-9:]+)?/DATE/g' \
    -e 's/[A-Z][a-z]{2} [A-Z][a-z]{2} [0-9 ]{2} [0-9:]{8} [A-Z]+ [0-9]{4}/DATE/g' \
    -e 's/revision: [0-9a-f]+/revision: X/; s/[0-9a-f]{2}\/[0-9a-f]{6}/HASH/g' \
    -e 's#/work/(rn/)?runs/[^ ]*/(demo|tpl)-migrated(-nfschema)?/[a-z_]+#RUNDIR#g' \
    -e 's/(Duration|duration|CPU hours|Succeeded)[^<]*/\1 X/g' \
    -e '/Downloading plugin|plugin .* installed|Launching `/d' "$@"
}
for v in $(ls "$R/runs"); do
  for p in demo tpl; do
    a="$R/runs/$v/$p-migrated"; b="$R/runs/$v/$p-migrated-nfschema"
    for c in $(ls "$a"); do
      ea=$(cat "$a/$c/exit_code"); eb=$(cat "$b/$c/exit_code")
      d=$(diff <(norm "$a/$c/stdout.txt") <(norm "$b/$c/stdout.txt") | grep -c '^[<>]')
      outs=""
      if [ -d "$a/$c/results" ]; then
        fa=$(cd "$a/$c/results" && find . -type f ! -name '*.html' ! -name 'execution_*' ! -name 'pipeline_dag*' ! -name 'params_*.json' | sort)
        fb=$(cd "$b/$c/results" && find . -type f ! -name '*.html' ! -name 'execution_*' ! -name 'pipeline_dag*' ! -name 'params_*.json' | sort)
        [ "$fa" = "$fb" ] && outs="same files ($(echo "$fa" | wc -l | tr -d ' '))" || outs="DIFFERENT FILES"
        for f in $(cd "$a/$c/results" && find . -name 'nf_core_*software*versions*.yml' -o -name 'params_*.json' | sort); do
          g=$(cd "$b/$c/results" && ls ${f%_20*}* 2>/dev/null | head -1)
          [ -n "$g" ] && ! diff -q <(norm "$a/$c/results/$f" | sed 's/"[^"]*":/&/') <(norm "$b/$c/results/$g") >/dev/null && outs="$outs, $f differs"
        done
      fi
      printf '%-8s %-5s %-12s exit %s/%s  stdout diff lines: %-3s %s\n' "$v" "$p" "$c" "$ea" "$eb" "$d" "$outs"
    done
  done
done
