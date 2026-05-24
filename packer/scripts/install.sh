#!/usr/bin/env bash
# Provisioner: layers gha-runner bits on top of linux-base-image.
# Runs as root via `sudo -E bash`.
set -euo pipefail

install -d -m 0755 /etc/containers/systemd
install -m 0644 /tmp/quadlets/*.container /etc/containers/systemd/
rm -rf /tmp/quadlets

# git on host for diagnostics + match common CI base expectations.
# myoung34/github-runner already bundles git inside the container.
dnf install -y git

# podman.socket lets the runner container mount it as /var/run/docker.sock
# for docker-compat — jobs that `docker run ...` work via podman.
systemctl enable podman.socket

# Persistent workspace dir bind-mounted into the runner container.
install -d -m 0755 /var/lib/github-runner

# Pre-pull the runner image so first boot doesn't wait on network.
# Tag pinned in github-runner.container (the quadlet); bumping is a
# deliberate change to this repo (and re-bake).
podman pull docker.io/myoung34/github-runner:latest || \
  echo "Warning: github-runner pull failed; first boot will pull on demand"

dnf clean all
cloud-init clean --logs
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id || true
fstrim -av || true
