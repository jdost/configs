FROM ubuntu:26.04

RUN --mount=type=cache,target=/var/cache/apt \
    apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        libasound2t64 \
        libatk1.0-0t64 \
        libatk-bridge2.0-0t64 \
        libcups2t64 \
        libdbus-1-3 \
        libgbm1 \
        libglib2.0-0t64 \
        libgtk-3-0t64 \
        libnss3 \
    && userdel ubuntu \
    && rm -rf /var/lib/apt/lists/* \
        /var/log/* \
        /usr/share/man \
        /usr/share/doc

ARG VERSION="0.1.4"
ARG ARCHITECTURE="x86_64"
ARG APPIMAGE_RELEASE_URI="https://github.com/open-webui/desktop/releases/download"

RUN curl -L -o "/tmp/open-webui.appimage" \
        "$APPIMAGE_RELEASE_URI/v${VERSION}/open-webui_${ARCHITECTURE}.AppImage" \
    && chmod +x /tmp/open-webui.appimage

ARG UID=1000
ARG GID=1000

RUN groupadd -g $GID openwebui \
    && useradd -d /home/openwebui -s /bin/bash -m openwebui -u $UID -g $GID \
    && mkdir -p /home/openwebui/.config/ \
    && chown -R $UID:$GID /home/openwebui/.config \
    && mkdir -p /config && chown -R $UID:$GID /config \
    && ln -s /config /home/openwebui/.config/open-webui \
    && mkdir -p /cache && chown -R $UID:$GID /cache \
    && ln -s /cache /home/openwebui/.cache \
    && mkdir -p /workspace && chown -R $UID:$GID /workspace \
    && ln -s /workspace /home/openwebui/workspace
# Turn off telemetry
ENV SCARF_NO_ANALYTICS=true \
    DO_NOT_TRACK=true \
    ANONYMIZED_TELEMETRY=false \
    ENABLE_VERSION_UPDATE_CHECK=false

WORKDIR /home/openwebui/workspace
USER openwebui
# --appimage-extract-and-run will skip the FUSE requirement and just run natively
# --no-sandbox runs it without containment, which the container is facilitating
# --disable-dev-shm-usage avoids weird issues with permissions and shared memory
CMD [ "/tmp/open-webui.appimage", \
      "--appimage-extract-and-run", \
      "--no-sandbox", \
      "--disable-dev-shm-usage" ]
