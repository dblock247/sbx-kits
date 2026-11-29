# Docker Sandbox Kit for Pi

The kit image provides Pi and its four default extensions: Ponytail,
Pi Subagents, Pi Web Access, and Pi Intercom. Each sandbox keeps its own Pi
settings, credentials, and sessions. The commands below assume you are running
from the `kits/` directory. Increment the version tag when publishing a new kit.

## Build and Push Kit

Build and publish the workload kit. The `pi.yaml` descriptor uses the
companion `pi.dockerfile` to build the image:

```bash
docker buildx build ./pi \
    --platform linux/amd64,linux/arm64 \
    -f ./pi/pi.yaml \
    -t dblock247/sbx-pi:v1.0.0 \
    -t dblock247/sbx-pi:latest \
    --push
```

## Run the sandbox

To build and run the local workload kit from this checkout:

```bash
sbx run ./pi . --name kits-local
```

To pull and run the published workload kit from Docker Hub:

```bash
sbx run docker.io/dblock247/sbx-pi:latest . --name kits-remote
```

To run the published workload with the repository's environment settings, set
`agent: docker.io/dblock247/pi:latest` in `sbxenv.yaml` and remove the same
image from `kits` (remove the `kits` field if it is empty). Then run:

```bash
sbx env run
```

The repository's `sbxenv.yaml` leaves `/home/agent/.pi/agent` unmounted so Pi
can use the image's defaults. The `.opensrc` mount shares only OpenSrc data.
If you started `kits` with the old Pi profile mount, recreate it to pick up
this change. Configure Pi authentication separately; removing the mount does
not delete or copy your host credentials.

Put shared defaults such as `settings.json`, `models.json`, and `prompts/`
under `pi/files/agent/`. The Dockerfile copies that folder's contents into
`/home/agent/.pi/agent/` before `pi install` adds the bundled package entries.
Do not include credentials, sessions, caches, or installed dependencies.

Verify the four bundled packages with `sbx exec kits-local -- pi list`.
Use `kits-remote` or `kits` instead if you started that sandbox.
