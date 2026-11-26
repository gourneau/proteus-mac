#!/bin/bash
# Add the lines from proteus-scroll.aurora to the current Aurora Glass look.
#
# Aurora keeps the look in its preferences (com.gourneau.AuroraGlass,
# AuroraConfig.v1 -> lookScript) and would overwrite an edit made while it
# runs, so this quits it, edits, and reopens it. A backup of the preferences
# is written first. Running it again replaces the earlier lines.
set -euo pipefail
cd "$(dirname "$0")"
DOMAIN=com.gourneau.AuroraGlass
TMP="$(mktemp -d)"
BACKUP="$HOME/.config/karabiner/aurora-prefs-backup-$(date +%Y%m%d-%H%M%S).plist"

defaults export "$DOMAIN" "$BACKUP"
echo "backup  -> $BACKUP"

osascript -e "tell application id \"$DOMAIN\" to quit" || true
for _ in $(seq 1 20); do pgrep -x AuroraGlass >/dev/null || break; sleep 0.5; done
if pgrep -x AuroraGlass >/dev/null; then echo "Aurora did not quit; not editing." >&2; exit 1; fi

defaults export "$DOMAIN" "$TMP/in.plist"
/usr/bin/python3 -I - "$TMP/in.plist" "$TMP/out.plist" proteus-scroll.aurora <<'EOF'
import json, plistlib, sys
src, dst, binds = sys.argv[1:4]
p = plistlib.load(open(src, "rb"))
c = json.loads(p["AuroraConfig.v1"])
new = [l for l in open(binds).read().splitlines() if l.startswith("bind ")]
keep = [l for l in (c.get("lookScript") or "").splitlines() if "proteus" not in l.lower()]
c["lookScript"] = "\n".join(keep + ["# Proteus scroll mode (X on the controller): light rises and sinks"] + new)
p["AuroraConfig.v1"] = json.dumps(c, separators=(",", ":")).encode()
plistlib.dump(p, open(dst, "wb"))
print(f"look '{c.get('appliedPreset')}' lookScript:\n{c['lookScript']}")
EOF
defaults import "$DOMAIN" "$TMP/out.plist"
open -b "$DOMAIN"
rm -rf "$TMP"
echo "Aurora reopened."
