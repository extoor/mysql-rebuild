# MySQL Community Server (the official image docker.io/library/mysql) rebuilt so that it has no known HIGH / CRITICAL
# vulnerability and runs as a non-root user. The MySQL server itself is the one of the upstream image, unchanged:
#   - the Oracle Linux packages are upgraded, with the MySQL repositories disabled, so mysqld keeps its version
#     (the test checks it);
#   - MySQL Shell (mysql-shell, with its own Python and libraries) is removed: the server and the entrypoint do not
#     use it;
#   - gosu is removed: it only switches from root to mysql, and the image runs as mysql (999:999) from the start,
#     so the entrypoint never calls it.
# The upstream image is pinned by digest; Dependabot proposes 8.4 patch releases.
FROM docker.io/library/mysql:8.4.13@sha256:32e5836cf9530d670b55a27114f647c7d6bca27efacb87b47f83b41e7362c378

USER root
RUN set -eux; \
    microdnf -y upgrade --disablerepo=mysql8.4-server-minimal --disablerepo=mysql-tools-community; \
    microdnf -y remove mysql-shell; \
    rm -f /etc/yum.repos.d/mysql-community-tools.repo /usr/local/bin/gosu; \
    microdnf clean all; \
    rm -rf /var/cache/dnf /var/cache/yum /var/log/dnf*; \
    ! command -v mysqlsh; \
    mysqld --version; \
    mysql --version

USER 999:999
