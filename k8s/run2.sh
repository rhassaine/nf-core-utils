#!/bin/bash
cd /work || exit 1
VERSIONS="25.10.4 26.04.9 26.10.7"
export NXF_PLUGINS_DIR=/work/plugins NXF_HOME=/work/nxf-home NXF_ANSI_LOG=false NXF_AGENT_MODE=false NXF_OPTS="-Xms256m -Xmx1g"
export PATH=/opt/java/openjdk/bin:/usr/local/bin:/usr/bin:/bin   # no sbin: no sendmail, so no mail can leave
for v in $VERSIONS; do mkdir -p "nf/$v"; ln -sf "/work/dist/nextflow-$v-dist" "nf/$v/nextflow"; done
one() {
  local v=$1 tag=$2; shift 2
  local d="/work/runs/$v/$tag"; mkdir -p "$(dirname "$d")"; cp -r /work/fix "$d"
  case "$v" in 25.10.*) local parser=v2 ;; *) local parser= ;; esac
  ( cd "$d" && env PATH="/work/nf/$v:$PATH" ${parser:+NXF_SYNTAX_PARSER=$parser} NXF_OFFLINE=false timeout 300 nextflow run main.nf "$@" > run.log 2>&1; echo $? > exit_code; rm -rf work )
}
one 26.10.7 warmup --case section
for v in $VERSIONS; do
  ( for c in verbatim template_shape section; do
      one "$v" "$c" --case "$c"
      one "$v" "$c-email" --case "$c" --email test@example.com --plaintext_email true
    done ) &
done
wait
cd /work && find runs -type f > /work/list && tar czf /work/results.tgz -T /work/list
touch /work/DONE
