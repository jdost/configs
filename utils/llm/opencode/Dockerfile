FROM ubuntu:26.04 AS read_only

RUN \
    --mount=type=cache,target=/var/cache/apt \
    apt-get update \
    && apt-get install --no-install-recommends -y \
        curl \
        git \
        git-lfs \
        npm \
    && rm -rf /var/lib/apt/lists/* \
        /var/log/* \
        /usr/share/man \
        /usr/share/doc

# For write mode, we need to be able to write to the mounted paths, so we need to run
#   with the same owner permissions to avoid permissions issues in the parent container
ARG UID=1000
ARG GID=1000

# Cache the user+group creation and image cleanup, this is probably static after first build
RUN userdel ubuntu \
   && groupadd -g $GID agent \
   && useradd -d /home/agent -s /bin/bash -m agent -u $UID -g $GID \
   && mkdir /home/agent/.config && chown $UID:$GID /home/agent/.config \
   && mkdir /code && chown $UID:$GID /code \
   && mkdir -p /home/agent/.local/bin \
   && mkdir -p /home/agent/.local/share \
   && chown -R $UID:$GID /home/agent/.local

# Fix Path to stop nagging
ENV PATH=/home/agent/.local/bin:$PATH

# OpenCode CLI
ARG OPENCODE_VERSION=2.2.5
ARG ARCHITECTURE=x64

RUN curl -fL -o /tmp/opencode.tgz \
        https://github.com/anomalyco/opencode/releases/download/v${OPENCODE_VERSION}/opencode-linux-${ARCHITECTURE}.tar.gz \
    && tar xzvf /tmp/opencode.tgz -C /tmp opencode \
    && mv /tmp/opencode /usr/local/bin/opencode \
    && chmod +x /usr/local/bin/opencode \
    && rm -rf /tmp/opencode.tgz

# Setup config persistence across runs
RUN mkdir -p /config/opencode/{data,config} && chown -R $UID:$GID /config/opencode \
   && ln -s /config/opencode/config /home/agent/.config/opencode \
   && ln -s /config/opencode/data /home/agent/.local/share/opencode

USER $UID:$GID
WORKDIR /code

CMD ["opencode"]
