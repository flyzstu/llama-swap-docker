# 极简打包 Containerfile：直接基于上游官方 llama-swap 镜像，COPY 并行编好的两个后端二进制
ARG BASE=ghcr.io/mostlygeek/llama-swap:cuda

FROM ${BASE}

ARG UID=0
ARG GID=0

COPY --chown=${UID}:${GID} bin/llama-server-turbo /app/llama-server-turbo
COPY --chown=${UID}:${GID} bin/llama-server-ik /app/llama-server-ik

RUN chmod +x /app/llama-server-turbo /app/llama-server-ik \
    && test -x /app/llama-server \
    && test -x /app/llama-server-turbo \
    && test -x /app/llama-server-ik
