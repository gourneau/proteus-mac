#!/bin/bash
# Install the Proteus scroll-toggle setup into Karabiner-Elements.
#
#   ./install.sh            install / update (safe to run again)
#   ./install.sh --aurora   also add the rise-and-sink binds to the current
#                           Aurora Glass look (quits and reopens Aurora)
#
# KARABINER_JSON=/path/karabiner.json overrides the config it edits (for testing).
set -euo pipefail
cd "$(dirname "$0")"

KDIR="$HOME/.config/karabiner"
KJSON="${KARABINER_JSON:-$KDIR/karabiner.json}"

mkdir -p "$KDIR"
install -m 755 scripts/proteus-scroll-indicator.py "$KDIR/proteus-scroll-indicator.py"
echo "helper  -> $KDIR/proteus-scroll-indicator.py"

if [ -f "$KJSON" ]; then
  cp "$KJSON" "$KJSON.bak-$(date +%Y%m%d-%H%M%S)"
fi

/usr/bin/python3 -I - "$KJSON" karabiner/proteus-scroll-toggle.json karabiner/devices.json <<'EOF'
import json, os, sys
path, rule_file, dev_file = sys.argv[1:4]
cfg = json.load(open(path)) if os.path.exists(path) else {"profiles": [{"name": "Default profile", "selected": True}]}
prof = next((p for p in cfg["profiles"] if p.get("selected")), cfg["profiles"][0])

rules = prof.setdefault("complex_modifications", {}).setdefault("rules", [])
rules[:] = [r for r in rules if not r.get("description", "").startswith("Proteus:")]
rules.extend(json.load(open(rule_file))["rules"])

devs = prof.setdefault("devices", [])
for d in json.load(open(dev_file))["devices"]:
    devs[:] = [x for x in devs if x.get("identifiers") != d["identifiers"]]
    devs.append(d)

json.dump(cfg, open(path, "w"), indent=4, ensure_ascii=False)
print(f"karabiner -> {path} (profile '{prof['name']}')")
EOF

if [ "${1:-}" = "--aurora" ]; then
  ./aurora/apply.sh
fi
echo "done. Map a Proteus button to X in the Proteus app (HID mode); press it to toggle scroll."
