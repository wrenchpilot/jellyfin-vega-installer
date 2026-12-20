# Jellyfin Vega Installer

Build a trusted Jellyfin Vega Git branch and sideload it on a **Vega OS Fire TV** using Docker Compose.

## Quick start

Edit the settings in the `environment` section of `compose.yaml`. No `.env` file is needed. If you are using the installer repository, its `compose.yaml` is ready to edit.

Set `REPO` to the Jellyfin Vega app repository, not this installer repository. Set `BRANCH` to a pushed branch, or leave it blank to use the remote default. `BUILD_TYPE` is `release` or `debug`. Replace `TV_IP` with the TV's IPv4 address or hostname; `TV_PORT` defaults to `5555`.

For a standalone setup, create `compose.yaml`:

```yaml
services:
  jellyfin-vega-installer:
    image: wrenchpilot/jellyfin-vega-installer:latest
    platform: linux/amd64
    command: ["install"]
    environment:
      REPO: https://github.com/wrenchpilot/jellyfin-vega
      BRANCH: feat/native-login-user-switching
      BUILD_TYPE: release
      TV_IP: 192.0.2.10
      TV_PORT: "5555"
    volumes:
      - vega-artifacts:/artifacts
      - sdk-cache:/home/vega/vega

volumes:
  sdk-cache:
  vega-artifacts:
```

Use a trusted app repository because its npm and build scripts run inside the container. Do not put credentials in the repository URL.

```sh
docker compose pull
docker compose up                            # build and install (default command)
docker compose run --rm jellyfin-vega-installer build  # compile only, no TV contact
```

Enable Developer Mode and VDA over TCP on the target TV before installing. The container must be able to reach `TV_IP:TV_PORT`. Each command clones the current branch tip, prints the commit, runs the project's checks, and builds packages in the persistent `vega-artifacts` Docker volume. Install selects the matching device architecture from the new build.

First use downloads Amazon's SDK into the `sdk-cache` Docker volume; allow network access and several GB of disk. Subsequent runs reuse it. Apple Silicon requires amd64 emulation. Amazon's [SDK terms](https://developer.amazon.com/support/legal/pml) apply.
