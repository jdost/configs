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

ARG VERSION="1.24.3"
ARG ARCHITECTURE="x86_64"
ARG APPIMAGE_RELEASE_URI="https://download.chatboxai.app/releases"

RUN curl -L -o "/tmp/chatbox.appimage" \
        "$APPIMAGE_RELEASE_URI/Chatbox-${VERSION}-${ARCHITECTURE}.AppImage" \
    && chmod +x /tmp/chatbox.appimage

ARG UID=1000
ARG GID=1000

RUN groupadd -g $GID chatbox \
    && useradd -d /home/chatbox -s /bin/bash -m chatbox -u $UID -g $GID \
    && mkdir -p /home/chatbox/.config/ \
    && chown -R $UID:$GID /home/chatbox/.config \
    && mkdir -p /config && chown -R $UID:$GID /config \
    && ln -s /config /home/chatbox/.config/xyz.chatboxapp.app \
    && mkdir -p /data && chown -R $UID:$GID /data \
    && ln -s /data /home/chatbox/workspace

USER chatbox
# --appimage-extract-and-run will skip the FUSE requirement and just run natively
# --no-sandbox runs it without containment, which the container is facilitating
# --disable-dev-shm-usage avoids weird issues with permissions and shared memory
CMD [ "/tmp/chatbox.appimage", \
      "--appimage-extract-and-run", \
      "--no-sandbox", \
      "--disable-dev-shm-usage" ]
