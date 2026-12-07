#!/bin/bash
# Runs the template-vs-plugin comparison and the guide-as-written pipelines on each Nextflow version.
cd /work || exit 1
VERSIONS="25.10.4 26.04.9 26.10.7"
export NXF_PLUGINS_DIR=/work/plugins NXF_HOME=/work/nxf-home NXF_ANSI_LOG=false NXF_AGENT_MODE=false NXF_OPTS="-Xms256m -Xmx1g"
export PATH=/opt/java/openjdk/bin:/usr/local/bin:/usr/bin:/bin
mkdir -p out
command -v curl >/dev/null || command -v wget >/dev/null || { apt-get update -qq && apt-get install -y -qq curl >/dev/null; } > out/apt.txt 2>&1
java -version > out/java-version.txt 2>&1
for v in $VERSIONS; do mkdir -p "nf/$v"; ln -sf "/work/dist/nextflow-$v-dist" "nf/$v/nextflow"; done
# one run: <version> <src dir> <tag> <offline> [nextflow run args...]
one() {
  local v=$1 src=$2 tag=$3 off=$4; shift 4
  local d="/work/runs/$v/$tag"; mkdir -p "$(dirname "$d")"; cp -r "/work/$src" "$d"
  case "$v" in 25.10.*) local parser=v2 ;; *) local parser= ;; esac
  ( cd "$d" && env PATH="/work/nf/$v:$PATH" ${parser:+NXF_SYNTAX_PARSER=$parser} NXF_OFFLINE=$off timeout 300 nextflow run main.nf "$@" > run.log 2>&1; echo $? > exit_code; rm -rf work )
}
# fetch nf-schema once, before the parallel runs
one 26.10.7 guide warmup false
for v in $VERSIONS; do
  (
    for c in basic versions genome_tpl genome_plugin; do one "$v" cmp "$c" true --case "$c" --genome "$([ "${c#genome_}" != "$c" ] && echo bogus || echo GRCh38)"; done
    one "$v" cmp profile_tpl_comma true -profile 'foo,' --case profile_tpl
    one "$v" cmp profile_plugin_comma true -profile 'foo,' --case profile_plugin
    one "$v" cmp profile_tpl_positional true --case profile_tpl extra_arg
    one "$v" cmp profile_plugin_positional true --case profile_plugin extra_arg
    one "$v" guide guide false
    one "$v" guide-genome-attr guide-genome-attr true
    ( cd /work/guide && PATH="/work/nf/$v:$PATH" timeout 300 nextflow lint . > "/work/out/lint-guide-$v.txt" 2>&1; echo $? > "/work/out/lint-guide-$v.exit" )
  ) &
done
wait
touch /work/DONE
