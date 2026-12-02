# ysp-live — 央视频全频道直播代理
# 纯 Python 标准库实现，无第三方依赖。
# 采用官方最小的 Alpine 版 Python 镜像（Alpine 底包本身约 5MB），尽量压缩最终体积。
# python:3.11-alpine 已自带 ca-certificates，脚本 HTTPS 访问 cctv.cn 可正常校验证书。
FROM python:3.11-alpine

# PYTHONUNBUFFERED：日志实时输出到 docker logs（不加会延迟/丢行）
# PYTHONDONTWRITEBYTECODE：不生成 .pyc
# YSP_DATA_DIR：脚本读取的持久化目录默认值
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    YSP_DATA_DIR=/data

WORKDIR /app

# 只拷贝脚本本体（无 requirements.txt，无需 pip install）
COPY ysp-live-v20261124.py /app/ysp-live-v20261124.py

# 持久化目录 + 非 root 用户（Alpine 用 addgroup/adduser，命令与 Debian 的 useradd 不同）
RUN mkdir -p /data \
    && addgroup -g 10001 ysp \
    && adduser -D -u 10001 -G ysp -s /sbin/nologin ysp \
    && chown -R ysp:ysp /data /app
VOLUME ["/data"]

# 服务端口（脚本默认 8767）
# 8787 是 Web WASM 伴生引擎端口，仅在镜像内提供 ysp-engine.js 时才会启用；纯 Python 模式下用不到
EXPOSE 8767

USER ysp

# ENTRYPOINT 固定为脚本；CMD 传入监听端口，docker run 末尾追加参数即可覆盖
# 例：docker run ... ysp-live 9000 --no-4k
ENTRYPOINT ["python3", "/app/ysp-live-v20261124.py"]
CMD ["8767"]
