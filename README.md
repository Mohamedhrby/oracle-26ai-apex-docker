# Dockerized Oracle 26ai + APEX stack

![License: MIT](https://img.shields.io/badge/License-MIT-informational) [![harby.dev](https://img.shields.io/badge/harby.dev-templates-C74634)](https://harby.dev/templates) ![Oracle AI Database 26ai](https://img.shields.io/badge/Oracle%20AI%20Database-26ai%20Free-F80000?logo=oracle&logoColor=white) ![APEX](https://img.shields.io/badge/APEX-26.2-F80000) ![ORDS](https://img.shields.io/badge/ORDS-26.3-F80000) ![Docker](https://img.shields.io/badge/Docker-compose-2496ED?logo=docker&logoColor=white)

A clean, reproducible local stack: **Oracle AI Database 26ai Free (23.26.3) +
ORDS 26.3 + APEX 26.2**, in two official Oracle containers, with your data on
persistent volumes. It's the companion template to
[Guide #1 on harby.dev](https://harby.dev/learn/install-oracle-26ai-apex-docker).

What makes it different from wiring the containers yourself:

- **APEX installs itself.** The ORDS container finds the APEX release you
  downloaded and installs it into the database on first start, or upgrades
  it in place when you drop in a newer release.
- **The download is verified.** `get-apex` checks Oracle's published SHA256
  before anything touches your database.
- **Versions are pinned.** The images are tagged, not `latest`, so the stack
  you test today is the stack you get next month.
- **No default admin password left behind.** One script replaces the APEX
  silent installer's well-known ADMIN password with yours.

## Prerequisites

- Docker (Docker Desktop on Windows/macOS, Docker Engine on Linux), 4 GB+ of
  RAM for Docker, and about 15 GB of free disk.
- A free account on [container-registry.oracle.com](https://container-registry.oracle.com).
  Open **Database → free** and **Database → ords** and accept each licence once.

## Quick start

```bash
# 1. Log Docker in to the Oracle Container Registry (one time)
docker login container-registry.oracle.com

# 2. Configure passwords (and ports, if 1521 or 8080 are taken)
cp .env.example .env

# 3. Download APEX 26.2 and verify its checksum (~340 MB)
./scripts/get-apex.sh          # Windows PowerShell: .\scripts\get-apex.ps1

# 4. Start the stack. The first start installs ORDS and APEX: allow 15-25 minutes.
docker compose up -d
docker compose logs -f ords    # wait for "Starting the Oracle REST Data Services instance"

# 5. Replace the installer's default APEX admin password with yours
./scripts/set-admin-password.sh   # Windows PowerShell: .\scripts\set-admin-password.ps1
```

Open **http://localhost:8080/ords/apex**, sign in to workspace **INTERNAL** as
**ADMIN** with `APEX_ADMIN_PWD`, and create your first workspace.

On Windows every script has a PowerShell twin (`.ps1`), so Git Bash or WSL
is optional.

## Connection cheat sheet

| What | Value |
|---|---|
| Host / port | `localhost` / `1521` (`DB_PORT` in `.env`) |
| Service (PDB) | `FREEPDB1` |
| Admin user | `SYSTEM`, or `SYS as sysdba` (password `ORACLE_PWD`) |
| APEX | http://localhost:8080/ords/apex |
| ORDS landing page | http://localhost:8080/ords/ |
| SQL Developer Web | http://localhost:8080/ords/sql-developer |

```bash
sql system/<ORACLE_PWD>@//localhost:1521/FREEPDB1
```

## Daily lifecycle

```bash
docker compose stop      # pause (keeps data)
docker compose start     # resume
docker compose down      # remove containers (volumes and data persist)
docker compose down -v   # full reset: DELETES the database
```

## Upgrading APEX later

When Oracle ships the next APEX release, update `APEX_VERSION` and the two
checksums at the top of `scripts/get-apex.sh` (or `.ps1`) from
[Oracle's APEX download page](https://www.oracle.com/tools/downloads/apex-downloads/),
then:

```bash
./scripts/get-apex.sh
docker compose restart ords   # ORDS sees the newer release and upgrades APEX
```

Check the new release's required ORDS version in its installation guide and
bump the ORDS image tag in `docker-compose.yml` if needed. APEX 26.2 needs
ORDS 26.3.0 or later.

## Notes

- **CRLF line endings:** if Git converts the scripts to CRLF on Windows they
  fail with `$'\r': command not found`. This repo's `.gitattributes` keeps them
  LF; if you copied the files another way, run `dos2unix scripts/*.sh`.
- **Ports in use?** Set `DB_PORT` / `ORDS_PORT` in `.env`.
- **Want it on a server?** This stack is for development: SQL Developer Web
  is on and ORDS speaks plain HTTP. For production, put ORDS behind TLS with
  developer surfaces off; see the
  [Production ORDS config pack](https://harby.dev/templates).

## License

MIT © Mohamed Harby - see [LICENSE](LICENSE). Built for [harby.dev](https://harby.dev).
Oracle Database, ORDS and APEX are licensed by Oracle under their own terms;
this repository contains none of their software.
