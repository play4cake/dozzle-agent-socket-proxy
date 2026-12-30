# Changelog

## Unreleased

- `compose.podman.yaml` for the hub and the agent; how to run with `docker run`, `podman run` and `podman compose`.
- `SECURITY.md`: how to report a vulnerability. Dependabot keeps the GitHub Actions up to date.
- README: pictures, the same content in English and Russian.

## 1.0.0 — 2026-12-17

First release.

- A Dozzle hub and agents for several servers: all container logs on one page.
- No Dozzle container gets the Docker socket: a small proxy answers only read requests.
- Files for Docker Compose and Podman Quadlet, scripts for the login and for your own certificate.
