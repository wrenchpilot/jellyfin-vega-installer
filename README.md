# jellyfin-vega-installer

Build Jellyfin for Vega OS from a Git repository of your choice and optionally install it on your Fire TV. No local source checkout is required.

## Configure once

```sh
cp config.example.json config.json
mkdir -p artifacts
```

Edit `config.json` (ignored by Git):

| Field | Meaning |
| --- | --- |
| `repo` | Git clone URL for the app, e.g. the HTTPS URL of your fork. Use a trusted repository: its npm and build scripts run inside the container. |
| `branch` | Optional branch name, e.g. `feat/native-login-user-switching`. Omit, set to `null`, or leave empty for the remote's default branch. Push dev commits to that branch first. |
| `tv_ip` | TV IPv4 address or hostname. Required for `install`, not `build`. |
| `tv_port` | Optional VDA TCP port; defaults to `5555`. |
| `build_type` | `release` (default) or `debug`. A development branch can still use a release build to avoid the debug overlay. |

## Use a Docker Hub release

Set `IMAGE` to the published `namespace/jellyfin-vega-installer:tag`. With `config.json` and `artifacts/` prepared as above:

```sh
docker run --rm --platform linux/amd64 \
  -v "$PWD/config.json:/config.json:ro" -v "$PWD/artifacts:/artifacts" \
  -v jellyfin-vega-sdk-cache:/home/vega/vega "$IMAGE" build
```

Replace `build` with `install` to build and install. On first use the Hub image downloads the pinned SDK and Vega version manager from Amazon. Reuse the named volume so subsequent runs skip the download. Don't share a writable SDK cache between concurrent builds.

## Prepare a release (maintainers)

From a clean checkout run:

```sh
TAG=git-$(git rev-parse --short HEAD)
docker buildx build --load --platform linux/amd64 --target hub \
  --label org.opencontainers.image.revision="$(git rev-parse HEAD)" \
  --label org.opencontainers.image.version="$TAG" -t "jellyfin-vega-installer:$TAG" .
docker run --rm --network none "jellyfin-vega-installer:$TAG" help
```

This loads a local image only. To publish, set `DOCKERHUB_NAMESPACE` to your Docker ID or organization, then run:

```sh
IMAGE="${DOCKERHUB_NAMESPACE:?set your Docker Hub namespace}/jellyfin-vega-installer:$TAG"
docker tag "jellyfin-vega-installer:$TAG" "$IMAGE"
docker login
docker push "$IMAGE"
```

Publish **only the `hub` target**, not the SDK-inclusive `:local` image. The release excludes app source, private configuration, SDK binaries, and credentials.

## Use a local SDK-inclusive tool image

```sh
docker compose build installer                 # build the tool image once
docker compose run --rm installer build        # compile/export only; no TV contact
docker compose run --rm installer install      # fresh clone, build, install only
```

`install` is standalone; no preceding `build` is needed. Each invocation clones the selected branch tip and prints its commit ID. Changing the config does **not** require rebuilding the Docker image. Build runs `npm ci`, lint, format, TypeScript, then the upstream build script, and exports packages to `artifacts/<abi>-<build_type>/`. Install detects the TV architecture and only uses a package from that invocation, never a stale export. It updates the installed package without launching, uninstalling, or backing it up.

Enable Developer Mode and VDA-over-TCP on the TV and make its configured address reachable from Docker. No privileged mode, Android ADB or USB passthrough required. The tool image is Ubuntu 22.04, Linux amd64 (Docker emulation on Apple Silicon), with Node 22.21.1 and Amazon Vega SDK `2.0.13986`. Allow several GB for the SDK and network access for Git, npm and Amazon's installer. On Linux, ensure container uid 1000 can write `artifacts/`. Config is mounted read-only and not baked into the image. The default image supports public HTTPS repositories without credentials; do not embed access tokens in clone URLs.

See [Amazon SDK installation](https://developer.amazon.com/docs/vega/2.0/install-vega-sdk.html) and [device commands](https://developer.amazon.com/docs/vega/0.21/run-apps). Amazon's [SDK license](https://developer.amazon.com/support/legal/pml) applies.
