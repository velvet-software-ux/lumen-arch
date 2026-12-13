#!/usr/bin/env bash
# One-shot rebranding pass: turns the upstream Caelestia tree into the Lumen tree.
# Kept in the repo so the provenance of every rename is auditable.
set -euo pipefail
cd "$(dirname "$0")/.."

files=$(find . -type f \( -name '*.qml' -o -name '*.cpp' -o -name '*.hpp' -o -name '*.txt' -o -name '*.cmake' -o -name '*.json' -o -name '*.sh' -o -name '*.qmltypes' \) -not -path './build/*')

sed -i \
    -e 's/\bCaelestia\./Lumen./g' \
    -e 's/\bimport Caelestia\b/import Lumen/g' \
    -e 's/\bcaelestia::/lumen::/g' \
    -e 's/namespace lumen\b/namespace lumen/g' \
    -e 's/\bcaelestia-/lumen-/g' \
    -e 's/"caelestia\./"lumen./g' \
    -e 's/lumen:refreshDevices/lumen:refreshDevices/g' \
    -e 's/lumen-drawers/lumen-drawers/g' \
    -e 's/\bCAELESTIA_LIB_DIR\b/LUMEN_LIB_DIR/g' \
    -e 's/\bCAELESTIA_VERSION\b/LUMEN_VERSION/g' \
    -e 's#/usr/lib/lumen#/usr/lib/lumen#g' \
    -e 's#quickshell/lumen#quickshell/lumen#g' \
    $files

# Config/state/data/cache directory names.
sed -i -e 's#/caelestia`#/lumen`#g' utils/Paths.qml
sed -i -e 's#u"/caelestia"_s#u"/lumen"_s#g' plugin/src/Caelestia/Config/common.cpp
sed -i -e 's#"/caelestia/lyrics"#"/lumen/lyrics"#g' plugin/src/Caelestia/Services/lyrics.cpp
sed -i -e 's#"/caelestia/imagecache"#"/lumen/imagecache"#g' plugin/src/Caelestia/Images/imagecacher.cpp

# The CLI is still Caelestia's for now; route every call through Paths.cli so a
# Lumen CLI can drop in later without touching module code.
sed -i -e 's/\["caelestia",/[Paths.cli,/g' services/*.qml

echo "rebrand done"
