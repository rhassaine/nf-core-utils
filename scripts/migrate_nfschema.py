"""Apply the "Parameter help, summary and validation" section of the template-utilities guide
(nf-core/nf-core-utils#145 @ 5e0b839) to a pipeline already migrated with migrate.py.

Usage: python3 migrate_nfschema.py <pipeline dir> <short name>

Replaces the UTILS_NFSCHEMA_PLUGIN call in PIPELINE_INITIALISATION with the guide's direct
plugin/nf-schema calls, then removes the subworkflow and its modules.json entry.
"""

import pathlib
import re
import shutil
import sys

root, short = pathlib.Path(sys.argv[1]), sys.argv[2]
local = root / f"subworkflows/local/utils_nfcore_{short}_pipeline/main.nf"
s = local.read_text()

# includes: drop the wrapper, make sure the three nf-schema functions are included once
s, n = re.subn(r"^include \{ UTILS_NFSCHEMA_PLUGIN +\} from '\.\./\.\./nf-core/utils_nfschema_plugin'\n", "", s, flags=re.M)
assert n == 1, "wrapper include not found"
for fn in ("paramsHelp", "paramsSummaryLog", "validateParameters"):
    if not re.search(rf"^include \{{ *{fn} *\}} from 'plugin/nf-schema'", s, re.M):
        s = re.sub(r"^(include \{ paramsSummaryMap +\} from 'plugin/nf-schema'\n)", rf"\1include {{ {fn} }} from 'plugin/nf-schema'\n", s, count=1, flags=re.M)
        assert fn in s, f"could not add include for {fn}"

# the call: the guide's "after" block, verbatim apart from indentation
call = re.compile(r"^( *)UTILS_NFSCHEMA_PLUGIN *\(\n(?:.*\n)*?\1\)\n", re.M)
m = call.search(s)
assert m, "UTILS_NFSCHEMA_PLUGIN call not found"
args = re.findall(r"^\s*([\w.]+|null),?$", m.group(0), re.M)
# the guide's block reads these names; they must be what the call passed
for name in ("validate_params", "help", "help_full", "show_hidden", "before_text", "after_text", "command"):
    assert name in args, f"call does not pass {name}: {args}"
assert args[2] == "null", f"a parameters schema is passed ({args[2]}): the guide says to pass it on"
# template 4.2.x passes a 10th input, cli_typecast; null keeps nf-schema's default, as validateParameters() does
assert len(args) == 9 or args[9] == "null", f"cli_typecast is set ({args[9]}): pass it as cast_cli_params"
ind = m.group(1)
after = """if (help || help_full) {
    log.info(paramsHelp(
        [
            beforeText: before_text,
            afterText: after_text,
            command: command,
            showHidden: show_hidden,
            fullHelp: help_full,
        ],
        (help instanceof String && help != "true") ? help : "",
    ))
    System.exit(0)
}

log.info(before_text)
log.info(paramsSummaryLog(workflow))
log.info(after_text)

if (validate_params) {
    validateParameters()
}
"""
block = "".join(f"{ind}{line}\n" if line else "\n" for line in after.splitlines())
s = s[: m.start()] + block + s[m.end():]
local.write_text(s)

# the subworkflow and its modules.json entry
shutil.rmtree(root / "subworkflows/nf-core/utils_nfschema_plugin")
mj = root / "modules.json"
t = mj.read_text()
t2, n = re.subn(r',?\n\s*"utils_nfschema_plugin": \{[^{}]*\}', "", t)
assert n == 1, "modules.json entry not found"
mj.write_text(t2)
print(f"migrated {local.relative_to(root)}: wrapper call replaced, subworkflow removed")
