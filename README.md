# gha-runner-quadlet

Podman [quadlet](https://docs.podman.io/en/latest/markdown/podman-systemd.unit.5.html)
source for a self-hosted GitHub Actions runner, run by systemd on an
AlmaLinux host. Wraps
[`myoung34/github-runner`](https://github.com/myoung34/docker-github-actions-runner),
org-scoped to `v-sekai-multiplayer-fabric` so any repo in the org can
target it via `runs-on: [self-hosted, harvester]`.

This repo is the source of truth for the unit; it is installed onto a
host rather than baked into a VM image.

## Layout

- `quadlets/github-runner.container` — the quadlet; pins the runner
  image tag here.
- `install.sh` — installs the unit, enables `podman.socket` (so the
  runner container can mount it as `/var/run/docker.sock` for jobs that
  spawn child containers), installs `git` on the host, creates the
  persistent workspace dir `/var/lib/github-runner`, pre-pulls the
  image, reloads systemd.

## Install

```sh
sudo ./install.sh
# write /etc/github-runner/env (see below)
sudo systemctl start github-runner.service
```

## Configuration (per-deployment, NOT in this repo)

Write `/etc/github-runner/env`:

```
ACCESS_TOKEN=<gh PAT with admin:org>
ORG_NAME=v-sekai-multiplayer-fabric
RUNNER_NAME=harvester-runner
LABELS=self-hosted,harvester,linux,x64
RUNNER_SCOPE=org
```

`ACCESS_TOKEN` lets the runner auto-mint registration tokens on each
container start, so it re-registers after host reboots / container
restarts.

## CI

`.github/workflows/lint.yml` validates the units via podman's systemd
generator on every push/PR.
