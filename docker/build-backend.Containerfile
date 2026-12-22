# 通用后端编译 Containerfile（配合 docker buildx --output type=local 导出静态二进制）
ARG CUDA_BUILDER_IMAGE=nvidia/cuda:12.9.1-devel-ubuntu24.04

FROM ${CUDA_BUILDER_IMAGE} AS builder

ARG REPO_URL
ARG COMMIT
# 目标 GPU 为 RTX A5500 (sm_86)，只编译对应架构避免 nvcc 重复生成 5 份代码
ARG CMAKE_CUDA_ARCHITECTURES="86"
ARG EXTRA_CMAKE_FLAGS=""

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake git ca-certificates python3 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git init repo \
    && cd repo \
    && git remote add origin "${REPO_URL}" \
    && git fetch --depth=1 origin "${COMMIT}" \
    && git checkout FETCH_HEAD

WORKDIR /src/repo
RUN cmake -B build \
        -DGGML_NATIVE=OFF \
        -DBUILD_SHARED_LIBS=OFF \
        -DCMAKE_BUILD_TYPE=Release \
        -DLLAMA_BUILD_TESTS=OFF \
        -DGGML_CUDA=ON \
        -DGGML_VULKAN=OFF \
        "-DCMAKE_CUDA_ARCHITECTURES=${CMAKE_CUDA_ARCHITECTURES}" \
        "-DCMAKE_CUDA_FLAGS=-allow-unsupported-compiler" \
        ${EXTRA_CMAKE_FLAGS} \
    && cmake --build build --config Release -j"$(nproc)" --target llama-server \
    && ls -la build/bin/llama-server

FROM scratch AS export
COPY --from=builder /src/repo/build/bin/llama-server /llama-server
