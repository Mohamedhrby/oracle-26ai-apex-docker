# Dockerized Oracle 26ai + APEX stack

![License: MIT](https://img.shields.io/badge/License-MIT-informational) [![harby.dev](https://img.shields.io/badge/harby.dev-templates-C74634)](https://harby.dev/templates) ![Oracle 26ai](https://img.shields.io/badge/Oracle-26ai%20Free-F80000?logo=oracle&logoColor=white) ![Docker](https://img.shields.io/badge/Docker-compose-2496ED?logo=docker&logoColor=white)

A clean, reproducible local stack — **Oracle 26ai Free database + ORDS + APEX 26.1** — in two official containers, with your data on a persistent volume. This is the companion template to [Guide #1 on harby.dev](https://harby.dev/learn/install-oracle-26ai-apex-docker).

The exact same `docker-compose.yml` moves to a cloud VM unchanged.

## Prerequisites

- Docker (Docker Desktop on Windows/macOS, Docker Engine on Linux) and ~15 GB free disk.
- A free account on [container-registry.oracle.com](https://container-registry.oracle.com) — open **Database → free** and **Database → ords** and accept each license once.

## Quick start

```bash
# 1. Log Docker in to the Oracle Container Registry (one time)
docker login container-registry.oracle.com

# 2. Configure passwords
cp .env.example .env      # then edit .env and set strong passwords

# 3. Bring up the database + ORDS
docker compose up -d

# 4. Wait for the DB to report healthy (first run installs the database)
docker compose ps
docker compose logs -f database     # look for "DATABASE IS READY TO USE!"

# 5. Install APEX into the database (one time)
./scripts/install-apex.sh
```

Then open **http://localhost:8080/ords/apex** and sign in to the **INTERNAL** workspace as `ADMIN`.

## Connection cheat-sheet

| What | Value |
|---|---|
| Host | `localhost` |
| Port | `1521` |
| Service (PDB) | `FREEPDB1` |
| Admin user | `SYSTEM` (or `SYS as sysdba`) |
| APEX | http://localhost:8080/ords/apex |
| ORDS landing | http://localhost:8080/ords/ |
| EM Express | https://localhost:5500/em |

## Daily lifecycle

```bash
docker compose stop      # pause (keeps data)
docker compose start     # resume
docker compose down      # remove containers (named volumes persist)
docker compose down -v   # full reset (DELETES the database)
```

## Notes

- **Windows line endings:** if you edit `.env` in Notepad, save it as UTF-8 with **LF** endings — WSL2 chokes on CRLF.
- **Ports in use?** Change the left-hand side of the port mappings in `docker-compose.yml` (e.g. `"8081:8888"`).
- APEX is installed separately (step 5) because Oracle ships the database and APEX on independent release cycles — the script pins **APEX 26.1**.

## License

MIT © Mohamed Harby — see [LICENSE](LICENSE). Built for [harby.dev](https://harby.dev).
