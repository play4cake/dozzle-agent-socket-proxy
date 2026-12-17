<p align="center"><img src="docs/banner.png" alt="dozzle-agent-socket-proxy" width="100%"></p>

<p align="center"><a href="#english">🇬🇧 English</a> · <a href="#russian">🇷🇺 Русский</a></p>

<p align="center">
  <img src="https://img.shields.io/badge/Docker-ready-2496ED?logo=docker&logoColor=white" alt="Docker">
  <img src="https://img.shields.io/badge/Podman-ready-892CA0?logo=podman&logoColor=white" alt="Podman">
  <img src="https://img.shields.io/badge/Dozzle-v11-30d475" alt="Dozzle v11">
  <img src="https://img.shields.io/badge/socket-read--only-9a5be0" alt="read-only socket">
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT">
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

<a id="en-how-it-works"></a>
## 🧩 How it works

```mermaid
flowchart LR
  you(["🧑 browser"]) -->|"HTTPS, login"| hub["Dozzle hub"]
  hub -->|"VPN or LAN, port 7007"| agent["Dozzle agent"]
  subgraph server["every other server"]
    agent -->|"internal network"| proxy["socket proxy<br>read only"]
    proxy --> sock[("docker.sock")]
  end
```

The hub reads its own containers through the same kind of proxy.

> ℹ️ The Dozzle docs say that an agent can't be used with a socket proxy. It does work: the agent reads the usual `DOCKER_HOST` variable. But the Dozzle authors don't support this, so a future version may break it. Every change here is tested on real Docker and Podman in CI, and the files stay on the major version `v11`.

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
nano .env              # AGENT_IP = private address of this server, AGENT_NAME = its name
sudo docker compose up -d --wait
```

**2. On the hub:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo tools/make-user.sh docker admin docker/hub/data      # asks for a password
cd docker/hub
cp .env.example .env
nano .env              # the list of your agents
sudo docker compose up -d --wait
```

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
sudo nano /etc/containers/systemd/dozzle-agent.container   # two places marked CHANGE
sudo systemctl daemon-reload
sudo systemctl start dozzle-agent
```

**2. On the hub:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo systemctl enable --now podman.socket
sudo tools/make-user.sh podman admin /opt/dozzle/data      # asks for a password
sudo mkdir -p /etc/containers/systemd
sudo cp podman/hub/* /etc/containers/systemd/
sudo nano /etc/containers/systemd/dozzle.container         # the list of your agents
sudo systemctl daemon-reload
sudo systemctl start dozzle
```

The units start by themselves after a reboot.

<a id="en-certificate"></a>
## 🔑 Your own certificate

The hub and the agents talk over TLS, but the certificate is built into the Dozzle image and is **the same for everyone**. Anyone who can reach port 7007 can connect with their own Dozzle. A private address protects you from the internet. Your own certificate also protects you inside the private network.

Make it once, on any server, in the folder of this repository:

```sh
sudo tools/make-certs.sh docker ./certs      # or: podman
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

Обычно агенту отдают сокет Docker, а сокет — это тот же root. Здесь агент его не видит. Между ними стоит крошечный [прокси сокета](https://github.com/linuxserver/docker-socket-proxy), который отвечает только на чтение: список, нагрузка, логи, события. На остановку, exec, создание и удаление он отвечает `403`.

Есть готовые файлы для **Docker** (compose) и **Podman** (Quadlet). Их можно смешивать: хаб на Docker показывает серверы с Podman, и наоборот.

<a id="ru-how-it-works"></a>
## 🧩 Как это работает

```mermaid
flowchart LR
  you(["🧑 браузер"]) -->|"HTTPS, вход по паролю"| hub["хаб Dozzle"]
  hub -->|"VPN или LAN, порт 7007"| agent["агент Dozzle"]
  subgraph server["каждый другой сервер"]
    agent -->|"внутренняя сеть"| proxy["прокси сокета<br>только чтение"]
    proxy --> sock[("docker.sock")]
  end
```

Свои контейнеры хаб читает через такой же прокси.

> ℹ️ В документации Dozzle написано, что агент нельзя использовать с прокси сокета. На деле это работает: агент читает обычную переменную `DOCKER_HOST`. Но авторы Dozzle такую схему не поддерживают, и будущая версия может её сломать. Каждое изменение здесь проверяется в CI на настоящих Docker и Podman, а в файлах указана мажорная версия `v11`.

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
nano .env              # AGENT_IP = частный адрес этого сервера, AGENT_NAME = его имя
sudo docker compose up -d --wait
```

**2. На хабе:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo tools/make-user.sh docker admin docker/hub/data      # спросит пароль
cd docker/hub
cp .env.example .env
nano .env              # список ваших агентов
sudo docker compose up -d --wait
```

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
sudo nano /etc/containers/systemd/dozzle-agent.container   # два места с пометкой CHANGE
sudo systemctl daemon-reload
sudo systemctl start dozzle-agent
```

**2. На хабе:**

```sh
git clone https://github.com/play4cake/dozzle-agent-socket-proxy.git
cd dozzle-agent-socket-proxy
sudo systemctl enable --now podman.socket
sudo tools/make-user.sh podman admin /opt/dozzle/data      # спросит пароль
sudo mkdir -p /etc/containers/systemd
sudo cp podman/hub/* /etc/containers/systemd/
sudo nano /etc/containers/systemd/dozzle.container         # список ваших агентов
sudo systemctl daemon-reload
sudo systemctl start dozzle
```

После перезагрузки всё запускается само.

<a id="ru-certificate"></a>
## 🔑 Свой сертификат

Хаб и агенты общаются по TLS, но сертификат встроен в образ Dozzle и **одинаков у всех**. Кто достанет до порта 7007, тот подключится своим Dozzle. Частный адрес защищает от интернета. Свой сертификат защищает ещё и внутри частной сети.

Создайте его один раз, на любом сервере, в папке этого репозитория:

```sh
sudo tools/make-certs.sh docker ./certs      # или: podman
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

После этого агент не отвечает хабу без вашего сертификата. `dozzle_key.pem` — секрет, не публикуйте его. Сертификат действует пять лет, потом создайте новый.

<a id="ru-safety"></a>
## 🔒 Безопасность

- **Никогда не открывайте порт 7007 в интернет.** Указывайте частный адрес, а не `0.0.0.0`. Docker открывает порты в обход `ufw`, поэтому правило файрвола может не помочь.
- **Порт прокси 2375 наружу не опубликован.** Он живёт во внутренней сети, где есть только прокси и Dozzle. Программы на самом сервере до него всё же достанут, поэтому схема не подходит для серверов с пользователями, которым вы не доверяете.
- **Только чтение — не значит безобидно.** В логах бывают личные данные. Запрос на чтение к прокси показывает и переменные окружения контейнеров, а там часто лежат пароли. Поэтому не подключайте другие контейнеры к сети `internal`.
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

Пользователи и настройки Dozzle остаются в `/opt/dozzle` и `/opt/dozzle-agent`, сертификат — в `/etc/dozzle-certs`. Не нужны — удалите сами.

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

[MIT](LICENSE). Dozzle и прокси сокета — отдельные проекты со своими лицензиями. Здесь только настройки для них.

<p align="right"><a href="#contents">⬆️ Содержание</a></p>
