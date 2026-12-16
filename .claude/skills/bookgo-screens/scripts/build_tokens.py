#!/usr/bin/env python3
"""Generate _kit/tokens.css from docs/design/bookgo-tokens.json.

Run again after editing the tokens, so mockups never drift from them.
Usage (from the repo root): python3 .claude/skills/bookgo-screens/scripts/build_tokens.py
"""
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[4]
data = json.loads((root / "docs/design/bookgo-tokens.json").read_text("utf-8"))


def flatten(node, path=()):
    if "$value" in node:
        yield path, node["$value"]
        return
    for key, child in node.items():
        yield from flatten(child, path + (key,))


primitives = {".".join(p): v for p, v in flatten(data["primitives"])}


def resolve(value):
    return re.sub(r"\{([^}]+)\}", lambda m: primitives[m.group(1)], value)


lines = []
for group in ("semantic", "modes/light"):
    for path, value in flatten(data[group]):
        name = "--" + "-".join(path)
        if isinstance(value, dict):  # typography role
            v = {k: resolve(x) for k, x in value.items()}
            size = f"calc({v['fontSize']} * var(--text-scale, 1))"
            line = f"calc({v['lineHeight']} * var(--text-scale, 1))"
            lines.append(f"{name}: {v['fontWeight']} {size}/{line} '{v['fontFamily']}', system-ui, sans-serif;")
        else:
            lines.append(f"{name}: {resolve(value)};")

out = root / "docs/design/screens/_kit/tokens.css"
out.write_text(
    "/* Generated from docs/design/bookgo-tokens.json by build_tokens.py. Do not edit. */\n:root {\n  "
    + "\n  ".join(lines) + "\n}\n", "utf-8")
print(f"{out.relative_to(root)}: {len(lines)} tokens")
