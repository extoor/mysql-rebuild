[English](README.md) | [Українська](README.uk.md) | **Русский**

# mysql-rebuild

<p>
  <a href="https://github.com/extoor/mysql-rebuild/actions/workflows/image.yml?query=branch%3Amain"><img src="https://github.com/extoor/mysql-rebuild/actions/workflows/image.yml/badge.svg?branch=main" alt="Image"></a>
  <a href="https://github.com/extoor/mysql-rebuild/actions/workflows/scan.yml"><img src="https://github.com/extoor/mysql-rebuild/actions/workflows/scan.yml/badge.svg" alt="Image scan (trivy)"></a>
  <a href="https://github.com/extoor/mysql-rebuild/actions/workflows/checks.yml?query=branch%3Amain"><img src="https://github.com/extoor/mysql-rebuild/actions/workflows/checks.yml/badge.svg?branch=main" alt="Checks"></a>
  <a href="https://github.com/extoor/mysql-rebuild/pkgs/container/mysql-rebuild"><img src="https://img.shields.io/badge/ghcr.io-extoor%2Fmysql--rebuild-2496ed?logo=docker&logoColor=white" alt="ghcr.io/extoor/mysql-rebuild"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT"></a>
</p>

Официальный образ [MySQL Community Server](https://hub.docker.com/_/mysql) (8.4 LTS), пересобранный без известных
уязвимостей уровня HIGH / CRITICAL и работающий не от root. Сервер MySQL, его конфигурация и entrypoint — из
официального образа, без изменений.

Образ: `ghcr.io/extoor/mysql-rebuild:<версия-mysql>-sec` (linux/amd64, linux/arm64); повторная сборка той же версии
MySQL — `-sec-r2` и т. д. Также `latest`, `sha-…` и `weekly-<дата>` (пересборка по понедельникам со свежими пакетами
Oracle Linux).

## Чем отличается от официального образа

| | `mysql:8.4` | этот образ |
|---|---|---|
| Пакеты Oracle Linux | на день выпуска | обновляются при каждой сборке (репозитории MySQL отключены, поэтому версия `mysqld` не меняется) |
| MySQL Shell (`mysqlsh`, со своим Python) | есть | удалён: ни сервер, ни entrypoint его не используют |
| `gosu` | есть, собран старым Go | удалён: образ сразу работает как `mysql` |
| пользователь | root, затем переключается на `mysql` | `mysql` (999:999) |
| HIGH / CRITICAL (trivy) | 8.4.13: 63 | 0, проверяется при каждой сборке и ежедневно |

Всё остальное работает как описано для официального образа: `MYSQL_ROOT_PASSWORD_FILE` и другие переменные,
`/docker-entrypoint-initdb.d`, `/etc/mysql/conf.d`, данные в `/var/lib/mysql`.

Образ никогда не работает от root, поэтому не меняет владельца своих каталогов: каталог данных и подключённые файлы
должны быть доступны UID 999 на чтение (данные — и на запись).

## Docker Compose

Корневая ФС только для чтения, без capabilities, пароль root из файла:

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
      - ./data:/var/lib/mysql            # владелец 999:999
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
    file: ./secrets/mysql_root_password   # права 0400, владелец 999:999
```

## Как собирается и проверяется

- [Dockerfile](Dockerfile): официальный образ, закреплённый по digest, и изменения выше.
- [release.env](release.env), [release.sh](release.sh): тег выпуска из версии MySQL в строке `FROM`.
- `test` (каждый pull request и каждая сборка): сборка amd64, trivy (падает на любой HIGH или CRITICAL), у `mysqld`
  версия официального образа, нет `mysqlsh` и `gosu`, затем образ инициализируется только для чтения от 999 с паролем
  root из файла и отвечает на `SELECT VERSION()`.
- `image`: пуш в main и еженедельная пересборка публикуют linux/amd64 + linux/arm64 с SBOM и build provenance; тег
  выпуска (образ и git) создаётся один раз на выпуск.
- `image scan`: ежедневно trivy по опубликованному `latest`; результаты во вкладке Security, красный бейдж при любой
  HIGH или CRITICAL.
- `checks`: gitleaks по всей истории, shellcheck, actionlint и проверка, что верх [CHANGELOG.md](CHANGELOG.md) — тег
  выпуска.
- Dependabot: GitHub Actions (сливаются автоматически, если тест зелёный и обновление не мажорное), патч-выпуски MySQL
  8.4 (сливаются вручную, с записью в CHANGELOG).

## Новый выпуск MySQL

Dependabot откроет pull request с новой строкой `FROM`. Прочитайте заметки к выпуску
(<https://dev.mysql.com/doc/relnotes/mysql/8.4/en/>), задайте `REVISION=1` в release.env, добавьте в CHANGELOG запись
`## <версия>-sec` и слейте, когда тест зелёный.

## Лицензия

Файлы этого репозитория: MIT ([LICENSE](LICENSE)). MySQL Community Server в образе: GPL-2.0 (Oracle).
