#!/bin/bash
# Compare before/after runs of the template-utilities migration. Arg: the extracted results dir.
R=$1
norm() { # drop run-specific values: run names, dates, durations, hashes, paths of the run dir, ANSI codes
  sed -E -e 's/\x1b\[[0-9;]*m//g' \
    -e 's/\[[a-z]+_[a-z]+\]/[RUN]/g; s/(runName|Run Name)[^,<]*/\1 RUN/g' \
    -e 's/[0-9]{4}-[0-9]{2}-[0-9]{2}[ T_][0-9:.\-]+(Z|[+-][0-9:]+)?/DATE/g' \
    -e 's/[A-Z][a-z]{2} [A-Z][a-z]{2} [0-9 ]{2} [0-9:]{8} [A-Z]+ [0-9]{4}/DATE/g' \
    -e 's/revision: [0-9a-f]+/revision: X/; s/[0-9a-f]{2}\/[0-9a-f]{6}/HASH/g' \
    -e 's#/work/(r3/)?runs/[^/ ]+/[^/ ]+#RUNDIR#g' -e 's/<samp>[a-z]+_[a-z]+<\/samp>/<samp>RUN<\/samp>/g; s/scriptId:[0-9a-f]+/scriptId:X/' -e 's/(Duration|duration)[^<]*/\1 X/g' "$@"
}
for pl in template demo; do
  for v in 26.10.7 25.10.4; do
    b=$R/runs/$v/$pl-before-ok a=$R/runs/$v/$pl-after-ok
    [ -d "$b" ] || continue
    echo "################ $pl ok, Nextflow $v: exit before=$(cat $b/exit_code) after=$(cat $a/exit_code)"
    echo "== output files (only in one side)"
    diff <(cd $b/results && find . -type f | sed -E 's/[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9-]+/TS/' | sort) \
         <(cd $a/results && find . -type f | sed -E 's/[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9-]+/TS/' | sort)
    echo "== software versions"
    diff $b/results/pipeline_info/*software*versions.yml $a/results/pipeline_info/*software*versions.yml
    echo "== params json"
    diff <(norm $b/results/pipeline_info/params_*.json) <(norm $a/results/pipeline_info/params_*.json)
    echo "== MultiQC inputs (workflow summary, methods)"
    for f in workflow_summary_mqc.yaml methods_description_mqc.yaml; do echo "-- $f"; diff <(norm $b/mqc_inputs/$f) <(norm $a/mqc_inputs/$f); done
    echo "== log (normalised, without the process lines)"
    diff <(norm $b/run.log | grep -v -E 'Submitted process|^executor|^\[') <(norm $a/run.log | grep -v -E 'Submitted process|^executor|^\[')
  done
  for c in genome version email positional; do
    b=$R/runs/26.10.7/$pl-before-$c a=$R/runs/26.10.7/$pl-after-$c
    echo "################ $pl $c: exit before=$(cat $b/exit_code) after=$(cat $a/exit_code)"
    diff <(norm $b/run.log | grep -v -E 'Submitted process|^executor|^\[') <(norm $a/run.log | grep -v -E 'Submitted process|^executor|^\[')
    [ "$c" = email ] && for f in pipeline_report.txt pipeline_report.html; do echo "-- $f"; diff <(norm $b/results/pipeline_info/$f 2>&1) <(norm $a/results/pipeline_info/$f 2>&1) | head -30; done
  done
done
