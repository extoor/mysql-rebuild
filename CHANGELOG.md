# Changelog

One entry per image release tag (`<mysql-version>-sec[-r<n>]`, see release.env); the top one must match the Dockerfile
and release.env (checked by the checks workflow).

## 8.4.13-sec-r2

2026-12-20

- Rebuild for Oracle Linux package fixes released since r1: glibc (CVE-2026-146838) and libxml2
  (CVE-2026-137067, -137068, -137072, -137073, -137075), all HIGH.
- Dependabot: the MySQL ignore rule names the image `library/mysql`, so 26.x (Innovation) is no longer proposed.

## 8.4.13-sec

2026-12-14

- First build: MySQL Community Server 8.4.13 (docker.io/library/mysql:8.4.13, Oracle Linux 9 slim) pinned by digest;
  Oracle Linux packages upgraded with the MySQL repositories disabled (openssl 3.5.10, zstd); MySQL Shell and gosu
  removed; runs as `mysql` (999:999). Upstream image 8.4.13: 63 HIGH / CRITICAL by trivy (openssl, zstd, the Python
  libraries of MySQL Shell, gosu built with Go 1.24.6).
