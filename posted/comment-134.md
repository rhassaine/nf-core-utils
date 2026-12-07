I checked `1.0.md`, which is the same file in #145, against `main` at af8031e. Every function and signature it names matches `main`, and `genomeExistsError(params.genome)` and `logColours()` behave as described: same output as the template's copies, and `logColours('false')` gives the colour map.

The details and one fix for the template guide are in https://github.com/nf-core/nf-core-utils/pull/145#pullrequestreview-6224338603.
