#!/usr/bin/env bash
# EN: Creates your own certificate for the hub and the agents. Run it once, then copy
#   the same two files to every server.
#   Usage: sudo tools/make-certs.sh docker|podman DIR
# RU: Создаёт свой сертификат для хаба и агентов. Запустите один раз, потом скопируйте
#   те же два файла на каждый сервер.
#   Запуск: sudo tools/make-certs.sh docker|podman ПАПКА
set -euo pipefail
usage() {
  case ${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} in ru*) l=RU ;; *) l=EN ;; esac
  awk -v l="$l:" 'NR > 1 && !/^#/ {exit} /^# (EN|RU): / {on = $2 == l; sub(/(EN|RU): /, "")} on {sub(/^# ?/, ""); print}' "$0" >&2
  exit 1
}
[[ $# -eq 2 && ( "$1" == docker || "$1" == podman ) ]] || usage
[[ $EUID -eq 0 ]] || { echo "run it with sudo" >&2; exit 1; }
[[ ! -e "$2/dozzle_key.pem" ]] || { echo "$2/dozzle_key.pem already exists" >&2; exit 1; }
umask 077
mkdir -p "$2"; dir="$(cd "$2" && pwd)"
"$1" run --rm --network none -v "$dir:/out:z" docker.io/amir20/dozzle:v11 \
  generate-certs --cert-out /out/dozzle_cert.pem --key-out /out/dozzle_key.pem
chmod 600 "$dir"/dozzle_*.pem
echo "done: $dir/dozzle_cert.pem and dozzle_key.pem"
