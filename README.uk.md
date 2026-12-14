[English](README.md) | **Українська** | [Русский](README.ru.md)

# mysql-rebuild

<p>
  <a href="https://github.com/extoor/mysql-rebuild/actions/workflows/image.yml?query=branch%3Amain"><img src="https://github.com/extoor/mysql-rebuild/actions/workflows/image.yml/badge.svg?branch=main" alt="Image"></a>
  <a href="https://github.com/extoor/mysql-rebuild/actions/workflows/scan.yml"><img src="https://github.com/extoor/mysql-rebuild/actions/workflows/scan.yml/badge.svg" alt="Image scan (trivy)"></a>
  <a href="https://github.com/extoor/mysql-rebuild/actions/workflows/checks.yml?query=branch%3Amain"><img src="https://github.com/extoor/mysql-rebuild/actions/workflows/checks.yml/badge.svg?branch=main" alt="Checks"></a>
  <a href="https://github.com/extoor/mysql-rebuild/pkgs/container/mysql-rebuild"><img src="https://img.shields.io/badge/ghcr.io-extoor%2Fmysql--rebuild-2496ed?logo=docker&logoColor=white" alt="ghcr.io/extoor/mysql-rebuild"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT"></a>
</p>

Офіційний образ [MySQL Community Server](https://hub.docker.com/_/mysql) (8.4 LTS), перезібраний без відомих
вразливостей рівня HIGH / CRITICAL, що працює не від root. Сервер MySQL, його конфігурація та entrypoint — з
офіційного образу, без змін.

Образ: `ghcr.io/extoor/mysql-rebuild:<версія-mysql>-sec` (linux/amd64, linux/arm64); повторна збірка тієї ж версії
MySQL — `-sec-r2` і т. д. Також `latest`, `sha-…` і `weekly-<дата>` (перезбірка щопонеділка зі свіжими пакетами
Oracle Linux).

## Чим відрізняється від офіційного образу

| | `mysql:8.4` | цей образ |
|---|---|---|
| Пакети Oracle Linux | на день випуску | оновлюються під час кожної збірки (репозиторії MySQL вимкнені, тому версія `mysqld` не змінюється) |
| MySQL Shell (`mysqlsh`, зі своїм Python) | є | видалений: ні сервер, ні entrypoint його не використовують |
| `gosu` | є, зібраний старим Go | видалений: образ одразу працює як `mysql` |
| користувач | root, потім перемикається на `mysql` | `mysql` (999:999) |
| HIGH / CRITICAL (trivy) | 8.4.13: 63 | 0, перевіряється під час кожної збірки та щодня |

Усе інше працює так, як описано для офіційного образу: `MYSQL_ROOT_PASSWORD_FILE` та інші змінні,
`/docker-entrypoint-initdb.d`, `/etc/mysql/conf.d`, дані в `/var/lib/mysql`.

Образ ніколи не працює від root, тому не змінює власника своїх каталогів: каталог даних і підключені файли мають бути
доступні UID 999 на читання (дані — і на запис).

## Docker Compose

Коренева ФС лише для читання, без capabilities, пароль root із файлу:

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
      - ./data:/var/lib/mysql            # власник 999:999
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
    file: ./secrets/mysql_root_password   # права 0400, власник 999:999
```

## Як збирається та перевіряється

- [Dockerfile](Dockerfile): офіційний образ, закріплений за digest, і зміни вище.
- [release.env](release.env), [release.sh](release.sh): тег випуску з версії MySQL у рядку `FROM`.
- `test` (кожен pull request і кожна збірка): збірка amd64, trivy (падає на будь-якій HIGH або CRITICAL), у `mysqld`
  версія офіційного образу, немає `mysqlsh` і `gosu`, потім образ ініціалізується лише для читання від 999 з паролем
  root із файлу та відповідає на `SELECT VERSION()`.
- `image`: пуш у main і щотижнева перезбірка публікують linux/amd64 + linux/arm64 з SBOM і build provenance; тег
  випуску (образ і git) створюється один раз на випуск.
- `image scan`: щодня trivy по опублікованому `latest`; результати у вкладці Security, червоний бейдж за будь-якої
  HIGH або CRITICAL.
- `checks`: gitleaks по всій історії, shellcheck, actionlint і перевірка, що верх [CHANGELOG.md](CHANGELOG.md) — тег
  випуску.
- Dependabot: GitHub Actions (зливаються автоматично, якщо тест зелений і оновлення не мажорне), патч-випуски MySQL
  8.4 (зливаються вручну, із записом у CHANGELOG).

## Новий випуск MySQL

Dependabot відкриє pull request з новим рядком `FROM`. Прочитайте примітки до випуску
(<https://dev.mysql.com/doc/relnotes/mysql/8.4/en/>), задайте `REVISION=1` у release.env, додайте в CHANGELOG запис
`## <версія>-sec` і злийте, коли тест зелений.

## Ліцензія

Файли цього репозиторію: MIT ([LICENSE](LICENSE)). MySQL Community Server в образі: GPL-2.0 (Oracle).
