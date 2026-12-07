Some updates for `docs-handoff-status.md`, as of 2026-12-07:

- **Still true:** nf-core/website#4529 and nf-core/website#4490 are both open, and the live page still shows 0.6.0, with `citationsOnTheFly` but no `getReferencePath` or `citationOutputs`.
- **§1, "Review reason not determined", and §4, question 2:**
  - #4529 has a review request for `maxulysse`.
  - #4490 has a review request for `mashehu`.
  - Neither has a review yet.
- **§3, item 3 ("`mise run website-docs --release <tag>` … Not run here"):** it has now been run for 0.7.0. #4490's pages match its output (see the [#61 check](https://github.com/nf-core/nf-core-utils/issues/61#issuecomment-7414897408)). The 1.0 tag still needs it.
- **Gate G4 (docs executed, not only linted):** this is done for af8031e.
  - All 50 runnable examples in the user docs run on Nextflow 25.10.4 to 26.10.7 with the three fixes in #156 ([#61 check](https://github.com/nf-core/nf-core-utils/issues/61#issuecomment-7414897408)), and on Java 17, 21 and 25 ([#57](https://github.com/nf-core/nf-core-utils/issues/57#issuecomment-7485497583)).
  - #162 adds the runtime and strict-syntax notes to the pages that lacked them.
  - It needs a rerun on the 1.0 candidate.
- **§2, finding 3:** this also covers the new `docs/migrations/` pages from #134 and #145. They are in `USER_DOCS` there, but they won't publish until #4490 merges.
