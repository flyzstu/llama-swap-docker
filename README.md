# llama-swap-docker

精简版 `llama-swap` 定制 CUDA 镜像构建仓库。不 fork 上游源码，直接基于上游官方镜像 [`ghcr.io/mostlygeek/llama-swap:cuda`](https://github.com/mostlygeek/llama-swap) 叠加编译 `turbo` 与 `ik_llama.cpp` 后端，彻底告别代码合并冲突。

## 内置推理后端

| 二进制路径 | 来源仓库 | 适用场景 |
| :--- | :--- | :--- |
| `/app/llama-server` | `ggml-org/llama.cpp`（随上游官方镜像自动更新） | 通用主力（原生支持 Qwen4、Qwen3.5、Gemma4、Spark、Qwen3-Coder 等） |
| `/app/llama-server-turbo` | `TheTom/llama-cpp-turboquant` | 支持 **TurboQuant KV-cache** 超低比特长上下文与 **MTP** 投机采样 |
| `/app/llama-server-ik` | `ikawrakow/ik_llama.cpp` | 超大 MoE CPU+GPU 混合推理、FlashMLA 及专属 `IQ_KS/KT` 低比特量化 |

## 镜像地址

* 滚动最新：`ghcr.io/flyzstu/llama-swap-docker:cuda`（别名 `cuda-turbo-ik`）
* 固定版本：`ghcr.io/flyzstu/llama-swap-docker:<llama-swap版本>-cuda-<llama.cpp版本>`

## 快速使用

```bash
docker run -d --name llama-swap \
  --gpus all \
  -p 9292:8080 \
  -v /mnt/docker/models:/models \
  ghcr.io/flyzstu/llama-swap-docker:cuda \
  -config /models/config.yml -watch-config
```

在 `config.yml` 中按模型切换后端：

```yaml
models:
  qwen4-35b-a3b:
    cmd: /app/llama-server --host 127.0.0.1 --port ${PORT} --model /models/...
  turbo-model:
    cmd: /app/llama-server-turbo --host 127.0.0.1 --port ${PORT} --model /models/...
  ik-moe-model:
    cmd: /app/llama-server-ik --host 127.0.0.1 --port ${PORT} --model /models/...
```

## 自动更新与保活机制

* GitHub Actions 每天北京时间 **13:30** 自动检测 `mostlygeek/llama-swap`、`ggml-org/llama.cpp`、`TheTom/llama-cpp-turboquant`、`ikawrakow/ik_llama.cpp` 四个上游仓库的更新。
* 任一上游有新版本时自动构建并推送镜像，同时将本次构建的组件版本记录追加到 [`CHANGELOG.md`](./CHANGELOG.md) 并自动提交，避免触发 GitHub Actions 60 天无提交自动停用限制。
