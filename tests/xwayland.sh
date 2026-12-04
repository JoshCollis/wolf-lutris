#!/usr/bin/env bash
# Focused regression in a disposable container, with the real GoW init/launcher.
# This supplements, never replaces, run.sh and runtime-image.sh.
set -euo pipefail
image=${1:?Usage: bash tests/xwayland.sh TEST_IMAGE}
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
artifacts=${WOLF_LUTRIS_ARTIFACT_DIR:-"$root/artifacts"}
mkdir -p "$artifacts"
chmod 0777 "$artifacts"
artifacts=$(cd -- "$artifacts" && pwd)
docker image inspect "$image" --format 'Focused Xwayland image: {{.Id}}'
docker run --rm --network none --shm-size 256m --entrypoint bash \
    -e PUID=1000 -e PGID=1000 -e UNAME=lutris -e HOME=/home/retro \
    -e PYTHONDONTWRITEBYTECODE=1 \
    -v "$root/tests:/tests:ro" -v "$artifacts:/artifacts" "$image" /tests/container-entrypoint.sh \
    'install -d -m 0700 -o 1000 -g 1000 /home/retro/.cache/wolf-lutris-tests; exec gosu "$UNAME" env TMPDIR=/home/retro/.cache/wolf-lutris-tests python3 /tests/headless.py --xwayland-only --output /artifacts/xwayland.json'
python3 - "$artifacts/xwayland.json" <<'PY'
import json, sys
from pathlib import Path
report = json.loads(Path(sys.argv[1]).read_text())
assert report['status'] == 'pass' and len(report['cases']) == 11, report
print('Verified focused Xwayland artifact:', sys.argv[1])
PY
