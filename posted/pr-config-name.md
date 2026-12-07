`checkConfigProvided()` now starts its "no custom configuration" warning with the manifest name, as the pipeline template does.

**Why:** the template's function uses `workflow.manifest.name`. The plugin used `workflow.projectName`:

- For a run from GitHub the two are the same (`nf-core/<name>`).
- For a local run they differ: `nextflow run main.nf`, as in nf-test or development, warned with `[main.nf]` instead of `[nf-core/<name>]`.

I found this while running the template-utilities migration guide (#145) side by side with the template's own helpers.

**What changed:**

- `PipelineExecutionContext.pipelineName()` returns the manifest name, else the project name.
- `ValidationAdapter.checkConfigProvided()` and `NfcoreConfigValidator.validateConfig(ctx)` use `pipelineName()`. The plugin's other messages (`completionSummary()`, the email) already use the manifest name.
- A test in `ExtensionAdaptersTest` covers both cases: with a manifest name, and without one.

**Tests:** `./gradlew test` gives 419 total, 413 passed and 6 skipped. The skipped ones are the registry specs, which need an environment variable.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
