# ysp-python — 央视频全频道直播代理（纯 1080p，已移除 4K / WASM 引擎）
# 纯标准库 Python，无 npm / Node 依赖；默认走 1080p JCE / bkliveinfo。
FROM python:3.11-alpine

# PYTHONUNBUFFERED：日志实时输出；PYTHONDONTWRITEBYTECODE：不生成 .pyc；
# YSP_DATA_DIR：持久化目录；TZ：时区（日志按上海时间）
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    YSP_DATA_DIR=/data \
    TZ=Asia/Shanghai

WORKDIR /app

# 只拷贝脚本本体（不再拷贝 / 安装 4K WASM 伴生引擎 ysp-engine.js，也不再安装 Node.js）
COPY ysp-live-v20261124.py /app/ysp-live-v20261124.py

# 安装 tzdata 并设上海时区：Alpine 默认不带时区库，缺 tzdata 时 TZ 不生效会退回 UTC。
# 同时创建持久化目录与运行用户。
RUN apk add --no-cache tzdata \
    && cp /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \
    && echo "Asia/Shanghai" > /etc/timezone \
    && mkdir -p /data \
    && addgroup -g 10001 ysp \
    && adduser -D -u 10001 -G ysp -s /sbin/nologin ysp \
    && chown -R ysp:ysp /data /app
VOLUME ["/data"]

# 28767：对外服务端口
EXPOSE 28767

USER ysp

# 默认强制纯 1080p：--no-4k 关闭设备协议并发池，--no-engine 不启动 WASM 引擎
ENTRYPOINT ["python3", "/app/ysp-live-v20261124.py"]
CMD ["28767", "--no-4k", "--no-engine"]
