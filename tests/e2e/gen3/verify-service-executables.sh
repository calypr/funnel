#!/usr/bin/env bash
set -Eeuo pipefail
script_dir=$(cd "$(dirname "$0")" && pwd)
architecture=${FUNNEL_CI_BUILD_PLATFORM#linux/}
executable_header() {
  local deployment=$1 executable=$2
  if [[ "$executable" == python3 ]]; then
    kubectl -n "$NAMESPACE" exec "deployment/$deployment" -- python3 -c '
import sys
with open(sys.executable, "rb") as binary:
    sys.stdout.buffer.write(binary.read(20))
'
    return
  fi
  kubectl -n "$NAMESPACE" exec "deployment/$deployment" -- /bin/sh -c '
    executable=$1
    if [ "${executable#/}" = "$executable" ]; then executable=$(command -v "$executable"); fi
    head -c20 "$executable"
  ' sh "$executable"
}
while read -r deployment executable; do
  executable_header "$deployment" "$executable" | python3 "$script_dir/verify-elf.py" "$architecture" "$deployment:$executable"
done <<'EXECUTABLES'
arborist-deployment /go/src/github.com/uc-cdis/arborist/bin/arborist
indexd-deployment python3
fence-deployment python3
presigned-url-fence-deployment python3
gen3-workflow-deployment python3
gen3-workflow-dpop-deployment python3
revproxy-deployment nginx
EXECUTABLES
