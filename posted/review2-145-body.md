Following up on my earlier review: I migrated two real pipelines with this guide and ran them before and after.

**What I ran:**

- **Pipelines:** the template generated at nf-core/tools 9ae33b4, and nf-core/demo at `master`.
- **Migration:** each was migrated step by step from the guide, with the completion-handler fix from my earlier review. The plugin was built from `main` at af8031e and installed as 0.7.0, because 1.0.0 isn't released yet.
- **Runs:**
  - `-profile test,conda`, before and after the migration, on Nextflow 25.10.4 and 26.10.7;
  - on 26.10.7 only, an unknown `--genome`, `--version`, `--email` with `--plaintext_email` (no mail server), and a positional argument.

**Same before and after, on both pipelines and both versions:**

- the output files;
- the software versions file, byte for byte;
- the MultiQC workflow summary;
- the `--version` output and the positional-argument warning;
- the unknown-genome message, plus the beta warning.

**Better after:** with `--email` on a machine with neither `sendmail` nor `mail`, the template's own handler fails (`Failed to invoke workflow.onComplete`) and writes no pipeline report. The migrated pipelines log a warning and write `pipeline_report.html` and `.txt`.

**Needs a change, as suggested inline:**

- **Citations:** nf-core/demo fills in `toolCitationText()` and `toolBibliographyText()`. With the guide's `meta` override, its methods description loses its tool list and bibliography. Passing the pipeline's own functions instead gives the same methods text as before the migration. I ran that too.
- **Lint:** after deleting `assets/sendmail_template.txt`, `nf-core pipelines lint` fails on `files_exist` until nf-core/tools includes nf-core/tools#3870. With an ignore in `.nf-core.yml`, the template lints as before, and nf-core/demo keeps the same 6 failures it already had.
- **Parameters JSON:** `dumpParametersToJSON()` leaves out parameters whose value is null (`email`, `multiqc_config`, …), where the template wrote them as `null`.
- **Beta warning:** the template calls `genomeExistsError()` at every start, so every run of a migrated pipeline logs its beta warning.

On 25.10.4, both pipelines need the default parser for their test profile. With `NXF_SYNTAX_PARSER=v2`, `input` from `conf/test.config` isn't applied, before and after the migration alike, so that's unrelated to the plugin.
