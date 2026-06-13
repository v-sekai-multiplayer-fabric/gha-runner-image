#!/usr/bin/env bash
# Install the GitHub Actions self-hosted runner podman quadlet onto this
# host.
#
# Copies the quadlet unit(s) in ./quadlets into the system quadlet
# directory, enables podman.socket (so the runner container can mount it
# as /var/run/docker.sock for docker-compat), creates the persistent
# workspace dir, optionally pre-pulls the runner image, and reloads
# systemd.
#
# The runner needs /etc/github-runner/env at runtime (NOT created here):
#   ACCESS_TOKEN=<gh PAT with admin:org>
#   ORG_NAME=v-sekai-multiplayer-fabric
#   RUNNER_NAME=harvester-runner
#   LABELS=self-hosted,harvester,linux,x64
#   RUNNER_SCOPE=org
#
# Run as root:  sudo ./install.sh
# Skip the pre-pull with:  PULL=0 sudo -E ./install.sh
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
QUADLET_DST=/etc/containers/systemd
PULL="${PULL:-1}"

[ "$(id -u)" -eq 0 ] || { echo "must run as root" >&2; exit 1; }

install -d -m 0755 "$QUADLET_DST"
install -m 0644 "$REPO_DIR"/quadlets/*.container "$QUADLET_DST"/

# git on host for diagnostics + common CI base expectations. The
# myoung34/github-runner image already bundles git internally.
if command -v dnf >/dev/null 2>&1; then
  dnf install -y git
fi

# podman.socket lets the runner container mount it as /var/run/docker.sock
# for docker-compat — jobs that `docker run ...` then work via podman.
systemctl enable --now podman.socket

# Persistent workspace dir bind-mounted into the runner container.
install -d -m 0755 /var/lib/github-runner

# Directory for the per-deployment env file referenced by the quadlet.
install -d -m 0755 /etc/github-runner

if [ "$PULL" = "1" ]; then
  # Tag pinned in quadlets/github-runner.container.
  podman pull docker.io/myoung34/github-runner:latest || \
    echo "Warning: github-runner pull failed; first start will pull on demand"
fi

systemctl daemon-reload
echo "Installed. Write /etc/github-runner/env, then: systemctl start github-runner.service"
