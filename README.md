# gha-runner-image

V-Sekai self-hosted GitHub Actions runner VM image. Wraps
[`myoung34/github-runner`](https://github.com/myoung34/docker-github-actions-runner)
as a podman quadlet on top of `linux-base-image`. Org-scoped to
`v-sekai-multiplayer-fabric` so any repo in the org can target it via
`runs-on: [self-hosted, harvester]`.

Built once per release via packer; consumed by the `infra` repo as the
qcow2 for `harvester_virtualmachine.gha_runner`.

## Why a self-hosted runner

- LAN-internal services (Harvester API, sccache LB on
  `192.168.1.201:7070`, future CRDB / zone-backend LBs) aren't
  reachable from github.com-hosted runners. Self-hosted runners are.
- `deploy.yml` runs `tofu apply` against the Harvester cluster.
- sccache wiring ([CHI-281](https://linear.app/chibifire/issue/CHI-281))
  is the volume use case — cached object files served at LAN speeds
  drop ~1h engine builds to ~5-10 min.

## What's in the image

Inherits everything from `linux-base-image` (AlmaLinux 9 + podman +
chrony + qemu-guest-agent), and adds:

- `/etc/containers/systemd/github-runner.container` — the quadlet,
  pinning `myoung34/github-runner` tag here (bumped by this repo,
  not by consumers).
- `podman.socket` enabled at boot so the runner container can mount
  it as `/var/run/docker.sock` for jobs that spawn child containers
  (e.g. `docker run ghcr.io/opentofu/opentofu:1.12`).
- `git` installed on the host (the myoung34 image already bundles
  git internally; having it on the host helps diagnostics + matches
  most CI base expectations).

## Configuration (per-deployment, NOT baked)

The infra side writes `/etc/github-runner/env` at first boot via
cloud-init:

```
ACCESS_TOKEN=<gh PAT with admin:org>
ORG_NAME=v-sekai-multiplayer-fabric
RUNNER_NAME=harvester-runner
LABELS=self-hosted,harvester,linux,x64
RUNNER_SCOPE=org
```

`ACCESS_TOKEN` lets myoung34/github-runner auto-mint registration
tokens on each container start, so the runner re-registers
automatically after host reboots / container restarts.

## Build

CI on push to main + weekly schedule. Local:

```sh
cd packer
bash scripts/prepare-cidata.sh
packer init build.pkr.hcl
packer build build.pkr.hcl
ls ../output/
```

## Inheritance

Pin the parent version explicitly in `build.pkr.hcl`:

```hcl
variable "source_image_url" {
  default = "https://github.com/v-sekai-multiplayer-fabric/linux-base-image/releases/download/v0.1.0/linux-base-image.qcow2"
}
```
