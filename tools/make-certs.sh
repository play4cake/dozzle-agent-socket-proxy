#!/usr/bin/env bash
# Creates your own certificate for the hub and the agents. Run it once, then copy
# the same two files to every server.
# Usage: sudo tools/make-certs.sh docker|podman DIR
set -euo pipefail
[[ $# -eq 2 && ( "$1" == docker || "$1" == podman ) ]] || { sed -n '2,4s/^# //p' "$0" >&2; exit 1; }
[[ $EUID -eq 0 ]] || { echo "run it with sudo" >&2; exit 1; }
[[ ! -e "$2/dozzle_key.pem" ]] || { echo "$2/dozzle_key.pem already exists" >&2; exit 1; }
umask 077
mkdir -p "$2"; dir="$(cd "$2" && pwd)"
"$1" run --rm --network none -v "$dir:/out:z" docker.io/amir20/dozzle:v11 \
  generate-certs --cert-out /out/dozzle_cert.pem --key-out /out/dozzle_key.pem
chmod 600 "$dir"/dozzle_*.pem
echo "done: $dir/dozzle_cert.pem and dozzle_key.pem"
