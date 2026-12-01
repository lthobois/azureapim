#!/usr/bin/env bash
set -euo pipefail
: "${PROJECT_ARCHIVE:?Missing C# project archive}"
export DEBIAN_FRONTEND=noninteractive
apt-get -o DPkg::Lock::Timeout=120 update -qq
apt-get -o DPkg::Lock::Timeout=120 install -y -qq docker.io curl
systemctl enable --now docker

install -d /opt/aamf-health
cd /opt/aamf-health
# The workshop passes an archive containing the three project files.
printf '%s' "$PROJECT_ARCHIVE" | base64 --decode | tar -xz -- Health.csproj Program.cs Dockerfile

docker build -t aamf-health:1 . > /var/log/aamf-docker-build.log 2>&1 || {
  tail -n 25 /var/log/aamf-docker-build.log
  exit 1
}
if docker container inspect aamf-health >/dev/null 2>&1; then
  docker rm -f aamf-health
fi
docker run -d --name aamf-health --restart unless-stopped -p 8080:8080 aamf-health:1
curl -fsS --retry 10 --retry-all-errors --retry-delay 2 --retry-max-time 30 --max-time 5 http://localhost:8080/health || {
  docker logs --tail 30 aamf-health
  exit 1
}
echo
