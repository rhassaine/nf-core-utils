#!/bin/bash
cd /work && mkdir -p out lint pipelines
for f in /payload/*.tgz; do tar xzf "$f" -C pipelines; done
curl -fsSL -o /tmp/mf.sh https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh && bash /tmp/mf.sh -b -p /opt/conda > out/miniforge.txt 2>&1
export PATH=/work/dist:/opt/conda/bin:/opt/java/openjdk/bin:/usr/local/bin:/usr/bin:/bin NXF_HOME=/work/nxf-home NXF_ANSI_LOG=false NO_COLOR=1 TERM=dumb COLUMNS=200
ln -s /work/dist/nextflow-26.10.7-dist /work/dist/nextflow
conda install -y -q git > out/git-install.txt 2>&1; pip install -q --root-user-action=ignore nf-core==4.2.2 > out/nfcore-install.txt 2>&1
git config --global user.email kit@example.org; git config --global user.name kit; git config --global init.defaultBranch master
for p in template-before template-after template-after-nfschema demo-before demo-after demo-after-nfschema; do
  d=/work/lint/$p; cp -r /work/pipelines/$p $d
  ( cd $d && git init -q && git add -A && git commit -qm x && git branch -q dev
    timeout 900 nf-core pipelines lint --dir . > lint.txt 2>&1; echo $? > exit_code )
  echo "lint $p exit=$(cat $d/exit_code)" >> out/summary.txt
done
cd /work && find lint out -maxdepth 2 -type f ! -path '*/.git/*' > list && tar czf results.tgz -T list; touch DONE
