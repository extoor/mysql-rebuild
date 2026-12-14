**English** | [Українська](README.uk.md) | [Русский](README.ru.md)

# mysql-rebuild

<p>
  <a href="https://github.com/extoor/mysql-rebuild/actions/workflows/image.yml?query=branch%3Amain"><img src="https://github.com/extoor/mysql-rebuild/actions/workflows/image.yml/badge.svg?branch=main" alt="Image"></a>
  <a href="https://github.com/extoor/mysql-rebuild/actions/workflows/scan.yml"><img src="https://github.com/extoor/mysql-rebuild/actions/workflows/scan.yml/badge.svg" alt="Image scan (trivy)"></a>
  <a href="https://github.com/extoor/mysql-rebuild/actions/workflows/checks.yml?query=branch%3Amain"><img src="https://github.com/extoor/mysql-rebuild/actions/workflows/checks.yml/badge.svg?branch=main" alt="Checks"></a>
  <a href="https://github.com/extoor/mysql-rebuild/pkgs/container/mysql-rebuild"><img src="https://img.shields.io/badge/ghcr.io-extoor%2Fmysql--rebuild-2496ed?logo=docker&logoColor=white" alt="ghcr.io/extoor/mysql-rebuild"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT"></a>
</p>

The official [MySQL Community Server image](https://hub.docker.com/_/mysql) (8.4 LTS), rebuilt without its known
HIGH / CRITICAL vulnerabilities and running as a non-root user. The MySQL server, its configuration and the entrypoint
are those of the official image, unchanged.

Image: `ghcr.io/extoor/mysql-rebuild:<mysql-version>-sec` (linux/amd64, linux/arm64); a second build of the same MySQL
version is `-sec-r2`, and so on. Also `latest`, `sha-…` and `weekly-<date>` (Monday rebuild with current Oracle Linux
packages).

## What differs from the official image

| | `mysql:8.4` | this image |
|---|---|---|
| Oracle Linux packages | as of the release day | upgraded at every build (MySQL repositories disabled, so `mysqld` keeps its version) |
| MySQL Shell (`mysqlsh`, with its own Python) | in the image | removed: the server and the entrypoint do not use it |
| `gosu` | in the image, built with an old Go | removed: the image runs as `mysql` from the start |
| user | root, steps down to `mysql` | `mysql` (999:999) |
| HIGH / CRITICAL (trivy) | 8.4.13: 63 | 0, checked on every build and daily |

Everything else works as documented for the official image: `MYSQL_ROOT_PASSWORD_FILE` and the other variables,
`/docker-entrypoint-initdb.d`, `/etc/mysql/conf.d`, data in `/var/lib/mysql`.

Because the image never runs as root, it does not fix the owner of its directories: the data directory and any mounted
file must be readable (data: writable) by UID 999.

## Docker Compose

Read-only root file system, no capabilities, the root password from a file:

```yaml
services:
  mysql:
    image: ghcr.io/extoor/mysql-rebuild:8.4.13-sec@sha256:<digest>
    restart: unless-stopped
    user: "999:999"
    read_only: true
    cap_drop: [ALL]
    security_opt: [no-new-privileges:true]
    mem_limit: 4g
    pids_limit: 512
    environment:
      MYSQL_ROOT_PASSWORD_FILE: /run/secrets/mysql_root_password
    secrets: [mysql_root_password]
    volumes:
      - ./data:/var/lib/mysql            # owned by 999:999
      - ./conf.d:/etc/mysql/conf.d:ro
    tmpfs:
      - /var/run/mysqld:size=1m,uid=999,gid=999,mode=0755
      - /tmp:size=256m,uid=999,gid=999,mode=0700
    ports:
      - 127.0.0.1:3306:3306
    healthcheck:
      test: [CMD, mysqladmin, ping, --silent]
      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 120s

secrets:
  mysql_root_password:
    file: ./secrets/mysql_root_password   # mode 0400, owned by 999:999
```

## How it is built and checked

- [Dockerfile](Dockerfile): the official image pinned by digest, then the changes above.
- [release.env](release.env), [release.sh](release.sh): the release tag, from the MySQL version of the `FROM` line.
- `test` (every pull request and every build): amd64 build, trivy (fails on any HIGH or CRITICAL), `mysqld` has the
  upstream version, no `mysqlsh` or `gosu`, then the image initialises read-only as 999 with the root password from a
  file and answers `SELECT VERSION()`.
- `image`: pushes to main and the weekly rebuild publish linux/amd64 + linux/arm64 with SBOM and build provenance; the
  release tag (image and git) is made once per release.
- `image scan`: trivy over the published `latest` daily; results in the Security tab, red badge on any HIGH or
  CRITICAL.
- `checks`: gitleaks over the whole history, shellcheck, actionlint, and that the top of [CHANGELOG.md](CHANGELOG.md)
  is the release tag.
- Dependabot: GitHub Actions (merged automatically when green and not major), MySQL 8.4 patch releases (merged by
  hand, with a CHANGELOG entry).

## A new MySQL release

Dependabot opens a pull request with the new `FROM` line. Read the release notes
(<https://dev.mysql.com/doc/relnotes/mysql/8.4/en/>), set `REVISION=1` in release.env, add the CHANGELOG entry
`## <version>-sec`, and merge when the test is green.

## License

The files of this repository: MIT ([LICENSE](LICENSE)). MySQL Community Server in the image: GPL-2.0 (Oracle).
