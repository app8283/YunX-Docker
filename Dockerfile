# syntax=docker/dockerfile:1
FROM docker.io/library/gradle:8.14.3-jdk21 AS build
ENV JAVA_HOME=/opt/java/openjdk
ENV PATH="${JAVA_HOME}/bin:${PATH}"
USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
    coreutils \
    findutils \
    util-linux \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /workspace
COPY --chown=gradle:gradle server/ server/
COPY --chown=gradle:gradle desktop/src/main/kotlin/ desktop/src/main/kotlin/
COPY --chown=gradle:gradle desktop/src/main/resources/icon.png desktop/src/main/resources/icon.png
COPY --chown=gradle:gradle desktop/src/test/kotlin/ desktop/src/test/kotlin/
RUN java -version && gradle --version
RUN gradle -p server --no-daemon -Dorg.gradle.jvmargs=-Xmx2g test installDist
FROM docker.io/library/eclipse-temurin:21-jre-jammy
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    coreutils \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 1000 yunx \
    && useradd --uid 1000 --gid yunx --create-home yunx \
    && mkdir -p /data /downloads \
    && chown yunx:yunx /data /downloads
COPY --from=build --chown=yunx:yunx /workspace/server/build/install/yunx-server /opt/yunx
ENV YUNX_DESKTOP_DATA_DIR=/data
ENV YUNX_DOWNLOAD_DIR=/downloads
ENV YUNX_PORT=8080
USER yunx
WORKDIR /opt/yunx
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
    CMD curl -fsS http://127.0.0.1:8080/health || exit 1
ENTRYPOINT ["/opt/yunx/bin/yunx-server"]
