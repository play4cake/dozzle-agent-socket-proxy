<p align="center"><img src="docs/banner.png" alt="dozzle-agent-socket-proxy" width="100%"></p>

<p align="center"><a href="#english">🇬🇧 English</a> · <a href="#russian">🇷🇺 Русский</a></p>

<p align="center">
  <a href="https://github.com/play4cake/dozzle-agent-socket-proxy/releases"><img src="https://img.shields.io/github/v/release/play4cake/dozzle-agent-socket-proxy?style=flat-square&amp;color=7cc4ff&amp;labelColor=231b4a" alt="Release"></a>
  <a href="https://github.com/play4cake/dozzle-agent-socket-proxy/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/play4cake/dozzle-agent-socket-proxy/ci.yml?branch=main&amp;label=CI&amp;style=flat-square&amp;labelColor=231b4a" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/play4cake/dozzle-agent-socket-proxy?style=flat-square&amp;color=a99be0&amp;labelColor=231b4a" alt="License: MIT"></a>
  <img src="docs/badges/docker.svg" alt="Docker with compose">
  <img src="docs/badges/podman-quadlet.svg" alt="Podman 5 with Quadlet">
  <img src="docs/badges/dozzle.svg" alt="Dozzle v11">
  <img src="docs/badges/read-only-socket.svg" alt="The socket is behind a read-only proxy">
</p>

<a id="contents"></a>

## 📖 Contents · Содержание

| 🇬🇧 English | 🇷🇺 Русский |
| --- | --- |
| [🪵 dozzle-agent-socket-proxy](#english) | [🪵 dozzle-agent-socket-proxy](#russian) |
| [🧩 How it works](#en-how-it-works) | [🧩 Как это работает](#ru-how-it-works) |
| [📦 What you need](#en-what-you-need) | [📦 Что нужно](#ru-what-you-need) |
| [🐳 With Docker](#en-docker) | [🐳 С Docker](#ru-docker) |
| [🦭 With Podman](#en-podman) | [🦭 С Podman](#ru-podman) |
| [🦭 With Podman compose](#en-podman-compose) | [🦭 С Podman compose](#ru-podman-compose) |
| [🐳 With Docker, without compose](#en-docker-run) | [🐳 С Docker без compose](#ru-docker-run) |
| [🦭 With Podman, without Quadlet](#en-podman-run) | [🦭 С Podman без Quadlet](#ru-podman-run) |
| [🔑 Your own certificate](#en-certificate) | [🔑 Свой сертификат](#ru-certificate) |
| [🔒 Safety](#en-safety) | [🔒 Безопасность](#ru-safety) |
| [🧹 Update and remove](#en-remove) | [🧹 Обновить и удалить](#ru-remove) |
| [❓ Problems](#en-problems) | [❓ Если что-то не так](#ru-problems) |
| [📄 License](#en-license) | [📄 Лицензия](#ru-license) |

<a id="english"></a>

# 🪵 dozzle-agent-socket-proxy

Several servers, and you want the logs of all containers on one page? [Dozzle](https://github.com/amir20/dozzle) can do it: one hub with the web page and a small agent on every other server.

Normally each agent gets the Docker socket, and the socket is the same as root. Here the agent never sees it. A tiny [socket proxy](https://github.com/linuxserver/docker-socket-proxy) stands in between and answers only read requests: list, stats, logs, events. Stop, exec, create and delete get `403`.

There are ready files for **Docker** (compose) and **Podman** (Quadlet). You can mix them: a Docker hub shows Podman servers and the other way round.

| | |
|---|---|
| 🪵 **Shows** | live logs, stats and events of all containers from all servers on one Dozzle page |
| 🛡️ **Socket** | only the proxy has it; the agent and the hub can read and nothing else |
| 🔒 **Network** | the agent listens on one private address, port 7007; the proxy port is not published |
| 🔑 **Access** | a login on the page; your own certificate between the hub and the agents if you want |
| 🧪 **Tested** | every change on real Docker and Podman in CI |

<a id="en-how-it-works"></a>
## 🧩 How it works

<p align="center"><img src="docs/how-it-works.png" alt="How it works: the browser opens the hub through a reverse proxy, the hub reads agents over a private network, every agent reads its server through a read-only socket proxy" width="100%"></p>

<details><summary>The same as a small diagram</summary>

```mermaid
flowchart LR
  you(["🧑 browser"]) -->|"HTTPS, login"| hub["Dozzle hub"]
  hub -->|"VPN or LAN, port 7007"| agent["Dozzle agent"]
  subgraph server["every other server"]
    agent -->|"internal network"| proxy["socket proxy<br>read only"]
    proxy --> sock[("docker.sock")]
  end
```

</details>

The hub reads its own containers through the same kind of proxy.

> ℹ️ The Dozzle docs say that an agent can't be used with a socket proxy. It does work: the agent reads the usual `DOCKER_HOST` variable. But the Dozzle authors don't support this, so a future version may break it. Every change here is tested on real Docker and Podman in CI, and the files stay on the major version `v11`.

<p align="center"><img src="docs/terminal-tests.png" alt="Terminal: the CI test with a Docker hub and a Podman agent, all checks are ok" width="100%"><br><sub>What <code>tests/real-engine.sh</code> prints in CI (only for a throwaway machine). Lines that start with a host ID are cut out.</sub></p>

<a id="en-what-you-need"></a>
## 📦 What you need

- Docker with the compose plugin, or Podman 5 or newer (rootful, systemd)
- a private network between the servers: WireGuard, Tailscale or a LAN
- for the hub: a reverse proxy with HTTPS (Caddy, nginx, Traefik) if you open the page from the internet

<a id="en-docker"></a>
## 🐳 With Docker

**1. On every server except the hub:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy/docker/agent
cp .env.example .env
nano .env
sudo docker compose up -d --wait
```

In `.env`:

- `AGENT_IP`: the private address of this server.
- `AGENT_NAME`: its name in the Dozzle menu.

**2. On the hub:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo tools/make-user.sh docker admin docker/hub/data
cd docker/hub
cp .env.example .env
nano .env
sudo docker compose up -d --wait
```

- `make-user.sh` creates the user `admin` for the page and asks for a password.
- `DOZZLE_AGENTS` in `.env`: the list of your agents.

The page is on `http://127.0.0.1:8080` of the hub. Point your reverse proxy there.

Already have a Dozzle? Skip the hub and add one variable to yours:

```yaml
DOZZLE_REMOTE_AGENT: 10.8.0.2:7007|server-1,10.8.0.3:7007|server-2
```

<a id="en-podman"></a>
## 🦭 With Podman

**1. On every server except the hub:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo systemctl enable --now podman.socket
sudo mkdir -p /opt/dozzle-agent/data /etc/containers/systemd
sudo cp podman/agent/* /etc/containers/systemd/
sudo nano /etc/containers/systemd/dozzle-agent.container
sudo systemctl daemon-reload
sudo systemctl start dozzle-agent
```

In `dozzle-agent.container` edit the two places marked `CHANGE`: the private address of this server and its name in the Dozzle menu.

**2. On the hub:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo systemctl enable --now podman.socket
sudo tools/make-user.sh podman admin /opt/dozzle/data
sudo mkdir -p /etc/containers/systemd
sudo cp podman/hub/* /etc/containers/systemd/
sudo nano /etc/containers/systemd/dozzle.container
sudo systemctl daemon-reload
sudo systemctl start dozzle
```

- `make-user.sh` creates the user `admin` for the page and asks for a password.
- `DOZZLE_REMOTE_AGENT` in `dozzle.container`: the list of your agents.

The units start by themselves after a reboot.

<p align="center"><img src="docs/terminal-agent.svg" alt="Terminal: the agent is started with Podman, only the private address listens on 7007, the proxy answers 200 to reading and 403 to a stop" width="100%"><br><sub>The agent, with a check: reading gives 200, a stop gives 403.</sub></p>

<p align="center"><img src="docs/terminal-hub.png" alt="Terminal: a user for the page, two agents in the hub unit, both services are active, without a login the answer is 401" width="100%"><br><sub>The hub: without a login the logs are refused.</sub></p>

<a id="en-podman-compose"></a>
## 🦭 With Podman compose

The same compose files plus `compose.podman.yaml`: the proxy reads the Podman socket instead of the Docker one. `podman compose` runs docker-compose or podman-compose, whichever is installed.

```sh
sudo systemctl enable --now podman.socket
cd dozzle-agent-socket-proxy/docker/agent
cp .env.example .env
nano .env
echo COMPOSE_FILE=compose.yaml:compose.podman.yaml >> .env
sudo podman compose up -d
```

- On the hub use `docker/hub` instead of `docker/agent` and make the user first: `sudo tools/make-user.sh podman admin docker/hub/data`.
- For your own certificate add `:compose.certs.yaml` to the end of the `COMPOSE_FILE` line.

<a id="en-docker-run"></a>
## 🐳 With Docker, without compose

**1. On every server except the hub** (change the address and the name):

```sh
sudo docker network create dozzle-agent
sudo docker network create --internal dozzle-agent-internal
sudo docker run -d --name dozzle-agent-proxy --restart unless-stopped --network dozzle-agent-internal \
  -e CONTAINERS=1 -e ALLOW_LOGS=1 -e EVENTS=1 -e INFO=1 -e VERSION=1 -e PING=1 \
  -e POST=0 -e ALLOW_START=0 -e ALLOW_STOP=0 -e ALLOW_RESTARTS=0 -e DISABLE_IPV6=1 -e LOG_LEVEL=warning \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  --read-only --tmpfs /run --security-opt no-new-privileges --memory 64m \
  --health-cmd "wget -qO- http://127.0.0.1:2375/_ping >/dev/null 2>&1 || exit 1" \
  --health-interval 30s --health-timeout 5s --health-retries 3 --health-start-period 15s \
  --log-opt max-size=2m --log-opt max-file=3 \
  docker.io/linuxserver/socket-proxy:latest
sudo docker create --name dozzle-agent --restart unless-stopped --network dozzle-agent-internal \
  -p 10.8.0.2:7007:7007 \
  -e DOCKER_HOST=tcp://dozzle-agent-proxy:2375 -e DOZZLE_HOSTNAME=server-1 \
  -e DOZZLE_ENABLE_ACTIONS=false -e DOZZLE_ENABLE_SHELL=false -e DOZZLE_NO_ANALYTICS=true \
  -v /opt/dozzle-agent/data:/data \
  --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges --memory 128m \
  --log-opt max-size=2m --log-opt max-file=3 \
  docker.io/amir20/dozzle:v11 agent
sudo docker network connect dozzle-agent dozzle-agent
sudo docker start dozzle-agent
```

**2. On the hub** (put the list of your agents into `DOZZLE_REMOTE_AGENT`; `make-user.sh` asks for a password):

```sh
sudo tools/make-user.sh docker admin /opt/dozzle/data
sudo docker network create dozzle
sudo docker network create --internal dozzle-internal
sudo docker run -d --name dozzle-proxy --restart unless-stopped --network dozzle-internal \
  -e CONTAINERS=1 -e ALLOW_LOGS=1 -e EVENTS=1 -e INFO=1 -e VERSION=1 -e PING=1 \
  -e POST=0 -e ALLOW_START=0 -e ALLOW_STOP=0 -e ALLOW_RESTARTS=0 -e DISABLE_IPV6=1 -e LOG_LEVEL=warning \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  --read-only --tmpfs /run --security-opt no-new-privileges --memory 64m \
  --health-cmd "wget -qO- http://127.0.0.1:2375/_ping >/dev/null 2>&1 || exit 1" \
  --health-interval 30s --health-timeout 5s --health-retries 3 --health-start-period 15s \
  --log-opt max-size=2m --log-opt max-file=3 \
  docker.io/linuxserver/socket-proxy:latest
sudo docker create --name dozzle --restart unless-stopped --network dozzle-internal \
  -p 127.0.0.1:8080:8080 \
  -e "DOZZLE_REMOTE_HOST=tcp://dozzle-proxy:2375|main" \
  -e "DOZZLE_REMOTE_AGENT=10.8.0.2:7007|server-1,10.8.0.3:7007|server-2" \
  -e DOZZLE_AUTH_PROVIDER=simple -e DOZZLE_ENABLE_ACTIONS=false -e DOZZLE_ENABLE_SHELL=false -e DOZZLE_NO_ANALYTICS=true \
  -v /opt/dozzle/data:/data --security-opt no-new-privileges \
  --log-opt max-size=2m --log-opt max-file=3 \
  docker.io/amir20/dozzle:v11
sudo docker network connect dozzle dozzle
sudo docker start dozzle
```

- The Dozzle containers are created on the internal network and get the outside one before the start. The proxy stays only on the internal network, so it is never reachable from outside.
- The Dozzle image has no shell and no built-in health check, and `docker run` can set a health check only through a shell, so `dozzle-agent` and `dozzle` have none. Check `docker logs dozzle-agent` ("Agent listening"), or use compose, where it is set.
- Your own certificate: add `-v /etc/dozzle-certs/dozzle_cert.pem:/dozzle_cert.pem:ro -v /etc/dozzle-certs/dozzle_key.pem:/dozzle_key.pem:ro` to the agents and the hub.

<a id="en-podman-run"></a>
## 🦭 With Podman, without Quadlet

The same as with Docker, three differences: the Podman socket, `label=disable` for the proxy on SELinux, and both networks at once:

```sh
sudo systemctl enable --now podman.socket
sudo podman network create dozzle-agent
sudo podman network create --internal dozzle-agent-internal
sudo podman run -d --name dozzle-agent-proxy --restart unless-stopped --network dozzle-agent-internal \
  -e CONTAINERS=1 -e ALLOW_LOGS=1 -e EVENTS=1 -e INFO=1 -e VERSION=1 -e PING=1 \
  -e POST=0 -e ALLOW_START=0 -e ALLOW_STOP=0 -e ALLOW_RESTARTS=0 -e DISABLE_IPV6=1 -e LOG_LEVEL=warning \
  -v /run/podman/podman.sock:/var/run/docker.sock:ro --security-opt label=disable \
  --read-only --tmpfs /run --security-opt no-new-privileges --memory 64m \
  --health-cmd "wget -qO- http://127.0.0.1:2375/_ping >/dev/null 2>&1 || exit 1" \
  --health-interval 30s --health-timeout 5s --health-retries 3 --health-start-period 15s \
  docker.io/linuxserver/socket-proxy:latest
sudo podman run -d --name dozzle-agent --restart unless-stopped \
  --network dozzle-agent --network dozzle-agent-internal \
  -p 10.8.0.2:7007:7007 \
  -e DOCKER_HOST=tcp://dozzle-agent-proxy:2375 -e DOZZLE_HOSTNAME=server-1 \
  -e DOZZLE_ENABLE_ACTIONS=false -e DOZZLE_ENABLE_SHELL=false -e DOZZLE_NO_ANALYTICS=true \
  -v /opt/dozzle-agent/data:/data:Z \
  --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges --memory 128m \
  --health-cmd '["/dozzle","healthcheck"]' --health-interval 30s --health-timeout 5s --health-retries 3 \
  docker.io/amir20/dozzle:v11 agent
```

- The hub is the same with the names `dozzle-proxy`, `dozzle`, `dozzle-internal`, the port `127.0.0.1:8080:8080`, the variables `DOZZLE_REMOTE_HOST`, `DOZZLE_REMOTE_AGENT`, `DOZZLE_AUTH_PROVIDER=simple` and the folder `/opt/dozzle/data`.
- The image has no shell, so the health check is in the JSON form.
- `--restart` does not survive a reboot of the host by itself: use Quadlet above for that, or enable `podman-restart.service`.

<a id="en-certificate"></a>
## 🔑 Your own certificate

The hub and the agents talk over TLS, but the certificate is built into the Dozzle image and is **the same for everyone**. Anyone who can reach port 7007 can connect with their own Dozzle. A private address protects you from the internet. Your own certificate also protects you inside the private network.

<p align="center"><img src="docs/certificates.png" alt="With the built-in certificate any Dozzle in the private network connects to the agent, with your own only your hub does" width="100%"></p>

Make it once, on any server, in the folder of this repository. With Docker:

```sh
sudo tools/make-certs.sh docker ./certs
```

With Podman:

```sh
sudo tools/make-certs.sh podman ./certs
```

Copy the same two files to the `certs` folder of this repository on the hub and on every agent. Then run the commands below on each server. They also make the files belong to root, the agent can't read them otherwise.

- **Docker.** On the hub use `docker/hub` instead of `docker/agent`:
  ```sh
  sudo install -d -m 700 docker/agent/certs
  sudo install -m 600 certs/dozzle_cert.pem certs/dozzle_key.pem docker/agent/certs/
  cd docker/agent
  echo 'COMPOSE_FILE=compose.yaml:compose.certs.yaml' >> .env
  sudo docker compose up -d --wait
  ```
- **Podman.** On the hub use `dozzle` instead of `dozzle-agent`:
  ```sh
  sudo install -d -m 700 /etc/dozzle-certs
  sudo install -m 600 certs/dozzle_cert.pem certs/dozzle_key.pem /etc/dozzle-certs/
  sudo mkdir -p /etc/containers/systemd/dozzle-agent.container.d
  sudo cp podman/10-certs.conf /etc/containers/systemd/dozzle-agent.container.d/
  sudo systemctl daemon-reload
  sudo systemctl restart dozzle-agent
  ```

After that an agent does not answer a hub without your certificate. `dozzle_key.pem` is a secret, don't publish it. The certificate is valid for five years, then make a new one.

<a id="en-safety"></a>
## 🔒 Safety

<p align="center"><img src="docs/proxy-rules.png" alt="Requests to the proxy: ping, version, info, list, inspect and logs get 200; stop, restart, kill, exec, create, delete, export, images, networks, volumes and secrets get 403" width="100%"></p>

- **Never open port 7007 to the internet.** Set the private address, not `0.0.0.0`. Docker opens published ports past `ufw`, so a firewall rule may not help.
- **The proxy port 2375 is not published.** It lives in an internal network where only the proxy and Dozzle are. Programs on the server itself can still reach it, so this setup is not for servers with users you don't trust.
- **Read-only is not harmless.** Logs can hold private data. A read request to the proxy also shows the environment variables of containers, and passwords are often there. So don't connect other containers to the `internal` network.
- The agent has no Linux capabilities, its file system is read-only, memory is limited.
- Actions and shell in Dozzle are off, the proxy would refuse them anyway. Analytics are off too.
- The page asks for a login. The password is stored as a bcrypt hash in `users.yml`, only root can read it.

<a id="en-remove"></a>
## 🧹 Update and remove

| | Docker, in the folder with `compose.yaml` | Podman |
|---|---|---|
| Update | `sudo docker compose pull && sudo docker compose up -d` | `sudo podman auto-update` |
| Stop and remove | `sudo docker compose down` | see below |

Update the hub and the agents together, so they have the same version.

Remove the Podman agent:

```sh
sudo systemctl stop dozzle-agent dozzle-agent-proxy dozzle-agent-network dozzle-agent-internal-network
sudo rm -r /etc/containers/systemd/dozzle-agent*
sudo systemctl daemon-reload
sudo podman network rm -f dozzle-agent dozzle-agent-internal
```

For the Podman hub:

```sh
sudo systemctl stop dozzle dozzle-proxy dozzle-network dozzle-internal-network
cd /etc/containers/systemd
sudo rm -r dozzle.* dozzle-proxy.container dozzle-internal.network
sudo systemctl daemon-reload
sudo podman network rm -f dozzle dozzle-internal
```

Users and settings of Dozzle stay in `/opt/dozzle` and `/opt/dozzle-agent`, the certificate in `/etc/dozzle-certs`. Delete them yourself if you don't need them.

<a id="en-problems"></a>
## ❓ Problems

- 🔌 **The hub does not show a server.** Check the port from the hub: `nc -vz 10.8.0.2 7007`. The hub looks for lost agents every 30 seconds, so wait a little. With your own certificate both sides need the same files.
- 📭 **The containers are there, but no logs.** The proxy needs `ALLOW_LOGS=1`. Other socket proxies may not need it.
- 🔁 **The agent does not start after a reboot.** The VPN address is not there yet. Docker: run `sudo systemctl edit docker` and add `[Unit]` and `After=wg-quick@wg0.service`. Podman: add the same `After=` to `dozzle-agent.container`.
- 📁 **`/tmp` errors.** The agent needs a writable `/tmp`, keep the `tmpfs` line.
- 👯 **One server instead of two.** Cloned virtual machines can have the same Docker ID, and Dozzle takes them for one host. Stop Docker on the clone, delete `/var/lib/docker/engine-id` and start it again. With Podman the same happens when two servers have the same host name: change it, or add `Environment=DOZZLE_HOST_ID=unique-name` to `dozzle-agent.container`.

Found a bug? Open an [issue](https://github.com/play4cake/dozzle-agent-socket-proxy/issues), but remove addresses and private names from the logs.

<a id="en-license"></a>
## 📄 License

[MIT](LICENSE). Dozzle and the socket proxy are separate projects with their own licenses. This repository only has settings for them.

<p align="right"><a href="#contents">⬆️ Contents</a></p>

---

<a id="russian"></a>

# 🪵 dozzle-agent-socket-proxy

Несколько серверов, а логи всех контейнеров хочется видеть на одной странице? [Dozzle](https://github.com/amir20/dozzle) так умеет: один хаб с веб-страницей и маленький агент на каждом другом сервере.

Обычно агенту отдают сокет Docker, а доступ к сокету равен правам root. Здесь агент его не видит. Между ними стоит крошечный [прокси сокета](https://github.com/linuxserver/docker-socket-proxy), который отвечает только на чтение: список, нагрузка, логи, события. На остановку, exec, создание и удаление он отвечает `403`.

Есть готовые файлы для **Docker** (compose) и **Podman** (Quadlet). Их можно смешивать: хаб на Docker показывает серверы с Podman, и наоборот.

| | |
|---|---|
| 🪵 **Показывает** | живые логи, нагрузку и события всех контейнеров со всех серверов на одной странице Dozzle |
| 🛡️ **Сокет** | есть только у прокси; агент и хаб могут читать, и больше ничего |
| 🔒 **Сеть** | агент слушает один частный адрес, порт 7007; порт прокси не публикуется |
| 🔑 **Доступ** | вход по паролю на странице; при желании свой сертификат между хабом и агентами |
| 🧪 **Проверено** | каждое изменение на настоящих Docker и Podman в CI |

<a id="ru-how-it-works"></a>
## 🧩 Как это работает

<p align="center"><img src="docs/how-it-works.png" alt="Как работает: браузер открывает хаб через обратный прокси, хаб читает агентов по частной сети, каждый агент читает свой сервер через прокси сокета только для чтения" width="100%"><br><sub>Схема (подписи на английском)</sub></p>

<details><summary>То же маленькой схемой</summary>

```mermaid
flowchart LR
  you(["🧑 браузер"]) -->|"HTTPS, вход по паролю"| hub["хаб Dozzle"]
  hub -->|"VPN или LAN, порт 7007"| agent["агент Dozzle"]
  subgraph server["каждый другой сервер"]
    agent -->|"внутренняя сеть"| proxy["прокси сокета<br>только чтение"]
    proxy --> sock[("docker.sock")]
  end
```

</details>

Свои контейнеры хаб читает через такой же прокси.

> ℹ️ В документации Dozzle написано, что агент нельзя использовать с прокси сокета. На деле это работает: агент читает обычную переменную `DOCKER_HOST`. Но авторы Dozzle такую схему не поддерживают, и будущая версия может её сломать. Каждое изменение здесь проверяется в CI на настоящих Docker и Podman, а в файлах указана мажорная версия `v11`.

<p align="center"><img src="docs/terminal-tests.png" alt="Терминал: тест в CI с хабом на Docker и агентом на Podman, все проверки прошли" width="100%"><br><sub>Что печатает <code>tests/real-engine.sh</code> в CI (только для одноразовой машины). Строки с ID хоста вырезаны.</sub></p>

<a id="ru-what-you-need"></a>
## 📦 Что нужно

- Docker с плагином compose или Podman 5 и новее (от root, с systemd)
- частная сеть между серверами: WireGuard, Tailscale или LAN
- для хаба: обратный прокси с HTTPS (Caddy, nginx, Traefik), если открываете страницу из интернета

<a id="ru-docker"></a>
## 🐳 С Docker

**1. На каждом сервере, кроме хаба:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy/docker/agent
cp .env.example .env
nano .env
sudo docker compose up -d --wait
```

В `.env`:

- `AGENT_IP`: частный адрес этого сервера.
- `AGENT_NAME`: его имя в меню Dozzle.

**2. На хабе:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo tools/make-user.sh docker admin docker/hub/data
cd docker/hub
cp .env.example .env
nano .env
sudo docker compose up -d --wait
```

- `make-user.sh` создаёт для страницы пользователя `admin` и спрашивает пароль.
- `DOZZLE_AGENTS` в `.env`: список ваших агентов.

Страница открывается на хабе по адресу `http://127.0.0.1:8080`. Направьте туда обратный прокси.

Dozzle уже есть? Хаб не нужен, добавьте в свой одну переменную:

```yaml
DOZZLE_REMOTE_AGENT: 10.8.0.2:7007|server-1,10.8.0.3:7007|server-2
```

<a id="ru-podman"></a>
## 🦭 С Podman

**1. На каждом сервере, кроме хаба:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo systemctl enable --now podman.socket
sudo mkdir -p /opt/dozzle-agent/data /etc/containers/systemd
sudo cp podman/agent/* /etc/containers/systemd/
sudo nano /etc/containers/systemd/dozzle-agent.container
sudo systemctl daemon-reload
sudo systemctl start dozzle-agent
```

В `dozzle-agent.container` поправьте два места с пометкой `CHANGE`: частный адрес этого сервера и его имя в меню Dozzle.

**2. На хабе:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo systemctl enable --now podman.socket
sudo tools/make-user.sh podman admin /opt/dozzle/data
sudo mkdir -p /etc/containers/systemd
sudo cp podman/hub/* /etc/containers/systemd/
sudo nano /etc/containers/systemd/dozzle.container
sudo systemctl daemon-reload
sudo systemctl start dozzle
```

- `make-user.sh` создаёт для страницы пользователя `admin` и спрашивает пароль.
- `DOZZLE_REMOTE_AGENT` в `dozzle.container`: список ваших агентов.

После перезагрузки юниты запускаются сами.

<p align="center"><img src="docs/terminal-agent.svg" alt="Терминал: агент запущен в Podman, порт 7007 слушает только частный адрес, прокси отвечает 200 на чтение и 403 на остановку" width="100%"><br><sub>Агент и проверка: на чтение ответ 200, на остановку 403.</sub></p>

<p align="center"><img src="docs/terminal-hub.png" alt="Терминал: пользователь для страницы, два агента в юните хаба, обе службы работают, без входа ответ 401" width="100%"><br><sub>Хаб: без входа логи не отдаются.</sub></p>

<a id="ru-podman-compose"></a>
## 🦭 С Podman compose

Те же compose-файлы плюс `compose.podman.yaml`: прокси читает сокет Podman вместо сокета Docker. `podman compose` запускает docker-compose или podman-compose, смотря что установлено.

```sh
sudo systemctl enable --now podman.socket
cd dozzle-agent-socket-proxy/docker/agent
cp .env.example .env
nano .env
echo COMPOSE_FILE=compose.yaml:compose.podman.yaml >> .env
sudo podman compose up -d
```

- На хабе вместо `docker/agent` пишите `docker/hub` и сначала создайте пользователя: `sudo tools/make-user.sh podman admin docker/hub/data`.
- Для своего сертификата допишите `:compose.certs.yaml` в конец строки `COMPOSE_FILE`.

<a id="ru-docker-run"></a>
## 🐳 С Docker без compose

**1. На каждом сервере, кроме хаба** (поменяйте адрес и имя):

```sh
sudo docker network create dozzle-agent
sudo docker network create --internal dozzle-agent-internal
sudo docker run -d --name dozzle-agent-proxy --restart unless-stopped --network dozzle-agent-internal \
  -e CONTAINERS=1 -e ALLOW_LOGS=1 -e EVENTS=1 -e INFO=1 -e VERSION=1 -e PING=1 \
  -e POST=0 -e ALLOW_START=0 -e ALLOW_STOP=0 -e ALLOW_RESTARTS=0 -e DISABLE_IPV6=1 -e LOG_LEVEL=warning \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  --read-only --tmpfs /run --security-opt no-new-privileges --memory 64m \
  --health-cmd "wget -qO- http://127.0.0.1:2375/_ping >/dev/null 2>&1 || exit 1" \
  --health-interval 30s --health-timeout 5s --health-retries 3 --health-start-period 15s \
  --log-opt max-size=2m --log-opt max-file=3 \
  docker.io/linuxserver/socket-proxy:latest
sudo docker create --name dozzle-agent --restart unless-stopped --network dozzle-agent-internal \
  -p 10.8.0.2:7007:7007 \
  -e DOCKER_HOST=tcp://dozzle-agent-proxy:2375 -e DOZZLE_HOSTNAME=server-1 \
  -e DOZZLE_ENABLE_ACTIONS=false -e DOZZLE_ENABLE_SHELL=false -e DOZZLE_NO_ANALYTICS=true \
  -v /opt/dozzle-agent/data:/data \
  --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges --memory 128m \
  --log-opt max-size=2m --log-opt max-file=3 \
  docker.io/amir20/dozzle:v11 agent
sudo docker network connect dozzle-agent dozzle-agent
sudo docker start dozzle-agent
```

**2. На хабе** (список ваших агентов впишите в `DOZZLE_REMOTE_AGENT`; `make-user.sh` спросит пароль):

```sh
sudo tools/make-user.sh docker admin /opt/dozzle/data
sudo docker network create dozzle
sudo docker network create --internal dozzle-internal
sudo docker run -d --name dozzle-proxy --restart unless-stopped --network dozzle-internal \
  -e CONTAINERS=1 -e ALLOW_LOGS=1 -e EVENTS=1 -e INFO=1 -e VERSION=1 -e PING=1 \
  -e POST=0 -e ALLOW_START=0 -e ALLOW_STOP=0 -e ALLOW_RESTARTS=0 -e DISABLE_IPV6=1 -e LOG_LEVEL=warning \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  --read-only --tmpfs /run --security-opt no-new-privileges --memory 64m \
  --health-cmd "wget -qO- http://127.0.0.1:2375/_ping >/dev/null 2>&1 || exit 1" \
  --health-interval 30s --health-timeout 5s --health-retries 3 --health-start-period 15s \
  --log-opt max-size=2m --log-opt max-file=3 \
  docker.io/linuxserver/socket-proxy:latest
sudo docker create --name dozzle --restart unless-stopped --network dozzle-internal \
  -p 127.0.0.1:8080:8080 \
  -e "DOZZLE_REMOTE_HOST=tcp://dozzle-proxy:2375|main" \
  -e "DOZZLE_REMOTE_AGENT=10.8.0.2:7007|server-1,10.8.0.3:7007|server-2" \
  -e DOZZLE_AUTH_PROVIDER=simple -e DOZZLE_ENABLE_ACTIONS=false -e DOZZLE_ENABLE_SHELL=false -e DOZZLE_NO_ANALYTICS=true \
  -v /opt/dozzle/data:/data --security-opt no-new-privileges \
  --log-opt max-size=2m --log-opt max-file=3 \
  docker.io/amir20/dozzle:v11
sudo docker network connect dozzle dozzle
sudo docker start dozzle
```

- Контейнеры Dozzle создаются во внутренней сети и получают внешнюю до старта. Прокси остаётся только во внутренней, поэтому снаружи до него не достать.
- В образе Dozzle нет ни оболочки, ни встроенной проверки здоровья, а `docker run` задаёт проверку только через оболочку, поэтому у `dozzle-agent` и `dozzle` её нет. Смотрите `docker logs dozzle-agent` («Agent listening») или берите compose, там она задана.
- Свой сертификат: добавьте агентам и хабу `-v /etc/dozzle-certs/dozzle_cert.pem:/dozzle_cert.pem:ro -v /etc/dozzle-certs/dozzle_key.pem:/dozzle_key.pem:ro`.

<a id="ru-podman-run"></a>
## 🦭 С Podman без Quadlet

Как с Docker, отличий три: сокет Podman, `label=disable` для прокси на SELinux и обе сети сразу:

```sh
sudo systemctl enable --now podman.socket
sudo podman network create dozzle-agent
sudo podman network create --internal dozzle-agent-internal
sudo podman run -d --name dozzle-agent-proxy --restart unless-stopped --network dozzle-agent-internal \
  -e CONTAINERS=1 -e ALLOW_LOGS=1 -e EVENTS=1 -e INFO=1 -e VERSION=1 -e PING=1 \
  -e POST=0 -e ALLOW_START=0 -e ALLOW_STOP=0 -e ALLOW_RESTARTS=0 -e DISABLE_IPV6=1 -e LOG_LEVEL=warning \
  -v /run/podman/podman.sock:/var/run/docker.sock:ro --security-opt label=disable \
  --read-only --tmpfs /run --security-opt no-new-privileges --memory 64m \
  --health-cmd "wget -qO- http://127.0.0.1:2375/_ping >/dev/null 2>&1 || exit 1" \
  --health-interval 30s --health-timeout 5s --health-retries 3 --health-start-period 15s \
  docker.io/linuxserver/socket-proxy:latest
sudo podman run -d --name dozzle-agent --restart unless-stopped \
  --network dozzle-agent --network dozzle-agent-internal \
  -p 10.8.0.2:7007:7007 \
  -e DOCKER_HOST=tcp://dozzle-agent-proxy:2375 -e DOZZLE_HOSTNAME=server-1 \
  -e DOZZLE_ENABLE_ACTIONS=false -e DOZZLE_ENABLE_SHELL=false -e DOZZLE_NO_ANALYTICS=true \
  -v /opt/dozzle-agent/data:/data:Z \
  --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges --memory 128m \
  --health-cmd '["/dozzle","healthcheck"]' --health-interval 30s --health-timeout 5s --health-retries 3 \
  docker.io/amir20/dozzle:v11 agent
```

- Хаб запускается так же, с именами `dozzle-proxy`, `dozzle`, `dozzle-internal`, портом `127.0.0.1:8080:8080`, переменными `DOZZLE_REMOTE_HOST`, `DOZZLE_REMOTE_AGENT`, `DOZZLE_AUTH_PROVIDER=simple` и папкой `/opt/dozzle/data`.
- В образе нет оболочки, поэтому проверка здоровья в форме JSON.
- Сам по себе `--restart` перезагрузку хоста не переживает: для этого возьмите Quadlet выше или включите `podman-restart.service`.

<a id="ru-certificate"></a>
## 🔑 Свой сертификат

Хаб и агенты общаются по TLS, но сертификат встроен в образ Dozzle и **одинаков у всех**. Кто достанет до порта 7007, тот подключится своим Dozzle. Частный адрес защищает от интернета. Свой сертификат защищает ещё и внутри частной сети.

<p align="center"><img src="docs/certificates.png" alt="Со встроенным сертификатом к агенту подключится любой Dozzle из частной сети, со своим только ваш хаб" width="100%"><br><sub>Подписи на английском</sub></p>

Создайте его один раз, на любом сервере, в папке этого репозитория. С Docker:

```sh
sudo tools/make-certs.sh docker ./certs
```

С Podman:

```sh
sudo tools/make-certs.sh podman ./certs
```

Скопируйте одни и те же два файла в папку `certs` этого репозитория на хабе и на каждом агенте. Затем выполните на каждом сервере команды ниже. Они ещё и делают root владельцем файлов, иначе агент не сможет их прочитать.

- **Docker.** На хабе вместо `docker/agent` пишите `docker/hub`:
  ```sh
  sudo install -d -m 700 docker/agent/certs
  sudo install -m 600 certs/dozzle_cert.pem certs/dozzle_key.pem docker/agent/certs/
  cd docker/agent
  echo 'COMPOSE_FILE=compose.yaml:compose.certs.yaml' >> .env
  sudo docker compose up -d --wait
  ```
- **Podman.** На хабе вместо `dozzle-agent` пишите `dozzle`:
  ```sh
  sudo install -d -m 700 /etc/dozzle-certs
  sudo install -m 600 certs/dozzle_cert.pem certs/dozzle_key.pem /etc/dozzle-certs/
  sudo mkdir -p /etc/containers/systemd/dozzle-agent.container.d
  sudo cp podman/10-certs.conf /etc/containers/systemd/dozzle-agent.container.d/
  sudo systemctl daemon-reload
  sudo systemctl restart dozzle-agent
  ```

После этого агент не отвечает хабу без вашего сертификата. Файл `dozzle_key.pem` секретный, не публикуйте его. Сертификат действует пять лет, потом создайте новый.

<a id="ru-safety"></a>
## 🔒 Безопасность

<p align="center"><img src="docs/proxy-rules.png" alt="Запросы к прокси: ping, version, info, список, inspect и логи получают 200; stop, restart, kill, exec, создание, удаление, export, образы, сети, тома и секреты получают 403" width="100%"><br><sub>Подписи на английском</sub></p>

- **Никогда не открывайте порт 7007 в интернет.** Указывайте частный адрес, а не `0.0.0.0`. Docker открывает порты в обход `ufw`, поэтому правило файрвола может не помочь.
- **Порт прокси 2375 наружу не опубликован.** Он живёт во внутренней сети, где есть только прокси и Dozzle. Программы на самом сервере до него всё же достанут, поэтому схема не подходит для серверов с пользователями, которым вы не доверяете.
- **Доступ только на чтение тоже не безобиден.** В логах бывают личные данные. Запрос на чтение к прокси показывает и переменные окружения контейнеров, а там часто лежат пароли. Поэтому не подключайте другие контейнеры к сети `internal`.
- У агента нет привилегий Linux (capabilities), его файловая система только для чтения, память ограничена.
- Действия и консоль в Dozzle выключены, прокси их всё равно не пропустит. Аналитика тоже выключена.
- Страница спрашивает логин и пароль. Пароль хранится как хеш bcrypt в `users.yml`, читать файл может только root.

<a id="ru-remove"></a>
## 🧹 Обновить и удалить

| | Docker, в папке с `compose.yaml` | Podman |
|---|---|---|
| Обновить | `sudo docker compose pull && sudo docker compose up -d` | `sudo podman auto-update` |
| Остановить и удалить | `sudo docker compose down` | см. ниже |

Обновляйте хаб и агенты вместе, чтобы версии совпадали.

Удалить агент на Podman:

```sh
sudo systemctl stop dozzle-agent dozzle-agent-proxy dozzle-agent-network dozzle-agent-internal-network
sudo rm -r /etc/containers/systemd/dozzle-agent*
sudo systemctl daemon-reload
sudo podman network rm -f dozzle-agent dozzle-agent-internal
```

Хаб на Podman:

```sh
sudo systemctl stop dozzle dozzle-proxy dozzle-network dozzle-internal-network
cd /etc/containers/systemd
sudo rm -r dozzle.* dozzle-proxy.container dozzle-internal.network
sudo systemctl daemon-reload
sudo podman network rm -f dozzle dozzle-internal
```

Пользователи и настройки Dozzle остаются в `/opt/dozzle` и `/opt/dozzle-agent`, сертификат остаётся в `/etc/dozzle-certs`. Если не нужны, удалите их сами.

<a id="ru-problems"></a>
## ❓ Если что-то не так

- 🔌 **Хаб не показывает сервер.** Проверьте порт с хаба: `nc -vz 10.8.0.2 7007`. Потерянных агентов хаб ищет раз в 30 секунд, подождите немного. Со своим сертификатом файлы на обеих сторонах должны быть одинаковыми.
- 📭 **Контейнеры видны, а логов нет.** Прокси нужна переменная `ALLOW_LOGS=1`. Другим прокси сокета она может быть не нужна.
- 🔁 **Агент не запустился после перезагрузки.** Адрес VPN ещё не появился. Docker: выполните `sudo systemctl edit docker` и добавьте `[Unit]` и `After=wg-quick@wg0.service`. Podman: добавьте такую же строку `After=` в `dozzle-agent.container`.
- 📁 **Ошибки про `/tmp`.** Агенту нужен `/tmp` с правом записи, не убирайте строку `tmpfs`.
- 👯 **Один сервер вместо двух.** У клонированных виртуальных машин бывает одинаковый ID Docker, и Dozzle считает их одним хостом. Остановите Docker на клоне, удалите `/var/lib/docker/engine-id` и запустите его снова. С Podman то же бывает, когда у двух серверов одинаковое имя хоста: смените его или добавьте в `dozzle-agent.container` строку `Environment=DOZZLE_HOST_ID=unique-name`.

Нашли ошибку? Создайте [issue](https://github.com/play4cake/dozzle-agent-socket-proxy/issues), только уберите из логов адреса и личные имена.

<a id="ru-license"></a>
## 📄 Лицензия

[MIT](LICENSE). Dozzle и прокси сокета это отдельные проекты со своими лицензиями. Здесь только настройки для них.

<p align="right"><a href="#contents">⬆️ Содержание</a></p>
