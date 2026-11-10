#!/bin/bash
# Builds the HUD (Kyber) on this Mac and puts it in Applications. Takes a few minutes.
set -euo pipefail
cd "$(dirname "$0")/apps/hud"
./scripts/signing-identity.sh || echo "Couldn't set up a signing certificate. macOS may ask for permissions again after updates."
./scripts/bundle.sh
./scripts/install.sh
echo "HUD is on. Try: hud demo"
