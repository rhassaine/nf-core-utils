A data point for the lint change here: I migrated the template (generated at 9ae33b4) and nf-core/demo to nf-core-utils by following the migration guide in nf-core/nf-core-utils#145.

- **Lint:** both drop `assets/sendmail_template.txt`. `nf-core pipelines lint` from tools `dev` then fails on `files_exist`, since the file is still in its list. This PR's change to `files_exist.py` and `files_unchanged.py` removes that. Until then, the guide suggests an ignore in `.nf-core.yml`.
- **Runs:** the migrated pipelines produce the same outputs and versions file as before, with `-profile test,conda` on Nextflow 25.10.4 and 26.10.7. The details are in https://github.com/nf-core/nf-core-utils/pull/145.
