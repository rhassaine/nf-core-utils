# Test kit: moving a template pipeline onto nf-core-utils

This branch holds no plugin code. It keeps the scripts and evidence behind the reviews of
[nf-core/nf-core-utils#145](https://github.com/nf-core/nf-core-utils/pull/145) (template-utilities guide),
[#134](https://github.com/nf-core/nf-core-utils/pull/134) (1.0 upgrade guide) and
[#133](https://github.com/nf-core/nf-core-utils/pull/133), so the same checks can be rerun on the 1.0 release candidate.

It was tested against plugin `main` at af8031e (0.7.0), nf-core/tools 9ae33b4 (template 4.2.2), nf-core/demo 671a072,
and Nextflow 25.10.4 and 26.10.7. It was rerun on 2026-12-17 against the published 0.8.0 (`k8s/run-0.8.0.sh`, results in `findings/0.8.0/`).

## Layout

| Path | What |
|---|---|
| `scripts/migrate.py` | Applies the #145 guide to a template pipeline: `python3 scripts/migrate.py <pipeline dir> <short name>`. The docstring lists where it deviates from the guide, and why. |
| `scripts/migrate_nfschema.py` | Applies the guide's "Parameter help, summary and validation" section (#145 @ 5e0b839) on top of `migrate.py`: replaces the `UTILS_NFSCHEMA_PLUGIN` call with direct `plugin/nf-schema` calls and removes the subworkflow. |
| `scripts/compare_nfschema.sh` | Compares that step before and after: `--help` in four forms, two validation failures and a full test run, with the output files, versions file and params JSON. |
| `scripts/compare3.sh` | Diffs the before and after runs (MultiQC inputs, versions, params JSON, methods text, logs) after normalising run names, dates and hashes. Arg: the extracted results dir. |
| `harness/cmp` | The template helpers (aliased `tpl_*`) and the plugin functions called side by side, to compare their output. |
| `harness/guide`, `harness/guide-genome-attr` | The guide's "after" blocks, verbatim. |
| `harness/fix` | Three completion-handler variants. It shows `params` is null inside `workflow.onComplete {}`. |
| `harness/tools-template-9ae33b4` | The template files from nf-core/tools that the harnesses include. |
| `k8s/` | Kubernetes Jobs and runner scripts. The payloads go in as ConfigMaps (each one is under 1 MiB). A busybox sidecar holds the results so you can copy them out. Set your own node-pool toleration. |
| `pipelines/template/` | Patches that migrate a freshly generated template, plus the nf-schema step (`nfschema/`). |
| `pipelines/demo/` | Patches that migrate nf-core/demo at 671a072, plus the fix that keeps its citations and the nf-schema step (`nfschema/`). |
| `findings/` | Lint output before and after, the harness comparison (`cmp3.txt`), and the guide as reviewed (8f03b9a). `findings/0.8.0/` holds the rerun on the published 0.8.0. |
| `posted/` | The review and comment bodies as they were posted on GitHub. |

## Rerun on a new plugin version

1. Pin the release you test, `nf-core-utils@0.8.0` or later, in `migrate.py`, the harnesses and the migration patches, and let Nextflow download it from the registry (leave `NXF_PLUGINS_DIR` unset). 0.8.0 exports every function the migrated pipelines include. 0.7.0 lacks `genomeExistsError()`, so it fails at launch. To test unreleased changes instead, build the plugin from `main` and install it into `NXF_PLUGINS_DIR` under the pinned version, as `k8s/run-nfschema.sh` does.
2. Set up the pipelines.
   - Template: `nf-core pipelines create -n testpipeline -d "Template migration test" -a nf-core`, commit, then `git am pipelines/template/migrate-to-nf-core-utils/*.patch`. You can also rerun `migrate.py` on the fresh template.
   - nf-core/demo: check out 671a072, then `git am pipelines/demo/migrate-to-nf-core-utils/*.patch pipelines/demo/keep-citations/*.patch`.
   - For the nf-schema step, apply `pipelines/*/nfschema/*.patch` on top, or run `scripts/migrate_nfschema.py <dir> <short name>`.
3. Run both branches with `-profile test,conda` on each Nextflow version, then run `scripts/compare3.sh` on the results. `k8s/run-0.8.0.sh` runs everything in one Job: the before, after and after + nf-schema pipelines, the edge cases, and the nf-schema cases for `scripts/compare_nfschema.sh`.
4. Run `nf-core pipelines lint` on both branches (`k8s/lint-0.8.0.sh`). The migration should add no failures: compare with the unmigrated pipeline. With tools 4.2.2 the template fails only `files_unchanged` on its logo, and nf-core/demo fails `files_unchanged` on two files and `container_configs`, before and after. `.nf-core.yml` ignores the removed `sendmail_template.txt` until nf-core/tools#3870 lands.

On Nextflow 25.10, use the default parser. With `NXF_SYNTAX_PARSER=v2`, the template's `conf/test.config` never sets `input`, both before and after the migration.
