# ysp-python Docker 部署

> **用途声明（重要）**：本仓库仅用于**个人私有化测试**。该脚本是一个"央视频全频道直播代理"，通过模拟电视设备身份访问央视频接口获取直播流，此类访问方式**不符合央视频的服务条款（ToS），并可能涉及合规风险**。请仅在自建、私有、个人测试场景使用，**不要公开分发、不要商用、不要对外提供公共服务**。因使用产生的任何后果由使用者自行承担。

原脚本：`ysp-live-v20261124.py`（纯 Python 标准库，无第三方依赖）。本仓库把它打包成最小 Docker 镜像，并通过 GitHub Actions 构建后发布到 **Releases**。**仓库内的原始脚本不做任何修改。**

---

## 目录结构

```
.
├── Dockerfile                     # python:3.11-alpine + Node.js（4K/WASM 引擎）
├── .dockerignore
├── docker-compose.yml             # 一键部署（推荐）
├── ysp-live-v20261124.py          # 脚本本体（原始下载版，未修改）
├── ysp-engine.js                  # Web WASM 伴生引擎（4K/高码率，Node 运行）
├── .github/workflows/
│   └── docker-image.yml           # CI：构建多架构镜像并发布到 GitHub Releases
└── README.md
```

---

## 一、前置要求

- 已安装 Docker（推荐 Docker 20.10+；Linux / macOS / Windows 均可）
- 若使用 CI 构建的镜像：到仓库 **Releases** 页下载对应架构的 `tar.gz` 即可（无需登录任何镜像仓库）

---

## 二、快速开始（3 种方式，任选其一）

### 方式一：本地构建 + 运行（最简单）

在仓库根目录执行：

```bash
# 1) 构建镜像
docker build -t ysp-python:latest .

# 2) 运行（后台 + 数据持久化 + 端口映射）
docker run -d \
  --name ysp-python \
  --restart unless-stopped \
  -p 28767:28767 \
  -v ysp-python-data:/data \
  ysp-python:latest

# 3) 看日志 / 验证是否起来
docker logs -f ysp-python
curl -s http://127.0.0.1:28767/health
```

浏览器或播放器打开 **`http://<你的机器IP>:28767/all.m3u`** 即可。

### 方式二：docker compose（推荐，配置都在文件里）

```bash
docker compose up -d --build      # 构建并后台启动
docker compose logs -f            # 看日志
docker compose down               # 停止并移除容器（数据卷保留）
```

### 方式三：使用 CI 构建好的镜像（从 GitHub Releases 下载）

GitHub Actions 会把每次构建的镜像打成 `tar.gz` 附件，发布到仓库的 **Releases** 页面。步骤：

1. 打开仓库的 **Releases** 页，下载对应架构附件：`ysp-python-amd64.tar.gz` 或 `ysp-python-arm64.tar.gz`
2. 导入并运行（导入后镜像名为 `ysp-python:latest`）：

```bash
docker load -i ysp-python-amd64.tar.gz       # 按你的架构选 amd64 / arm64
docker run -d --name ysp-python --restart unless-stopped \
  -p 28767:28767 -v ysp-python-data:/data \
  ysp-python:latest
```

---

## 三、启动参数（覆盖 Dockerfile 的 CMD）

`docker run` 镜像名后面的参数会作为脚本参数传入。格式：`<端口> [选项...]`

```bash
# 例：改成容器内 9000 端口 + 只走 1080p（不启用设备协议）
docker run -d -p 9000:9000 ysp-python:latest 9000 --no-4k
```

| 参数 | 说明 | 默认 |
|------|------|------|
| `port` | 监听端口（位置参数，第一个） | `28767` |
| `--bind` | 监听地址 | `0.0.0.0` |
| `--data-dir` | 数据持久化目录（也可用环境变量 `YSP_DATA_DIR`） | `/data` |
| `--cache-mb` | TS 分片内存缓存（MB） | `200` |
| `--no-4k` | 不启用设备协议，全部走 1080p（最稳、最省资源） | 关 |
| `--only-4k` | 仅 4K/8K 频道走设备协议 | 关 |
| `--links-per-device` | 单设备高码率链接配额 | `6` |
| `--zap-debounce` | 换台防抖秒数 | `10.0` |
| `--timeout` | 设备协议 HTTP 超时（秒） | `10.0` |
| `--no-engine` | 不启动 Web WASM 伴生引擎（纯 Python 模式建议带上） | 关 |

> 说明：`--engine-port`（默认 8787）是 Web WASM 伴生引擎端口。**本镜像已内置 `ysp-engine.js` 并安装 Node.js，默认启用该引擎**（4K/高码率）；如需退回纯 Python，启动加 `--no-engine` 即可。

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

## 五、数据持久化（群晖 / 绑定挂载说明）

脚本把「设备身份 / 缓存状态」写到 `YSP_DATA_DIR`（容器内 `/data`）。

- **推荐（compose / 群晖）：绑定挂载 `./data:/data`**。数据落在 `docker-compose.yml` 同级的 `data/` 目录——群晖即 `/volume1/docker/ysp-python/data`，在 **File Station 里可见、可备份、可迁移**（命名卷藏在 `@docker/volumes` 下，不便管理，故不采用）。
- **权限**：群晖上 `./data` 属主通常是 root，容器默认非 root(uid 10001) 写不进去；compose 已用 `user: "0:0"`（root）运行解决。
- **重置**：`docker compose down` 后 `rm -rf ./data`，再 `docker compose up -d`，即重新生成设备身份。
- 若用普通 `docker run`（非 compose）：也可继续用命名卷 `-v ysp-python-data:/data`，重置用 `docker volume rm ysp-python-data`。

---

## 六、常见问题（FAQ）

**1）`/data` 提示"写入受限、状态保持内存模式"？**
这是权限问题：容器默认以非 root(uid 10001) 运行，绑定挂载的宿主机目录属主不是该 uid 就写不进。
- 用 compose 时已默认 `user: "0:0"`（root）+ `./data` 绑定挂载，群晖上可直接写，无需额外操作；
- 若你手动 `docker run` 且用 bind mount：加 `--user 0:0`，或 `sudo chown -R 10001:10001 ./data`；也可改用命名卷。

**2）端口被占用？**
改端口：`docker run -p 9000:9000 ... ysp-python:latest 9000`（宿主端口和容器端口都改）。

**3）日志时间戳是 UTC（差 8 小时）？**
`python:3.11-alpine` 默认无 tzdata。如需要本地时间，在 Dockerfile 里加 `RUN apk add --no-cache tzdata`（Alpine 用 apk，不是 apt-get），再设 `ENV TZ=Asia/Shanghai`。

**4）镜像多大？**
基础镜像是最小的 `python:3.11-alpine`；为启用 4K/WASM 又叠加了 Alpine 的 `nodejs`。纯 Python 版约 45–55MB，**加 Node.js 后大致 ~100MB 量级**（具体以实际 build 为准）——这是保留 4K 的代价。

**5）4K / WASM 引擎怎么启用？想关掉呢？**
镜像已内置 `ysp-engine.js` 并安装了 Node.js，**默认启用 WASM 引擎**（4K/高码率走引擎），脚本启动时会自动拉起 `node ysp-engine.js`。
- 退回纯 Python（仅 1080p）：启动加 `--no-4k --no-engine`，例如 `docker run … ysp-python:latest 28767 --no-4k --no-engine`。
- 说明：镜像内运行的是**原始脚本本身、未做任何代码修改**；若个别播放器出现白屏，属引擎分片扩展名的已知问题（根因与处理见 `ysp-live-fix-notes.md`），本仓库不改动原始脚本。

**6）想开机自启 / 崩溃自动重启？**
`docker run` 已带 `--restart unless-stopped`；compose 里已配 `restart: unless-stopped`。

---

## 七、CI（GitHub Actions）说明

`.github/workflows/docker-image.yml` 在以下时机触发：

- 推送 `v*` 标签
- 在 Actions 页面手动 `Run workflow`（可填写 release 标签）

流程：

1. **构建**：用 Buildx 分别构建 `linux/amd64` 和 `linux/arm64` 镜像，各导出为 `ysp-python-<arch>.tar.gz`。
2. **冒烟测试**：载入 amd64 镜像、`docker run` 起来、`curl /health` 返回 `ok` 才继续。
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
