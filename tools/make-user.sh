#!/usr/bin/env bash
# EN: Creates users.yml with one user for the Dozzle web page.
#   Usage: sudo tools/make-user.sh docker|podman NAME DATA_DIR
#     Docker: DATA_DIR is docker/hub/data, Podman: /opt/dozzle/data
#   The password is asked, or taken from DOZZLE_PASSWORD.
# RU: Создаёт users.yml с одним пользователем для веб-страницы Dozzle.
#   Запуск: sudo tools/make-user.sh docker|podman ИМЯ ПАПКА_ДАННЫХ
#     Docker: ПАПКА_ДАННЫХ - docker/hub/data, Podman: /opt/dozzle/data
#   Пароль спрашивается или берётся из DOZZLE_PASSWORD.
set -euo pipefail
usage() {
  case ${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} in ru*) l=RU ;; *) l=EN ;; esac
  awk -v l="$l:" 'NR > 1 && !/^#/ {exit} /^# (EN|RU): / {on = $2 == l; sub(/(EN|RU): /, "")} on {sub(/^# ?/, ""); print}' "$0" >&2
  exit 1
}
[[ $# -eq 3 && ( "$1" == docker || "$1" == podman ) ]] || usage
[[ $EUID -eq 0 ]] || { echo "run it with sudo" >&2; exit 1; }
engine="$1"; name="$2"; dir="$3"
[[ ! -e "$dir/users.yml" ]] || { echo "$dir/users.yml already exists, remove it first" >&2; exit 1; }
if [[ -z "${DOZZLE_PASSWORD:-}" ]]; then
  read -rsp "Password for $name: " DOZZLE_PASSWORD; echo
fi
bytes=$(printf %s "$DOZZLE_PASSWORD" | wc -c)
(( bytes >= 8 )) || { echo "the password is too short, use 8 characters or more" >&2; exit 1; }
(( bytes <= 72 )) || { echo "the password is $bytes bytes, bcrypt takes 72 at most" >&2; exit 1; }
umask 077
mkdir -p "$dir"
tmp="$(mktemp "$dir/.users.XXXXXX")"; trap 'rm -f "$tmp"' EXIT
# through stdin, so the password is not in the process list · через stdin, чтобы пароля не было в списке процессов
printf '%s\n' "$DOZZLE_PASSWORD" | "$engine" run --rm -i --network none docker.io/amir20/dozzle:v11 \
  generate "$name" --name "$name" > "$tmp"
grep -qE '^ +password: .{50,}' "$tmp" || { echo "Dozzle did not return a password hash" >&2; exit 1; }
mv "$tmp" "$dir/users.yml"
echo "done: $dir/users.yml"
