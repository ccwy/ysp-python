# ysp-python Docker 部署

> **用途声明（重要）**：本仓库仅用于**个人私有化测试**。该脚本是一个"央视频全频道直播代理"，通过模拟电视设备身份访问央视频接口获取直播流，此类访问方式**不符合央视频的服务条款（ToS），并可能涉及合规风险**。请仅在自建、私有、个人测试场景使用，**不要公开分发、不要商用、不要对外提供公共服务**。因使用产生的任何后果由使用者自行承担。

原脚本：`ysp-live-v20261124.py`（纯 Python 标准库，无第三方依赖）。本仓库通过 GitHub Actions 构建 **纯 1080p 版** Docker 镜像并发布到 **Releases**；使用时**从 Releases 下载镜像**、用 `docker-compose.yml` 直接运行（**无需本地编译**）。**原始脚本不做任何修改**——本仓库只在打包层移除了 4K / WASM 伴生引擎（不安装 Node.js、不打包 `ysp-engine.js`），镜像默认以 `28767 --no-4k --no-engine` 启动，全部频道走 1080p。

---

## 目录结构

```
.
├── Dockerfile                     # 仅供 CI 构建镜像（python:3.11-alpine，纯 1080p，不含 Node.js）
├── .dockerignore
├── docker-compose.yml             # 直接运行（用 Releases 镜像，无需 build；已配 root / DNS / --no-4k --no-engine）
├── ysp-live-v20261124.py          # 脚本本体（原始下载版，未修改）
├── .github/workflows/
│   └── docker-image.yml           # CI：构建多架构镜像并发布到 GitHub Releases
└── README.md
```

---

## 一、前置要求

- 已安装 Docker 或群晖 Container Manager（含 docker compose）
- 到仓库 **Releases** 页下载对应架构的镜像：`ysp-python-amd64.tar.gz` 或 `ysp-python-arm64.tar.gz`

---

## 二、快速开始（镜像来自 Releases，无需编译）

> 导入后镜像名为 `ysp-python:latest`。

### 方式一（推荐）：docker compose

```bash
# 1) 导入镜像（按你的架构选 amd64 / arm64）
docker load -i ysp-python-amd64.tar.gz

# 2) 启动（compose 已配好：bridge 网络、端口 28767、./data 持久化、root 运行、固定 DNS、纯 1080p，无需 build）
docker compose up -d

# 3) 日志 / 健康检查
docker compose logs -f
curl -s http://127.0.0.1:28767/health
```

浏览器/播放器打开 **`http://<你的机器IP>:28767/all.m3u`**。

### 方式二：直接用 docker run（不用 compose）

```bash
docker run -d --name ysp-python --restart unless-stopped \
  --network bridge -p 28767:28767 \
  --user 0:0 \
  -v "$(pwd)/data:/data" \
  ysp-python:latest
```

> 镜像默认 CMD 已带 `28767 --no-4k --no-engine`（纯 1080p），无需再加参数。这里的 `--user 0:0` 是为了让宿主机的 `./data` 可读写（原因见第五节）；不加会退回镜像内的 `USER ysp`，可能报 `Permission denied` 权限告警。

---

## 三、启动参数（覆盖镜像默认 CMD）

`docker run` 镜像名后面的参数会作为脚本参数传入。格式：`<端口> [选项...]`

```bash
# 例：改成容器内 9000 端口（仍为纯 1080p；顺带以 root 运行避免数据目录权限问题）
docker run -d --user 0:0 -p 9000:9000 -v "$(pwd)/data:/data" \
  ysp-python:latest 9000 --no-4k --no-engine
```

| 参数 | 说明 | 默认 |
|------|------|------|
| `port` | 监听端口（位置参数，第一个；脚本本身默认 8767，镜像 CMD 设为 28767） | `28767` |
| `--bind` | 监听地址 | `0.0.0.0` |
| `--data-dir` | 数据持久化目录（也可用环境变量 `YSP_DATA_DIR`） | `/data` |
| `--cache-mb` | TS 分片内存缓存（MB） | `200` |
| `--no-4k` | 不启用设备协议，全部走 1080p（最稳、最省资源） | 关（**镜像默认开启**） |
| `--only-4k` | 仅 4K/8K 频道走设备协议 | 关 |
| `--links-per-device` | 单设备高码率链接配额 | `6` |
| `--zap-debounce` | 换台防抖秒数 | `10.0` |
| `--timeout` | 设备协议 HTTP 超时（秒） | `10.0` |
| `--engine-port` | Web WASM 引擎端口 | `8787` |
| `--no-engine` | 不启动 Web WASM 伴生引擎 | 关（**镜像默认开启**） |

> **重要**：本镜像**已移除 4K / WASM 伴生引擎**（不含 `ysp-engine.js`、不安装 Node.js），默认启动即 `--no-4k --no-engine`，全部频道走 1080p。上表中 `--only-4k / --links-per-device / --zap-debounce / --timeout / --engine-port / --no-engine` 都是**设备协议 / 引擎相关**参数，只有当你自行用原始脚本 + `ysp-engine.js` 重建"含 4K"镜像时才用得上；本镜像保持默认即可（这些默认不会启用 4K 或引擎）。

---

## 四、访问地址与播放器使用

服务起来后，可用下面这些地址：

| 地址 | 用途 |
|------|------|
| `http://<IP>:28767/all.m3u` | **全频道订阅**（央视 30 + 卫视 34，共 64 路），填到播放器即可 |
| `http://<IP>:28767/health` | 健康检查（返回 JSON，`ok:true` 表示正常） |
| `http://<IP>:28767/diag` | 实时诊断日志 |
| `http://<IP>:28767/<channel>.m3u8` | 单个频道，如 `/cctv1.m3u8`、`/cctv5.m3u8` |

**播放器**：在手机上把上面的 `all.m3u` 地址导入到支持 m3u 的播放器即可，例如：

- 安卓/iOS：**VLC**、**TiviMate**、**IPTV**、**Kodi**
- Windows：**PotPlayer**、**VLC**
- 电视盒子：**TiviMate**、**Kodi**

同一局域网内，用「宿主机 IP:28767」访问，而不是 `127.0.0.1`。

---

## 五、数据持久化

- 数据目录**绑定挂载**到 `docker-compose.yml` 同级的 `./data`（群晖即 `/volume1/docker/ysp-python/data`），File Station 里可见、可备份、可迁移（不使用命名卷）。
- 容器**以 root 运行**（compose 里已设 `user: "0:0"`），因此无论宿主机 `./data` 的属主是谁都可读写，可正常持久化设备身份 / 缓存状态（不会退化为"内存模式"）。
- 重置：`docker compose down` → 删除 `./data` 目录 → `docker compose up -d`，即重新生成设备身份。

---

## 六、常见问题（FAQ）

**1）`/data` 写不进去、提示"状态保持内存模式"（`Permission denied: '/data/.perm_test_*'`）？**
本 compose 已用 `user: "0:0"` 以 root 运行，一般不会再出现。若你手动 `docker run` 遇到，通常是没加 `--user 0:0`（退回镜像内 `USER ysp`），加上 `--user 0:0`，或把宿主机 `./data` 目录属主改成可写即可。

**2）端口被占用？**
改端口：`docker run -p 9000:9000 ... ysp-python:latest 9000`（宿主端口和容器端口都改）。

**3）日志时间戳是 UTC（差 8 小时）？**
本镜像**已内置 tzdata 并默认 `TZ=Asia/Shanghai`**（Dockerfile 里 `apk add --no-cache tzdata` + `ENV TZ=Asia/Shanghai`），日志即按上海时间输出，无需手动改。若旧镜像仍显示 UTC，换成用本仓库新构建的镜像即可；如需其它时区，覆盖 compose 的 `TZ` 环境变量即可。

**4）镜像多大？**
本镜像已移除 Node.js / WASM 引擎，基础镜像只剩最小的 `python:3.11-alpine`，**约 45–55MB**（具体以实际 build 为准）。

**5）4K / WASM 引擎怎么启用？**
本仓库镜像**已移除** 4K / WASM 伴生引擎：不安装 Node.js、不打包 `ysp-engine.js`，启动即 `--no-4k --no-engine`，**仅 1080p**。
- 想保持纯 1080p：这是默认行为，无需任何操作。
- 若确实需要 4K / 高码率：请自行获取原始脚本 + `ysp-engine.js`，在安装了 Node.js 的环境自行构建运行（本仓库不提供该形态）。
- 附带好处：1080p 走 JCE / bkliveinfo，分片地址带 `.ts` 扩展名，可避免此前引擎分片地址无扩展名导致部分播放器"白屏"的问题。

**6）启动日志出现 `failed to lookup address: [Errno -3] Try again`（或"4K/高码率暂走 1080p 回退"）？**
这是 DNS 临时解析失败（`EAI_AGAIN`，errno -3），多见于容器刚启动时宿主机 DNS 尚未就绪。本 compose 已固定 `dns: 223.5.5.5 / 119.29.29.29`，一般可避免；即使偶发也属瞬时抖动，重试后会自动恢复。本镜像为纯 1080p，不依赖设备协议注册，即使出现也不影响正常播放。

**7）想开机自启 / 崩溃自动重启？**
`docker run` 已带 `--restart unless-stopped`；compose 里已配 `restart: unless-stopped`。

---

## 七、CI（GitHub Actions）说明

`.github/workflows/docker-image.yml` 在以下时机触发：

- 推送 `v*` 标签
- 在 Actions 页面手动 `Run workflow`（可填写 release 标签）

流程：

1. **构建**：用 Buildx 分别构建 `linux/amd64` 和 `linux/arm64` 镜像，各导出为 `ysp-python-<arch>.tar.gz`（镜像为纯 1080p，不含 Node.js / WASM 引擎）。
2. **冒烟测试**：载入 amd64 镜像、`docker run … 28767 --no-4k --no-engine` 起来、`curl /health` 返回 `ok` 才继续。
3. **发布**：把两个架构的 `tar.gz` 作为附件发布到 GitHub **Release**（**不推送到 GHCR**）。

> 无需额外 secret：发布 Release 使用内置 `GITHUB_TOKEN`（workflow 已声明 `permissions: contents: write`）。

---

## 八、创建私有 GitHub 仓库并推送

本沙箱内没有 GitHub 凭证 / `gh` / Docker，所以仓库已在本地 `git commit` 好。你在**自己的机器上**执行下面任一方式即可创建私有仓库并推送，随后打 `v*` 标签 / 手动运行即可触发构建并把镜像发布到 Releases。

**方式 A：使用 `gh` CLI（最省事）**

```bash
cd ysp-python
gh auth login                        # 首次需登录
gh repo create ysp-python --private --source=. --remote=origin --push
```

**方式 B：纯 git**

```bash
cd ysp-python
git remote add origin https://github.com/<你的用户名>/ysp-python.git
git branch -M main
git push -u origin main
# （先在 GitHub 网页端 New repository 里建一个空的 private 仓库）
```

推送后：打标签 `git tag v20261124 && git push origin v20261124`（或在 Actions 页手动 Run workflow），构建产物会出现在仓库 **Releases** 页。
