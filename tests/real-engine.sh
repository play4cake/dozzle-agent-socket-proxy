#!/usr/bin/env bash
# EN: Real test: the hub on one engine, the agent on the other, both on this machine.
#   Only for a throwaway machine (CI): it creates and removes containers, networks and units.
#   Usage: sudo env CI=true tests/real-engine.sh HUB_ENGINE AGENT_ENGINE   (docker podman | podman docker)
# RU: Настоящая проверка: хаб на одном движке, агент на другом, оба на этой машине.
#   Только для одноразовой машины (CI): создаёт и удаляет контейнеры, сети и юниты.
#   Запуск: sudo env CI=true tests/real-engine.sh ДВИЖОК_ХАБА ДВИЖОК_АГЕНТА   (docker podman | podman docker)
set -euo pipefail
usage() {
  case ${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} in ru*) l=RU ;; *) l=EN ;; esac
  awk -v l="$l:" 'NR > 1 && !/^#/ {exit} /^# (EN|RU): / {on = $2 == l; sub(/(EN|RU): /, "")} on {sub(/^# ?/, ""); print}' "$0" >&2
  exit 1
}
[[ "${CI:-}" == true && $EUID -eq 0 && $# -eq 2 ]] || usage
cd "$(dirname "$0")/.."
hub="$1"; agent="$2"
ip="$(ip -4 route get 192.0.2.1 | grep -oP 'src \K\S+')"
units=/etc/containers/systemd
password="$(head -c 12 /dev/urandom | base64)"
ok() { echo "ok    $*"; }
fail() { echo "FAIL  $*"; exit 1; }
diagnose() {
  local code=$?
  [[ $code -eq 0 ]] && return
  for e in docker podman; do
    echo "--- $e"; "$e" ps -a || true
    for c in $("$e" ps -a --format '{{.Names}}' | grep dozzle); do echo "--- $e $c"; "$e" logs --tail 30 "$c" 2>&1 || true; done
  done
  journalctl -n 40 --no-pager -u 'dozzle*' || true
}
trap diagnose EXIT

# EN: Docker sets the FORWARD policy to DROP, that also hits Podman ports on the same machine
# RU: Docker ставит политику FORWARD в DROP, это задевает и порты Podman на той же машине
iptables -P FORWARD ACCEPT
iptables -I DOCKER-USER -j ACCEPT
systemctl start podman.socket

start_agent() {
  if [[ $agent == docker ]]; then
    printf 'AGENT_IP=%s\nAGENT_NAME=server-1\n' "$ip" > docker/agent/.env
    [[ -z "${CERTS:-}" ]] || echo 'COMPOSE_FILE=compose.yaml:compose.certs.yaml' >> docker/agent/.env
    (cd docker/agent && docker compose up -d --wait)
  else
    mkdir -p /opt/dozzle-agent/data "$units"
    cp podman/agent/* "$units/"
    sed -i "s/127.0.0.1:7007:7007/$ip:7007:7007/" "$units/dozzle-agent.container"
    systemctl daemon-reload
    systemctl restart dozzle-agent-proxy dozzle-agent
  fi
}
start_hub() {
  if [[ $hub == docker ]]; then
    printf 'HUB_NAME=main\nDOZZLE_AGENTS=%s:7007|server-1\n' "$ip" > docker/hub/.env
    [[ -z "${CERTS:-}" ]] || echo 'COMPOSE_FILE=compose.yaml:compose.certs.yaml' >> docker/hub/.env
    (cd docker/hub && docker compose up -d --wait)
  else
    mkdir -p "$units"
    cp podman/hub/* "$units/"
    sed -i "s/^Environment=DOZZLE_REMOTE_AGENT=.*/Environment=DOZZLE_REMOTE_AGENT=$ip:7007|server-1/" "$units/dozzle.container"
    systemctl daemon-reload
    systemctl restart dozzle-proxy dozzle
  fi
}
check() { python3 tests/check_hub.py http://127.0.0.1:8080 admin "$password" chatty hello-from-chatty "$@"; }

echo "== a container that writes a line every second"
for e in docker podman; do
  "$e" run -d --name chatty --entrypoint sh docker.io/linuxserver/socket-proxy:latest \
    -c 'while :; do echo hello-from-chatty; sleep 1; done' >/dev/null
done

echo "== agent on $agent, hub on $hub"
hub_data=docker/hub/data; [[ $hub == podman ]] && hub_data=/opt/dozzle/data
DOZZLE_PASSWORD="$password" tools/make-user.sh "$hub" admin "$hub_data"
[[ $(stat -c %a "$hub_data/users.yml") == 600 ]] || fail "users.yml is readable for others"
start_agent
start_hub
check main server-1

echo "== the proxy only reads"
# EN: METHOD ADDRESS PATH -> HTTP code; the host can reach an internal network directly
# RU: МЕТОД АДРЕС ПУТЬ -> код HTTP; хост может обращаться к внутренней сети напрямую
request() {
  curl -s -o /dev/null -m 10 -w '%{http_code}' -X "$1" "http://$2:2375$3" || true
}
for pair in "$agent dozzle-agent-proxy" "$hub dozzle-proxy"; do
  read -r e c <<<"$pair"
  addr=$("$e" inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$c")
  for path in /_ping /version /info /containers/json /containers/chatty/json '/containers/chatty/logs?stdout=1&tail=1'; do
    code=$(request GET "$addr" "$path"); [[ $code == 200 ]] || fail "$c GET $path: $code, expected 200"
  done
  ok "$c: reading works"
  for path in /images/json /networks /volumes /secrets /containers/chatty/top /containers/chatty/export \
              '/containers/chatty/archive?path=/etc' /containers/chatty/attach/ws; do
    code=$(request GET "$addr" "$path"); [[ $code == 403 ]] || fail "$c GET $path: $code, expected 403"
  done
  for path in /containers/chatty/stop /containers/chatty/restart /containers/chatty/kill /containers/chatty/exec /containers/create; do
    code=$(request POST "$addr" "$path"); [[ $code == 403 ]] || fail "$c POST $path: $code, expected 403"
  done
  code=$(request DELETE "$addr" '/containers/chatty?force=1'); [[ $code == 403 ]] || fail "$c DELETE: $code, expected 403"
  ok "$c: everything else is refused"
  [[ $("$e" inspect -f '{{.State.Running}}' chatty) == true ]] || fail "chatty was stopped"
done

echo "== ports"
listen="$(ss -Hltn | awk '{print $4}')"
! grep -q ':2375$' <<<"$listen" || fail "port 2375 is open on the host"
[[ "$(grep ':7007$' <<<"$listen")" == "$ip:7007" ]] || fail "7007 listens on something else: $(grep ':7007$' <<<"$listen")"
ok "2375 is closed, 7007 listens only on the given address"

echo "== own certificate"
certs="$(mktemp -d)"
tools/make-certs.sh "$agent" "$certs"
put_certs() { # ENGINE agent|hub: the same commands as in README · ДВИЖОК agent|hub: те же команды, что в README
  local name=dozzle dir=/etc/dozzle-certs
  [[ $2 == agent ]] && name=dozzle-agent
  [[ $1 == docker ]] && dir="docker/$2/certs"
  install -d -m 700 "$dir"
  install -m 600 "$certs/dozzle_cert.pem" "$certs/dozzle_key.pem" "$dir/"
  if [[ $1 == podman ]]; then
    mkdir -p "$units/$name.container.d"
    cp podman/10-certs.conf "$units/$name.container.d/"
  fi
}
put_certs "$agent" agent
CERTS=1 start_agent
if [[ $hub == docker ]]; then
  (cd docker/hub && docker compose up -d --wait --force-recreate dozzle)
else
  systemctl restart dozzle
fi
WATCH=45 check main
ok "a hub without the certificate does not see the agent"
put_certs "$hub" hub
CERTS=1 start_hub
check main server-1
ok "with the certificate on both sides it works"

echo "== remove Podman units like in README"
if [[ $agent == podman ]]; then
  systemctl stop dozzle-agent dozzle-agent-proxy dozzle-agent-network dozzle-agent-internal-network
  rm -r "$units"/dozzle-agent*
  systemctl daemon-reload
  podman network rm -f dozzle-agent dozzle-agent-internal
else
  systemctl stop dozzle dozzle-proxy dozzle-network dozzle-internal-network
  (cd "$units" && rm -r dozzle.* dozzle-proxy.container dozzle-internal.network)
  systemctl daemon-reload
  podman network rm -f dozzle dozzle-internal
fi
if find "$units" -name 'dozzle*' | grep .; then fail "files left in $units"; fi
if podman ps -a --format '{{.Names}}' | grep dozzle; then fail "containers left"; fi
if podman network ls --format '{{.Name}}' | grep dozzle; then fail "networks left"; fi
ok "nothing left"
echo "== all good: hub on $hub, agent on $agent"
