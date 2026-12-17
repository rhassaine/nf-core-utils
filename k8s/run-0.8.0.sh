#!/bin/bash
# nf-core-utils#64: the #145 template-utilities migration, before/after, on the PUBLISHED nf-core-utils 0.8.0 (downloaded from the registry).
cd /work || exit 1
mkdir -p out pipelines
for f in /payload/*.tgz; do tar xzf "$f" -C pipelines; done
ln -s template-after pipelines/tpl-migrated; ln -s template-after-nfschema pipelines/tpl-migrated-nfschema
ln -s demo-after pipelines/demo-migrated;    ln -s demo-after-nfschema pipelines/demo-migrated-nfschema
export NXF_HOME=/work/nxf-home NXF_ANSI_LOG=false NXF_AGENT_MODE=false NXF_OPTS="-Xms512m -Xmx3g" NXF_CONDA_CACHEDIR=/work/conda-cache
unset NXF_PLUGINS_DIR
command -v curl >/dev/null || { apt-get update -qq && apt-get install -y -qq curl >/dev/null; } > out/apt.txt 2>&1
curl -fsSL -o /tmp/mf.sh https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh && bash /tmp/mf.sh -b -p /opt/conda > out/miniforge.txt 2>&1
# no sbin on PATH: no sendmail, so no mail can leave the pod
export PATH=/opt/conda/bin:/opt/java/openjdk/bin:/usr/local/bin:/usr/bin:/bin
conda config --add channels bioconda && conda config --add channels conda-forge && conda config --set channel_priority strict
java -version > out/java-version.txt 2>&1
for v in 25.10.4 26.10.7; do mkdir -p "nf/$v"; ln -sf "/work/dist/nextflow-$v-dist" "nf/$v/nextflow"; done
echo "start $(date -u +%T)" > out/summary.txt
# ---- part 1 (compare3.sh layout): r3/runs/<v>/<tag>
one() { # <nf version> <pipeline dir> <tag> [args...]
  local v=$1 p=$2 tag=$3; shift 3
  local d="/work/r3/runs/$v/$tag"; mkdir -p "$(dirname "$d")"; cp -rL "/work/pipelines/$p" "$d"
  ( cd "$d" && env PATH="/work/nf/$v:$PATH" timeout 2400 nextflow run . -profile test,conda --outdir results "$@" > run.log 2>&1; echo $? > exit_code
    mkdir -p mqc_inputs; find work -name '*_mqc.yaml' -exec cp {} mqc_inputs/ \; 2>/dev/null
    rm -rf work .nextflow/cache )
  echo "r3 $v $tag exit=$(cat $d/exit_code) $(date -u +%T)" >> /work/out/summary.txt
}
# ---- part 2 (compare_nfschema.sh layout): rn/runs/<v>/<pipeline>/<case>
two() { # <nf version> <pipeline dir> <case> [args...]
  local v=$1 p=$2 c=$3; shift 3
  local d="/work/rn/runs/$v/$p/$c"; mkdir -p "$(dirname "$d")"; cp -rL "/work/pipelines/$p" "$d"
  ( cd "$d" && env PATH="/work/nf/$v:$PATH" timeout 2400 nextflow run . "$@" > stdout.txt 2>&1; echo $? > exit_code
    cp .nextflow.log nextflow.log 2>/dev/null; rm -rf work .nextflow/cache )
  echo "rn $v $p $c exit=$(cat $d/exit_code) $(date -u +%T)" >> /work/out/summary.txt
}
# build the conda environments once, one pipeline at a time
one 26.10.7 template-before template-before-ok
one 26.10.7 demo-before demo-before-ok
# the plugin as Nextflow installed it from the registry
ls -la $NXF_HOME/plugins > out/plugins-installed.txt 2>&1
for pl in template demo; do
  ( one 26.10.7 $pl-after $pl-after-ok
    one 26.10.7 $pl-after-nfschema $pl-after-nfschema-ok
    one 25.10.4 $pl-before $pl-before-ok
    one 25.10.4 $pl-after $pl-after-ok
    one 25.10.4 $pl-after-nfschema $pl-after-nfschema-ok ) &
  for st in before after after-nfschema; do
    ( one 26.10.7 $pl-$st $pl-$st-genome --genome bogus
      one 26.10.7 $pl-$st $pl-$st-version --version
      one 26.10.7 $pl-$st $pl-$st-email --email test@example.org --plaintext_email
      one 26.10.7 $pl-$st $pl-$st-positional extra_arg ) &
  done
done
wait
for v in 25.10.4 26.10.7; do
  for p in demo-migrated demo-migrated-nfschema tpl-migrated tpl-migrated-nfschema; do
    ( two $v $p help --help
      two $v $p help_input --help input
      two $v $p help_full --help_full
      two $v $p help_hidden --help --show_hidden
      two $v $p bad_enum -profile test --outdir results --publish_dir_mode bogus --foo bar
      two $v $p no_outdir -profile test ) &
  done
done
wait
# ---- part 3: nf-core pipelines lint (tools 4.2.2, the template's version)
conda install -y -q git > out/git-install.txt 2>&1; pip install -q nf-core==4.2.2 > out/nfcore-install.txt 2>&1
git config --global user.email kit@example.org; git config --global user.name kit; git config --global init.defaultBranch master
for p in template-before template-after template-after-nfschema demo-before demo-after demo-after-nfschema; do
  d=/work/lint/$p; mkdir -p /work/lint; cp -rL /work/pipelines/$p $d
  ( cd $d && git init -q && git add -A && git commit -qm x && git branch -q dev
    env PATH="/work/nf/26.10.7:$PATH" timeout 900 nf-core --plain pipelines lint --dir . > lint.txt 2>&1; echo $? > exit_code )
  echo "lint $p exit=$(cat $d/exit_code) $(date -u +%T)" >> /work/out/summary.txt
done
echo "end $(date -u +%T)" >> out/summary.txt
cd /work && find r3 rn lint out -type f ! -name '*.fastq.gz' ! -name '*.zip' ! -path '*/.git/*' > /work/list && tar czf /work/results.tgz -T /work/list
touch /work/DONE
