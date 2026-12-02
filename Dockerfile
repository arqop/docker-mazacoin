# syntax=docker/dockerfile:1
FROM debian:bookworm-slim AS fetch
ARG TARGETARCH
ARG MAZA_VERSION=0.16.4
ARG MAZA_ARCHIVE_SHA256=961fdf6a611e940044bdecceedf9db445a9e1c8167750b5d23bf0f6536eaca45
RUN test "$TARGETARCH" = amd64 || { echo "MazaCoin v${MAZA_VERSION} binary is pinned for linux/amd64" >&2; exit 1; }
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl tar \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /tmp/maza
RUN curl --fail --silent --show-error --location --retry 3 \
      "https://github.com/MazaCoin/maza/releases/download/${MAZA_VERSION}/maza-${MAZA_VERSION}-x86_64-linux-gnu.tar.gz" \
      -o maza.tar.gz \
    && echo "${MAZA_ARCHIVE_SHA256}  maza.tar.gz" | sha256sum --check --strict \
    && tar -xzf maza.tar.gz \
    && install -Dm755 "maza-${MAZA_VERSION}/bin/mazad" /out/mazad \
    && install -Dm755 "maza-${MAZA_VERSION}/bin/maza-cli" /out/maza-cli \
    && install -Dm755 "maza-${MAZA_VERSION}/bin/maza-tx" /out/maza-tx

FROM debian:bookworm-slim
ARG MAZA_VERSION=0.16.4
LABEL org.opencontainers.image.title="MazaCoin Core" \
      org.opencontainers.image.description="MazaCoin official Linux release binary, checksum verified" \
      org.opencontainers.image.source="https://github.com/arqop/docker-mazacoin" \
      org.opencontainers.image.documentation="https://github.com/arqop/docker-mazacoin" \
      org.opencontainers.image.version="${MAZA_VERSION}" \
      org.opencontainers.image.url="https://github.com/MazaCoin/maza"
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates libboost-chrono1.74.0 libboost-filesystem1.74.0 \
      libboost-program-options1.74.0 libboost-system1.74.0 libboost-thread1.74.0 \
      libevent-2.1-7 libevent-pthreads-2.1-7 libssl3 libstdc++6 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system --gid 10001 maza \
    && useradd --system --uid 10001 --gid 10001 --create-home --home-dir /home/maza --shell /usr/sbin/nologin maza \
    && mkdir -p /home/maza/.maza /usr/share/doc/mazacoin \
    && chown -R 10001:10001 /home/maza
COPY --from=fetch /out/ /usr/local/bin/
COPY licenses/upstream-COPYING /usr/share/doc/mazacoin/upstream-COPYING
RUN mazad -version && maza-cli -version
ENV HOME=/home/maza
WORKDIR /home/maza
COPY --chmod=755 docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
USER 10001:10001
VOLUME ["/home/maza/.maza"]
EXPOSE 12835
HEALTHCHECK --interval=30s --timeout=10s --start-period=2m --retries=5 CMD maza-cli -datadir=/home/maza/.maza -rpcconnect=127.0.0.1 -rpcport=12832 getblockcount >/dev/null || exit 1
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["-datadir=/home/maza/.maza", "-daemon=0", "-server=1", "-printtoconsole", "-port=12835", "-rpcport=12832", "-rpcbind=127.0.0.1", "-rpcbind=10.240.19.2", "-rpcallowip=127.0.0.1", "-rpcallowip=10.240.19.0/24"]
