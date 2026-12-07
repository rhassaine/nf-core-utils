I ran this guide (at 8f03b9a) against `main` at af8031e, with the plugin built from it.

**How I ran it:**

- **Side by side:** the template's own helpers, from nf-core/tools 9ae33b4, and the plugin functions the guide replaces them with, both run on the same inputs.
- **The guide as written:** every "after" block of this guide, put together into one pipeline.
- **Versions:** Nextflow 25.10.4 (with `NXF_SYNTAX_PARSER=v2`), 26.04.9 and 26.10.7, on Java 21.

**One thing to fix: the completion handler**

The "after" block under "Completion handlers" (L201) doesn't run. Inside `workflow.onComplete { }`, `params` is null, so the handler stops with `Cannot get property 'email' on null object`. Nextflow logs `Failed to invoke workflow.onComplete event handler`, but the run still exits 0. No completion summary is printed and no pipeline report is written. This happens on all three versions.

Two ways of writing it that do work, both tested with and without `--email` on the same three versions:

- **Template shape:** keep the template's shape, a `PIPELINE_COMPLETION` that takes `email`, `email_on_fail`, `plaintext_email`, `outdir` and `monochrome_logs` as `take:` inputs. Use those inside `workflow.onComplete { }` instead of `params.*`.
- **`onComplete:` section:** use the entry workflow's `onComplete:` section, where `params.*` works.

**Small things**

- **`checkProfileProvided()` (L59):** the guide says it gives "the same `ERROR ~ ...` text as the template's `error()`". The message is the same. However, the template prints it without the `ERROR ~` prefix, and the plugin adds the prefix, plus a `-- Check script 'main.nf' at line: …` line on 26.10. That matters only for nf-test assertions on stdout.
- **`checkConfigProvided()`:** the warning starts with `workflow.projectName`, where the template uses `workflow.manifest.name`. For a run from GitHub both are `nf-core/<name>`. For a local `nextflow run main.nf`, the plugin prints `[main.nf]` instead of `[nf-core/testpipeline]`. This could go in the guide, or the plugin could use the manifest name.
- **Version quoting (L146):** the guide is right that `1.20`, `1.10` and `2.0` come out quoted. There is a second one-time change in the versions file: the plugin sorts the tools inside each block of a `versions.yml`, where the template kept the file's order. Separately, on `main` both the template and the plugin turn `samtools: 1.20` from a `versions.yml` into `1.2`, as the note about #129 says.
- **`checkCondaChannels()` (L115):** when conda can't be run, it warns `Could not verify conda channel configuration` and returns `true`. That is on purpose (the code says "to not block pipeline"), but the guide could say so, since it suggests keeping the result.
- **`citationsOnTheFly()` (L257):** the signature on `main` is `List metaFilePaths`, not `List<String>`. It accepts `Path`s, as `1.0.md` says.

**Confirmed as written**

- **Signatures:** every function signature in this guide and in `1.0.md` matches `main`.
- **Same output as the template:**
  - `getWorkflowVersion()`;
  - `logColours(true)`, `logColours(false)` and `logColours('false')`;
  - `getGenomeAttribute()`, also for a missing attribute and as the template's top-level `params.fasta = getGenomeAttribute('fasta')`;
  - `checkConfigProvided()`;
  - the JSON from `dumpParametersToJSON(outdir, params)`;
  - the `positional argument` warning;
  - `completionSummary()`.
- **Same message as the template:** `genomeExistsError(params.genome)` for an unknown genome, plus the beta warning.
- **`paramsSummaryMultiqc()`:** the only difference is the closed `N/A` span, as the guide says.
- **`methodsDescriptionText()`:**
  - with the `meta` override from the guide, its output matches the template's byte for byte (with two manifest DOIs);
  - without the override, it adds the two default texts the guide names.
- **Completion email:** with no mail set up, a failed delivery is a warning and `pipeline_report.html` and `.txt` are still written from the template's email templates.
- **Lint:** `nextflow lint` passes the guide-as-written pipeline on all three versions.

This doesn't replace the "verified run" this PR asks for: no full migrated template, and no 1.0 candidate. It does cover each helper the guide swaps.

**Publishing:** the new `migrations/` pages won't reach nf-co.re until nf-core/website#4490 merges. The website's current workflow copies only a fixed list of pages, as `docs-handoff-status.md` in #133 notes.
