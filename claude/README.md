# Docker Sandbox Kit for Claude Code

This v3 workload ships Claude Code, the Ponytail plugin, and Node.js and .NET
tooling. Each sandbox has its own Claude profile and uses Claude Code's normal
permission prompts. Run the commands below from the repository root.

## Build and publish

```bash
docker buildx build ./claude \
    --platform linux/amd64,linux/arm64 \
    -f ./claude/claude.yaml \
    -t docker.io/dblock247/sbx-claude:v1.0.0 \
    -t docker.io/dblock247/sbx-claude:latest \
    --push
```

Increment the version tag when publishing a new kit.

## Run locally or from Docker Hub

Configure an Anthropic API key on the host with `sbx secret set anthropic`.
The kit uses proxy-managed authentication; don't include credentials in the image.

Build and run the local workload:

```bash
sbx run ./claude . --name claude-local
```

Pull and run the published workload:

```bash
sbx run docker.io/dblock247/sbx-claude:latest . --name claude-remote
```

Pass the workload as the first argument; `--kit` is for mixins. Use a fresh
sandbox name to test changes to the image. Verify the plugin with
`sbx exec claude-local -- claude plugin list` (or use `claude-remote`).

## Customize the defaults

Put shared defaults such as `settings.json`, `commands/`, or `skills/` under
`claude/files/agent/`. The Dockerfile copies that directory into
`/home/agent/.claude/` before installing Ponytail. Keep credentials, sessions,
and plugin caches out of the image. Do not bind-mount a host profile over
`/home/agent/.claude/` if you want the bundled defaults and plugin.
