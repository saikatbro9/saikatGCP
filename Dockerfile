FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y \
    curl unzip ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN curl -L -o xray.zip https://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-64.zip \
    && unzip xray.zip && chmod +x xray && mv xray /usr/local/bin/ \
    && rm xray.zip config.json LICENSE README.md 2>/dev/null || true

COPY config.json /config.json

CMD ["/usr/local/bin/xray", "run", "-c", "/config.json"]
