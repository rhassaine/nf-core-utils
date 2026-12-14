#!/bin/bash
# nf-schema step of the template-utilities guide (nf-core-utils#145 @ 5e0b839): wrapper (before) vs direct calls (after)
cd /work || exit 1
mkdir -p pipelines out
for f in /cfg-demo-a/*.tgz /cfg-demo-b/*.tgz /cfg-tpl/*.tgz; do tar xzf "$f" -C pipelines; done
# the plugin from nf-core-utils main, installed under the 0.7.0 pin the pipelines use (genomeExistsError is not in the published 0.7.0)
mkdir -p /work/nfu-src /work/plugins && tar xzf /cfg-nfu/nfu-src.tgz -C /work/nfu-src
( cd /work/nfu-src && ./gradlew --no-daemon -q assemble ) > out/plugin-build.txt 2>&1 || { echo "PLUGIN BUILD FAILED" | tee -a out/summary.txt; touch /work/DONE; exit 1; }
mkdir -p /work/plugins/nf-core-utils-0.7.0 && (cd /work/plugins/nf-core-utils-0.7.0 && jar xf /work/nfu-src/build/distributions/nf-core-utils-*.zip 2>/dev/null || unzip -q /work/nfu-src/build/distributions/nf-core-utils-*.zip)
ls /work/nfu-src/build/distributions/ > out/plugin-dist.txt; ls /work/plugins/nf-core-utils-0.7.0 >> out/plugin-dist.txt
export NXF_PLUGINS_DIR=/work/plugins
export NXF_HOME=/work/nxf-home NXF_ANSI_LOG=false NXF_OPTS="-Xms512m -Xmx3g" NXF_CONDA_CACHEDIR=/work/conda-cache
curl -fsSL -o /tmp/mf.sh https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh && bash /tmp/mf.sh -b -p /opt/conda > out/miniforge.txt 2>&1
export PATH=/opt/conda/bin:/opt/java/openjdk/bin:/usr/local/bin:/usr/bin:/bin   # no sbin: no sendmail
conda config --add channels bioconda && conda config --add channels conda-forge && conda config --set channel_priority strict
for v in 25.10.4 26.10.7; do mkdir -p nf/$v; ln -sf /work/dist/nextflow-$v-dist nf/$v/nextflow; done
# one <version> <pipeline dir> <case> [args...]
one() {
  local v=$1 p=$2 c=$3; shift 3
  local d=/work/runs/$v/$p/$c; mkdir -p "$(dirname "$d")"; cp -r /work/pipelines/$p "$d"
  ( cd "$d" && env PATH="/work/nf/$v:$PATH" timeout 2400 nextflow run . "$@" > stdout.txt 2>&1; echo $? > exit_code
    cp .nextflow.log nextflow.log 2>/dev/null; rm -rf work .nextflow/cache )
  echo "$v $p $c exit=$(cat $d/exit_code)" | tee -a /work/out/summary.txt
}
for v in 25.10.4 26.10.7; do
  for p in demo-migrated demo-migrated-nfschema tpl-migrated tpl-migrated-nfschema; do
    one $v $p help --help
    one $v $p help_input --help input
    one $v $p help_full --help_full
    one $v $p help_hidden --help --show_hidden
    one $v $p bad_enum -profile test --outdir results --publish_dir_mode bogus --foo bar
    one $v $p no_outdir -profile test
    one $v $p full -profile test,conda --outdir results
  done
done
cd /work && find runs out -type f ! -name '*.fastq.gz' ! -name '*.zip' ! -path '*/conda-cache/*' ! -path '*/work/*' > list && tar czf results.tgz -T list
touch /work/DONE
