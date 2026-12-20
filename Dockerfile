FROM node:22.21.1-bookworm-slim AS node
FROM ubuntu:22.04 AS tools
ARG SDK_VERSION=2.0.13986
ARG TARGETARCH
SHELL ["/bin/bash", "-euo", "pipefail", "-c"]
RUN test "${TARGETARCH:-$(dpkg --print-architecture)}" = amd64 || { echo 'Use --platform linux/amd64 for the Vega SDK' >&2; exit 1; }
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    bash build-essential ca-certificates curl file git jq libatomic1 libsecret-1-0 lz4 \
    python3 rsync unzip xz-utils zip zlib1g-dev && rm -rf /var/lib/apt/lists/*
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm && \
    ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx && node -v && npm -v && \
    useradd --create-home --uid 1000 --shell /bin/bash vega && install -d -o vega -g vega /artifacts
ENV HOME=/home/vega PATH=/home/vega/vega/bin:$PATH
USER vega
WORKDIR /home/vega

# Publish this target: the SDK and VVM are downloaded by the end user, not redistributed.
FROM tools AS hub
ENV SDK_VERSION=${SDK_VERSION} KEPLER_SDK_PATH=/home/vega/vega/sdk/vega-sdk/main/${SDK_VERSION}
RUN mkdir -p "$HOME/vega"
COPY --chmod=755 scripts/hub-entrypoint scripts/vega-app /usr/local/bin/
LABEL org.opencontainers.image.title="jellyfin-vega-installer" \
      org.opencontainers.image.description="Build a configured Jellyfin Vega branch and install it over VDA without launching. Amazon SDK downloaded on first use."
ENTRYPOINT ["hub-entrypoint"]
CMD ["help"]

# Local convenience image, with SDK preinstalled. Not the Docker Hub release.
FROM tools AS local
RUN curl -fsSL https://sdk-installer.vega.labcollab.net/get_vvm.sh -o /tmp/get_vvm.sh && \
    NONINTERACTIVE=true SKIP_SDK_INSTALL=true bash /tmp/get_vvm.sh && rm /tmp/get_vvm.sh && \
    vega sdk install "main@$SDK_VERSION" --non-interactive
ENV KEPLER_SDK_PATH=/home/vega/vega/sdk/vega-sdk/main/${SDK_VERSION}
RUN test -x "$KEPLER_SDK_PATH/bin/vega" && test -x "$(vega which vda)"
COPY --chmod=755 scripts/vega-app /usr/local/bin/vega-app
ENTRYPOINT ["vega-app"]
CMD ["help"]
