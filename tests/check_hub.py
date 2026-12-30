#!/usr/bin/env python3
"""EN: Opens the hub like a browser: login, hosts, live logs, no actions.
   WATCH=45 in the environment: look for 45 seconds and fail if there are more hosts than names.
   Usage: check_hub.py URL USER PASSWORD CONTAINER TEXT HOST_NAME...
RU: Открывает хаб как браузер: вход, хосты, живые журналы, никаких действий.
   WATCH=45 в окружении: смотреть 45 секунд и считать ошибкой, если хостов больше, чем имён.
   Запуск: check_hub.py URL ПОЛЬЗОВАТЕЛЬ ПАРОЛЬ КОНТЕЙНЕР ТЕКСТ ИМЯ_ХОСТА...
"""
import http.cookiejar, json, os, sys, time, urllib.error, urllib.parse, urllib.request

url, user, password, container, text, *names = sys.argv[1:]


def status(opener, path, data=None):
    body = urllib.parse.urlencode(data).encode() if data is not None else None
    try:
        with opener.open(urllib.request.Request(url + path, data=body), timeout=15) as r:
            return r.status
    except urllib.error.HTTPError as e:
        return e.code


def events(opener, path, seconds):
    """EN: server-sent events as (name, data)
    RU: события, которые присылает сервер (server-sent events), в виде (имя, данные)
    """
    end, name = time.time() + seconds, ""
    with opener.open(url + path, timeout=seconds) as r:
        while time.time() < end:
            line = r.readline().decode("utf-8", "replace").rstrip("\n")
            if line.startswith("event:"):
                name = line[6:].strip()
            elif line.startswith("data:"):
                yield name, line[5:].strip()


def need(ok, what):
    print(("ok    " if ok else "FAIL  ") + what, flush=True)
    if not ok:
        sys.exit(1)


anonymous = urllib.request.build_opener()
need(status(anonymous, "/api/events/stream") == 401, "no logs without a login")
need(status(anonymous, "/api/token", {"username": user, "password": "wrong-password"}) == 401, "wrong password is refused")
browser = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))
need(status(browser, "/api/token", {"username": user, "password": password}) == 200, "login works")

hosts = {}
watch = int(os.environ.get("WATCH", "0"))
# EN: the hub retries an agent every 30 seconds
# RU: хаб повторяет подключение к агенту каждые 30 секунд
deadline = time.time() + (watch or 90)
while (watch or len(hosts) < len(names)) and time.time() < deadline:
    try:
        for name, data in events(browser, "/api/events/stream", 10):
            if name == "containers-changed":
                for c in json.loads(data):
                    hosts.setdefault(c["host"], {})[c["name"]] = c["id"]
            if not watch and len(hosts) >= len(names):
                break
    except (TimeoutError, OSError):
        pass
need(len(hosts) == len(names), f"hub sees {len(hosts)} hosts, expected {len(names)}")
page = browser.open(url + "/", timeout=15).read().decode("utf-8", "replace")
for name in names:
    need(f'"name":"{name}"' in page.replace('": "', '":"'), f"the page knows the host {name}")

levels = "&".join("levels=" + x for x in ("info", "debug", "warn", "error", "fatal", "trace", "unknown"))
for host, containers in hosts.items():
    need(container in containers, f"{host}: container {container} is in the list")
    found = False
    try:
        for _, data in events(browser, f"/api/hosts/{host}/logs/stream?stdout=1&stderr=1&{levels}", 20):
            if text in data:
                found = True
                break
    except (TimeoutError, OSError):
        pass
    need(found, f"{host}: live logs arrive")
    code = status(browser, f"/api/hosts/{host}/containers/{containers[container]}/actions/stop", {})
    need(code >= 400, f"{host}: the hub has no stop action ({code})")
