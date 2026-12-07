#!/bin/bash
# Before/after the template-utilities migration (nf-core-utils #145) on the template and nf-core/demo.
cd /work || exit 1
mkdir -p out
for p in plugins template demo; do tar xzf /cfg-$p/payload.tgz -C /work; done
export NXF_PLUGINS_DIR=/work/plugins NXF_HOME=/work/nxf-home NXF_ANSI_LOG=false NXF_AGENT_MODE=false NXF_OPTS="-Xms512m -Xmx3g" NXF_CONDA_CACHEDIR=/work/conda-cache
command -v curl >/dev/null || { apt-get update -qq && apt-get install -y -qq curl >/dev/null; } > out/apt.txt 2>&1
curl -fsSL -o /tmp/mf.sh https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh && bash /tmp/mf.sh -b -p /opt/conda > out/miniforge.txt 2>&1
# no sbin on PATH: no sendmail, so no mail can leave the pod
export PATH=/opt/conda/bin:/opt/java/openjdk/bin:/usr/local/bin:/usr/bin:/bin
conda config --add channels bioconda && conda config --add channels conda-forge && conda config --set channel_priority strict
conda config --show channels > out/conda-channels.txt 2>&1
java -version > out/java-version.txt 2>&1
for v in 25.10.4 26.10.7; do mkdir -p "nf/$v"; ln -sf "/work/dist/nextflow-$v-dist" "nf/$v/nextflow"; done
# one run: <nextflow version> <pipeline dir> <tag> [args...]
one() {
  local v=$1 p=$2 tag=$3; shift 3
  local d="/work/runs/$v/$tag"; mkdir -p "$(dirname "$d")"; cp -r "/work/pipelines/$p" "$d"
  case "$v" in 25.10.*) local parser=v2 ;; *) local parser= ;; esac
  ( cd "$d" && env PATH="/work/nf/$v:$PATH" ${parser:+NXF_SYNTAX_PARSER=$parser} timeout 2400 nextflow run . -profile test,conda --outdir results "$@" > run.log 2>&1; echo $? > exit_code
    mkdir -p mqc_inputs; find work -name '*_mqc.yaml' -exec cp {} mqc_inputs/ \; 2>/dev/null
    rm -rf work .nextflow/cache )
}
# build the conda environments once, one pipeline at a time
one 26.10.7 template-before template-before-ok
one 26.10.7 demo-before demo-before-ok
for pl in template demo; do
  ( one 26.10.7 $pl-after $pl-after-ok
    one 25.10.4 $pl-before $pl-before-ok
    one 25.10.4 $pl-after $pl-after-ok ) &
  for st in before after; do
    ( one 26.10.7 $pl-$st $pl-$st-genome --genome bogus
      one 26.10.7 $pl-$st $pl-$st-version --version
      one 26.10.7 $pl-$st $pl-$st-email --email test@example.com --plaintext_email
      one 26.10.7 $pl-$st $pl-$st-positional extra_arg ) &
  done
done
wait
cd /work && find runs out -type f ! -name '*.fastq.gz' ! -name '*.zip' > /work/list && tar czf /work/results.tgz -T /work/list
touch /work/DONE
