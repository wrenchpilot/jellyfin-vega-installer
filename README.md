# Jellyfin Vega Installer

Build a trusted Jellyfin Vega Git branch and sideload it on a **Vega OS Fire TV** using Docker Compose. No local app checkout, host SDK, USB passthrough, or privileged container is needed. `install` updates the app in place; it never launches it or makes a backup.

## Quick start

Create the following two files in the same directory. If you have the installer repository, `compose.yaml` is already provided: copy `.env.example` to `.env` and edit it.

**`compose.yaml`**

```yaml
services:
  installer:
    image: "${IMAGE:?Set IMAGE in .env to the installer image reference}"
    platform: linux/amd64
    env_file: .env
    volumes:
      - ./artifacts:/artifacts
      - sdk-cache:/home/vega/vega

volumes:
  sdk-cache:
```

**`.env`** (replace the example values):

```dotenv
# Installer image (registry/repository[:tag]); omitting the tag uses latest.
IMAGE=wrenchpilot/jellyfin-vega-installer:latest
REPO=https://github.com/YOUR-ACCOUNT/jellyfin-vega.git
BRANCH=
BUILD_TYPE=release
TV_IP=192.0.2.10
TV_PORT=5555
```

`REPO` is the app source, not this installer repo. Leave `BRANCH` blank for the remote default, or set it to a pushed development branch. `BUILD_TYPE` is `release` or `debug`, independent of branch. Use a trusted repo because its npm and build scripts run inside the container. Do not put credentials in the repo URL.

```sh
mkdir -p artifacts
docker compose pull
docker compose run --rm installer build     # compile only, no TV contact
# Or build fresh and install in one step:
docker compose run --rm installer install
```

Enable Developer Mode and VDA over TCP on the target TV before installing. The container must be able to reach `TV_IP:TV_PORT`. Each command clones the current branch tip, prints the commit, runs the project's checks and builds packages under `artifacts/`. Install selects the matching device architecture from the new build. The container runs as UID 1000; on Linux grant it write access to `artifacts/`.

Compose reads the installer settings from `.env`. First use downloads Amazon's SDK into the Compose volume; allow network access and several GB of disk. Subsequent runs reuse it. Apple Silicon requires amd64 emulation. Amazon's [SDK terms](https://developer.amazon.com/support/legal/pml) apply.

## Maintainers: publish the image and overview

From the installer checkout:

```sh
docker buildx build --platform linux/amd64 --target hub --load \
  -t "$(docker compose config --images installer)" .
docker login
docker compose push installer
```

A regular image push does **not** publish this README. Sign in to [the Docker Hub repository](https://hub.docker.com/r/wrenchpilot/jellyfin-vega-installer), choose **General → Repository overview → Edit** (or **Add overview**), paste `README.md`, and click **Update**. On macOS, `pbcopy < README.md` copies the Markdown. Alternatively, if this repository is hosted on GitHub, run the manual **Sync Docker Hub README** workflow with a Docker Hub write-access token stored in the `DOCKERHUB_TOKEN` repository secret.
