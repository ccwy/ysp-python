# ysp-python — 央视频全频道直播代理（含 4K / WASM 引擎）
# Python 脚本本身纯标准库；伴生引擎 ysp-engine.js 只用 Node 内置模块（http/https/crypto/url），
# 无需 npm install。基础镜像用最小的 Alpine 版 Python，再叠加 Alpine 的 nodejs 以启用 4K/WASM 引擎。
FROM python:3.11-alpine

# PYTHONUNBUFFERED：日志实时输出；PYTHONDONTWRITEBYTECODE：不生成 .pyc；YSP_DATA_DIR：持久化目录
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    YSP_DATA_DIR=/data

# 安装 Node.js 运行时（仅用于运行 ysp-engine.js，不装 npm 依赖）
RUN apk add --no-cache nodejs

WORKDIR /app

# 拷贝脚本本体 + 伴生引擎（引擎与脚本同目录，脚本启动时会自动 `node ysp-engine.js <engine_port>`）
COPY ysp-live-v20261124.py /app/ysp-live-v20261124.py
COPY ysp-engine.js /app/ysp-engine.js

# 持久化目录 + 非 root 用户（Alpine 用 addgroup/adduser）
RUN mkdir -p /data \
    && addgroup -g 10001 ysp \
    && adduser -D -u 10001 -G ysp -s /sbin/nologin ysp \
    && chown -R ysp:ysp /data /app
VOLUME ["/data"]

# 28767：对外服务端口。8787：引擎内部端口（仅容器内 127.0.0.1，无需对外暴露）
EXPOSE 28767

USER ysp

# 默认不传 --no-engine → 自动启用 WASM 引擎（4K/高码率走引擎）。
# 退回纯 Python/1080p：docker run … ysp-python:latest 28767 --no-4k --no-engine
ENTRYPOINT ["python3", "/app/ysp-live-v20261124.py"]
CMD ["28767"]
