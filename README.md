# Jellyfin Vega Installer

Build a trusted Jellyfin Vega Git branch and sideload it on a **Vega OS Fire TV** using Docker Compose.

## Quick start

Create the following two files in the same directory. If you have the installer repository, `compose.yaml` is already provided: copy `.env.example` to `.env` and edit it.

**`compose.yaml`**

```yaml
services:
  jellyfin-vega-installer:
    image: "${IMAGE:-wrenchpilot/jellyfin-vega-installer:latest}"
    platform: linux/amd64
    command: ["install"]
    env_file: .env
    volumes:
      - vega-artifacts:/artifacts
      - sdk-cache:/home/vega/vega

volumes:
  sdk-cache:
  vega-artifacts:
```

**`.env`** (replace the example values):

```dotenv
# Installer image (registry/repository[:tag]); omitting the tag uses latest.
IMAGE='wrenchpilot/jellyfin-vega-installer:latest'
REPO='https://github.com/wrenchpilot/jellyfin-vega.git'
BRANCH='feat/native-login-user-switching'
BUILD_TYPE=release
TV_IP=192.0.2.10
TV_PORT=5555
```

`REPO` is the app source, not this installer repo. Leave `BRANCH` blank for the remote default, or set it to a pushed development branch. `BUILD_TYPE` is `release` or `debug`, independent of branch. Use a trusted repo because its npm and build scripts run inside the container. Do not put credentials in the repo URL.

```sh
mkdir -p artifacts
docker compose pull
docker compose up                            # build and install (default command)
docker compose run --rm jellyfin-vega-installer build  # compile only, no TV contact
```

Enable Developer Mode and VDA over TCP on the target TV before installing. The container must be able to reach `TV_IP:TV_PORT`. Each command clones the current branch tip, prints the commit, runs the project's checks and builds packages under `artifacts/`. Install selects the matching device architecture from the new build. The container runs as UID 1000; on Linux grant it write access to `artifacts/`.

Compose reads the installer settings from `.env`. First use downloads Amazon's SDK into the Compose volume; allow network access and several GB of disk. Subsequent runs reuse it. Apple Silicon requires amd64 emulation. Amazon's [SDK terms](https://developer.amazon.com/support/legal/pml) apply.
