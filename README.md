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

## Use

```sh
docker compose build installer                 # build the tool image once
docker compose run --rm installer build        # compile/export only; no TV contact
docker compose run --rm installer install      # fresh clone, build, install only
```

`install` is standalone; no preceding `build` is needed. Each invocation clones the selected branch tip and prints its commit ID. Changing the config does **not** require rebuilding the Docker image. Build runs `npm ci`, lint, format, TypeScript, then the upstream build script, and exports packages to `artifacts/<abi>-<build_type>/`. Install detects the TV architecture and only uses a package from that invocation, never a stale export. It updates the installed package without launching, uninstalling, or backing it up.

Enable Developer Mode and VDA-over-TCP on the TV and make its configured address reachable from Docker. No privileged mode, Android ADB or USB passthrough required. The tool image is Ubuntu 22.04, Linux amd64 (Docker emulation on Apple Silicon), with Node 22.21.1 and Amazon Vega SDK `2.0.13986`. Allow several GB for the SDK and network access for Git, npm and Amazon's installer. On Linux, ensure container uid 1000 can write `artifacts/`. Config is mounted read-only and not baked into the image. The default image supports public HTTPS repositories without credentials; do not embed access tokens in clone URLs.

See [Amazon SDK installation](https://developer.amazon.com/docs/vega/2.0/install-vega-sdk.html) and [device commands](https://developer.amazon.com/docs/vega/0.21/run-apps). Amazon's [SDK license](https://developer.amazon.com/support/legal/pml) applies.
