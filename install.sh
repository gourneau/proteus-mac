#!/bin/bash
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 Joshua Gourneau
#
# Merge the Proteus rule and device settings into Karabiner's config.
# Backs it up first; safe to run again. KARABINER_JSON=path overrides the target.
set -euo pipefail
cd "$(dirname "$0")"
K="${KARABINER_JSON:-$HOME/.config/karabiner/karabiner.json}"
[ -f "$K" ] && cp "$K" "$K.bak-$(date +%Y%m%d-%H%M%S)"

/usr/bin/python3 -I - "$K" <<'EOF'
import json, os, sys
path = sys.argv[1]
cfg = json.load(open(path)) if os.path.exists(path) else {"profiles": [{"name": "Default profile", "selected": True}]}
prof = next((p for p in cfg["profiles"] if p.get("selected")), cfg["profiles"][0])

rules = prof.setdefault("complex_modifications", {}).setdefault("rules", [])
rules[:] = [r for r in rules if not r.get("description", "").startswith("Proteus:")]
rules += json.loads(open("karabiner/proteus-scroll-toggle.json").read().replace("$HOME", os.environ["HOME"]))["rules"]

devs = prof.setdefault("devices", [])
for d in json.load(open("karabiner/devices.json"))["devices"]:
    devs[:] = [x for x in devs if x.get("identifiers") != d["identifiers"]] + [d]

json.dump(cfg, open(path, "w"), indent=4, ensure_ascii=False)
print("updated", path)
EOF
