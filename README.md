# jellyfin-vega-installer

Build a local `jellyfin-vega` checkout and sideload its `.vpkg` on a Vega OS Fire TV over TCP. Build and install are separate commands: building does not contact a TV, and installing **does not launch or uninstall the app, or clear its storage**. An install updates the package in place; it does not make a backup.

## 1. Build the tool image

From this repository, with Docker running:

```sh
docker build --platform linux/amd64 -t jellyfin-vega-installer:local .
```

Uses Ubuntu 22.04, Node 22.21.1/npm, and Amazon's Linux **x86-64** SDK. Apple Silicon needs amd64 emulation in Docker Desktop. Allow several GB of disk, network access to Amazon's SDK servers, Docker Hub, Ubuntu and npm, and extra time on the first build. The Dockerfile downloads Amazon's version manager and requests SDK `main@2.0.13986` non-interactively. Override with `--build-arg SDK_VERSION=<version>` for a compatible main-channel SDK. No host SDK, existing SDK container, account credentials, or app source is copied into the image. Amazon's [SDK terms](https://developer.amazon.com/support/legal/pml) apply; keep the image local unless authorized to distribute it.

## 2. Build the app

Assumes `../jellyfin-vega` is the checkout you want to build (including uncommitted edits). Change `SRC` to use another checkout.

```sh
SRC=$(cd ../jellyfin-vega && pwd)
mkdir -p artifacts
docker run --rm --platform linux/amd64 \
  -v "$SRC:/src:ro" -v "$PWD/artifacts:/artifacts" \
  jellyfin-vega-installer:local build release
```

The container runs as `vega` (uid 1000); `/artifacts` must be writable by that user. On native Linux, grant that UID access to the output directory if necessary. It copies source to a temporary workspace, excluding host `node_modules`, `.git`, and `build`; runs `npm ci`, lint, formatting checks, TypeScript, then the upstream build script. Packages land under `artifacts/<abi>-release/vega_<abi>.vpkg`. Use `build debug` for a debug package. Prefer release for TV use to avoid debug warning overlays.

## 3. Install only

Enable developer mode and VDA-over-TCP on **your Vega OS device**. Ensure the Docker container can reach its LAN address; this is VDA, not Android ADB. Replace the example address with the intended device:

```sh
TARGET=192.0.2.10:5555
docker run --rm --platform linux/amd64 \
  -v "$PWD/artifacts:/artifacts:ro" \
  jellyfin-vega-installer:local install "$TARGET" release
```

No USB passthrough, privileged mode, or port publishing is needed for this outbound TCP connection. The script uses the explicit `HOST:PORT` transport ID, reads `vega device info`, and selects the matching ABI (`armv7l` → `armv7`, `aarch64` → `aarch64`, `x86_64` → `x86_64`). Missing artifact, unknown architecture or failed command stops the install. Use `install "$TARGET" debug` only if you built debug. The TV is not contacted until you run `install`.

References: [Amazon Vega SDK installation](https://developer.amazon.com/docs/vega/2.0/install-vega-sdk.html), [Amazon's device workflow](https://developer.amazon.com/docs/vega/0.21/run-apps), and the app checkout's `README.md` and `package.json`.
