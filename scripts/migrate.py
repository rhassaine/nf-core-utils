"""Apply docs/migrations/template-utilities.md (nf-core/nf-core-utils#145 @ 8f03b9a) to an nf-core template pipeline.

Usage: python3 migrate.py <pipeline dir> <short name>

Deviations from the guide, each for a reason:
- the plugin is loaded as nf-core-utils@0.7.0, the build of main (af8031e) installed locally: 1.0.0 is not released;
- PIPELINE_COMPLETION keeps its take: inputs in workflow.onComplete, as the #145 review suggests (params is null there);
- .nf-core.yml ignores the removed assets/sendmail_template.txt, or nf-core lint fails on files_exist.
"""
import json, re, shutil, sys, pathlib

root, short = pathlib.Path(sys.argv[1]), sys.argv[2]


def sub(rel, pattern, repl, count=1):
    """Regex replace in a file, asserting the number of matches."""
    f = root / rel
    t, n = re.subn(pattern, lambda m: repl, f.read_text(), flags=re.M)
    assert n == count, f"{rel}: expected {count} match(es) of {pattern[:70]!r}, found {n}"
    f.write_text(t)


def drop_def(rel, name):
    """Remove a top-level `def name(...) {...}` and the // comment lines just above it."""
    f = root / rel
    t = f.read_text()
    m = re.search(r"(?:^//[^\n]*\n)*^def " + name + r"\(.*?^}\n", t, re.S | re.M)
    assert m, f"{rel}: def {name} not found"
    f.write_text(t[: m.start()] + t[m.end():])


def inc(name, source):
    return r"^include \{ *" + name + r" *\} from '" + re.escape(source) + r"'\n"


local = f"subworkflows/local/utils_nfcore_{short}_pipeline/main.nf"
wf = f"workflows/{short}.nf"

# Requirements: load the plugin
sub("nextflow.config", r"^plugins \{\n", "plugins {\n    id 'nf-core-utils@0.7.0' // template utilities\n")

# Imports, in the file that calls each function
sub(local, inc("completionEmail", "../../nf-core/utils_nfcore_pipeline"),
    "include { checkConfigProvided; checkProfileProvided; getWorkflowVersion; dumpParametersToJSON; checkCondaChannels; completionEmail; completionSummary; genomeExistsError } from 'plugin/nf-core-utils'\n")
for name, src in (("completionSummary", "../../nf-core/utils_nfcore_pipeline"),
                  ("UTILS_NFCORE_PIPELINE", "../../nf-core/utils_nfcore_pipeline"),
                  ("UTILS_NEXTFLOW_PIPELINE", "../../nf-core/utils_nextflow_pipeline")):
    sub(local, inc(name, src), "")
sub("main.nf", inc("getGenomeAttribute", f"./subworkflows/local/utils_nfcore_{short}_pipeline"),
    "include { getGenomeAttribute      } from 'plugin/nf-core-utils'\n")
sub(wf, inc("paramsSummaryMultiqc", "../subworkflows/nf-core/utils_nfcore_pipeline"),
    "include { paramsSummaryMultiqc; collectVersions; methodsDescriptionText } from 'plugin/nf-core-utils'\n")
sub(wf, inc("softwareVersionsToYAML", "../subworkflows/nf-core/utils_nfcore_pipeline"), "")
sub(wf, inc("methodsDescriptionText", f"../subworkflows/local/utils_nfcore_{short}_pipeline"), "")

# Workflow version, parameters as JSON, conda channels: the startup control flow stays in the pipeline
sub(local, r"^    UTILS_NEXTFLOW_PIPELINE ?\(\s*version,\s*true,\s*outdir,\s*workflow\.profile\.tokenize\(','\)\.intersect\(\['conda', 'mamba'\]\)\.size\(\) >= 1,?\s*\)\n",
    """    if (version) {
        log.info("${workflow.manifest.name} ${getWorkflowVersion()}")
        System.exit(0)
    }
    dumpParametersToJSON(outdir, params)
    if (workflow.profile.tokenize(',').intersect(['conda', 'mamba']).size() >= 1) {
        checkCondaChannels()
    }
""")

# Startup checks
sub(local, r"^    UTILS_NFCORE_PIPELINE ?\(\s*nextflow_cli_args\s*\)\n",
    "    checkConfigProvided()\n    checkProfileProvided(nextflow_cli_args, params.monochrome_logs)\n")

# Genome check: the plugin takes the genome key
sub(local, r"^    genomeExistsError\(\)\n", "    genomeExistsError(params.genome)\n")
for name in ("getGenomeAttribute", "genomeExistsError", "methodsDescriptionText"):
    drop_def(local, name)

# Software versions: one collectVersions() call on the collected topic; file name and storeDir stay
f = root / wf
t = f.read_text()
start = t.index('    def topic_versions = channel.topic("versions")')
end = t.index("    def ch_collated_versions = softwareVersionsToYAML(")
f.write_text(t[:start] + t[end:])
sub(wf, r"^    def ch_collated_versions = softwareVersionsToYAML\(ch_versions\.mix\(topic_versions\.versions_file\)\)\n\s*\.mix\(topic_versions_string\)\n",
    "    def ch_collated_versions = channel.topic('versions')\n        .toList()\n        .map { collected -> collectVersions(collected) }\n")

# Methods description: keep the template's empty tool citations
sub(wf, r"methodsDescriptionText\(ch_multiqc_custom_methods_description\)",
    "methodsDescriptionText(ch_multiqc_custom_methods_description, [:], [tool_citations: '', tool_bibliography: ''])")

# Completion handlers: same calls; PIPELINE_COMPLETION keeps its take: inputs

# Removing the copied code
for sw in ("utils_nextflow_pipeline", "utils_nfcore_pipeline"):
    shutil.rmtree(root / "subworkflows/nf-core" / sw)
mjf = root / "modules.json"
mj = mjf.read_text()
for sw in ("utils_nextflow_pipeline", "utils_nfcore_pipeline"):
    mj, n = re.subn(r'\n\s*"' + sw + r'": \{[^{}]*\},?', "", mj)
    assert n == 1, (sw, n)
mj = re.sub(r",(\s*\})", r"\1", mj)  # a trailing comma if the last entry went
json.loads(mj)
mjf.write_text(mj)
(root / "assets/sendmail_template.txt").unlink()

# nf-core lint still expects the sendmail template
y = root / ".nf-core.yml"
t = y.read_text()
entry = "    - assets/sendmail_template.txt\n"
if "lint: {}\n" in t:
    t = t.replace("lint: {}\n", "lint:\n  files_exist:\n" + entry + "  files_unchanged:\n" + entry)
else:
    assert "\nlint:\n" in t, "no lint: section"
    for key in ("files_exist", "files_unchanged"):
        if f"\n  {key}:\n" in t:
            t = t.replace(f"\n  {key}:\n", f"\n  {key}:\n" + entry, 1)
        else:
            t = t.replace("\nlint:\n", f"\nlint:\n  {key}:\n" + entry, 1)
y.write_text(t)
print("migrated", root)
