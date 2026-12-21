# llama-swap 定制 CUDA 镜像（官方 llama-server + turbo 双后端）
#
# 基础镜像直接使用上游官方镜像 ghcr.io/mostlygeek/llama-swap:cuda（或 cuda13），
# 无需维护 llama-swap 源码，永远自动同步上游最新 llama-swap 与官方 llama-server。
#
# 内置后端：
#   1. /app/llama-server        上游官方最新 llama.cpp（支持 Qwen4 / Gemma4 / Spark / Qwen3.5 等）
#   2. /app/llama-server-turbo  TheTom/llama-cpp-turboquant（支持 TurboQuant KV-cache + MTP）

ARG BASE=ghcr.io/mostlygeek/llama-swap:cuda
ARG CUDA_BUILDER_IMAGE=nvidia/cuda:12.9.1-devel-ubuntu24.04

FROM ${CUDA_BUILDER_IMAGE} AS turbo-builder

ARG TURBO_COMMIT=61bb11f5cbfa28e4f8a5d31ef014e16adfb7ef59
ARG CMAKE_CUDA_ARCHITECTURES="75;80;86;89;90"

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake git ca-certificates python3 xxd \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git init llama-turbo \
    && cd llama-turbo \
    && git remote add origin https://github.com/TheTom/llama-cpp-turboquant.git \
    && git fetch --depth=1 origin "${TURBO_COMMIT}" \
    && git checkout FETCH_HEAD

WORKDIR /src/llama-turbo
RUN cmake -B build \
        -DGGML_NATIVE=OFF \
        -DBUILD_SHARED_LIBS=OFF \
        -DCMAKE_BUILD_TYPE=Release \
        -DLLAMA_BUILD_TESTS=OFF \
        -DLLAMA_BUILD_WEBUI=OFF \
        -DGGML_CUDA=ON \
        -DGGML_CUDA_NCCL=OFF \
        -DGGML_VULKAN=OFF \
        "-DCMAKE_CUDA_ARCHITECTURES=${CMAKE_CUDA_ARCHITECTURES}" \
        "-DCMAKE_CUDA_FLAGS=-allow-unsupported-compiler" \
    && cmake --build build --config Release -j"$(nproc)" --target llama-server \
    && ls -la build/bin/llama-server

FROM ${BASE}

ARG UID=0
ARG GID=0

COPY --from=turbo-builder --chown=${UID}:${GID} /src/llama-turbo/build/bin/llama-server /app/llama-server-turbo

RUN test -x /app/llama-server && test -x /app/llama-server-turbo
