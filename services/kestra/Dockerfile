# Kestra for Railway: the official slim image (core plugins, 245 MB) pinned by
# digest, plus the script, notification, Git and Postgres plugins most flows
# need, and a start wrapper that writes the configuration (Postgres, basic
# auth, plugins on the volume) from the template variables.
ARG KESTRA_IMAGE=kestra/kestra:v2.0.11-slim@sha256:a4c6721a755d3bd9c88e6829877515e3a5a24d4791bad491f73d2ed0b3f2febb
FROM ${KESTRA_IMAGE}

# Script tasks run as local processes (no Docker on Railway), so the image needs
# the interpreters: Python 3 with venv/pip and Node.js from the base image's Ubuntu
# archive (unpinned on purpose: archive versions are replaced, rule 8.27).
USER root
RUN printf 'Acquire::Retries "5";\n' > /etc/apt/apt.conf.d/80-retries && \
    for i in 1 2 3 4 5; do apt-get update && break; echo "apt-get update failed ($i)"; sleep 10; done && \
    apt-get install -y --no-install-recommends python3 python3-venv python3-pip nodejs npm && \
    rm -rf /var/lib/apt/lists/* && python3 --version && node --version
USER kestra

# Pinned plugin releases from Maven Central (versions stay downloadable).
RUN for i in 1 2 3 4 5; do \
      /app/kestra plugins install \
        io.kestra.plugin:plugin-script-python:1.18.9 \
        io.kestra.plugin:plugin-script-shell:1.18.9 \
        io.kestra.plugin:plugin-script-node:1.18.9 \
        io.kestra.plugin:plugin-notifications:1.3.0 \
        io.kestra.plugin:plugin-jdbc-postgres:3.1.3 \
        io.kestra.plugin:plugin-git:4.6.4 && break; \
      echo "plugin install failed (attempt $i), retrying"; sleep 10; \
    done && ls /app/plugins

# Railway volumes mount root-owned; the upstream compose file runs Kestra as root too.
USER root
COPY --chmod=0755 railway/ /app/railway/

ENTRYPOINT []
CMD ["/app/railway/start.sh"]
