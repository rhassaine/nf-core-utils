I ran this guide (at 8f03b9a) against `main` at af8031e, with the plugin built from it.

**How I ran it:**

- **Side by side:** the template's own helpers, from nf-core/tools 9ae33b4, and the plugin functions this guide replaces them with, both run on the same inputs.
- **The guide as written:** every "after" block, put together into one pipeline.
- **Versions:** Nextflow 25.10.4 (with `NXF_SYNTAX_PARSER=v2`), 26.04.9 and 26.10.7, on Java 21.

**Needs a fix:** the completion handler block. Inside `workflow.onComplete { }`, `params` is null, so nothing runs, but the exit code is still 0. The suggested change is inline.

**Small things:** four wording suggestions, inline. A fifth difference is in the plugin itself, so I opened #163: `checkConfigProvided()` warned with `[main.nf]` on a local run, where the template uses the manifest name.

**Confirmed as written**

- **Signatures:** every function signature in this guide and in `1.0.md` matches `main`.
- **Same output as the template:**
  - `getWorkflowVersion()`;
  - `logColours(true)`, `logColours(false)` and `logColours('false')`;
  - `getGenomeAttribute()`, also for a missing attribute and as the template's top-level `params.fasta = getGenomeAttribute('fasta')`;
  - `checkConfigProvided()`'s return value;
  - the JSON from `dumpParametersToJSON(outdir, params)`;
  - the positional-argument warning;
  - `completionSummary()`.
- **Same message as the template:** `genomeExistsError(params.genome)` for an unknown genome, plus the beta warning.
- **`paramsSummaryMultiqc()`:** the only difference is the closed `N/A` span, as the guide says.
- **`methodsDescriptionText()`:**
  - with the `meta` override from the guide, its output matches the template's byte for byte (with two manifest DOIs);
  - without the override, it adds the two default texts the guide names.
- **Legacy `versions.yml`:** on `main`, both the template and the plugin turn `samtools: 1.20` into `1.2`, as the note about #129 says.
- **Completion email:** with no mail set up, a failed delivery is a warning, and `pipeline_report.html` and `.txt` are still written from the template's email templates.
- **Lint:** `nextflow lint` passes the guide-as-written pipeline on all three versions.

This doesn't replace the verified run the guide asks for, with a full migrated pipeline on a 1.0 candidate. I'm running the template and nf-core/demo before and after the migration next, and will report back here.

**Publishing:** the new `migrations/` pages won't reach nf-co.re until nf-core/website#4490 merges, because the website's current workflow copies a fixed list of pages (see `docs-handoff-status.md` in #133).
