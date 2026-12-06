FROM ubuntu:26.04 AS read_only

RUN \
    --mount=type=cache,target=/var/cache/apt \
    apt-get update \
    && apt-get install --no-install-recommends -y \
        ca-certificates \
        curl \
        git \
        python3 \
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
   && mkdir /code && chown $UID:$GID /code \
   && mkdir -p /home/agent/.local/bin \
   && chown -R $UID:$GID /home/agent/.local

# Fix Path to stop nagging
ENV PATH=/home/agent/.local/bin:$PATH

# OMP CLI
ARG OMP_VERSION=19.4.4
ARG ARCHITECTURE=x64

RUN curl -fL -o /tmp/omp \
        https://github.com/can1357/oh-my-pi/releases/download/v${OMP_VERSION}/omp-linux-${ARCHITECTURE} \
    && mv /tmp/omp /usr/local/bin/omp \
    && chmod +x /usr/local/bin/omp

# Setup config persistence across runs
RUN mkdir -p /config/pi/ && chown -R $UID:$GID /config/pi \
   && ln -s /config/pi /home/agent/.omp

# Envvar only settings
ENV PI_NO_TITLE=1 \
    COLORTERM=truecolor

USER $UID:$GID
WORKDIR /code

CMD ["omp"]
