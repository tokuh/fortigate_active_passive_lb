#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
# Edit these values for each customer.
GITHUB_OWNER="tokuh"
GITHUB_REPOSITORY="fortigate_active_passive_lb"
RUNNER_NAME="$(cat /etc/hostname)"
RUNNER_LABELS="azure-linux,iac"
RUNNER_USER="github-runner"
RUNNER_DIR="/opt/actions-runner"
TERRAFORM_VERSION="1.17.3"
# Protected Azure Run Command parameter is supplied as the first argument.
RUNNER_TOKEN="${1:?Missing protected runner registration token}"
[[ "$EUID" -eq 0 ]] || { echo 'Run as root' >&2; exit 1; }
source /etc/os-release
[[ "${ID}" == azurelinux || "${ID}" == mariner ]] || { echo "Unsupported OS: $ID" >&2; exit 1; }
PKG=tdnf
command -v dnf >/dev/null && PKG=dnf
"$PKG" install -y curl git jq unzip tar gzip ca-certificates shadow-utils
if ! command -v az >/dev/null; then
  rpm --import https://packages.microsoft.com/keys/microsoft.asc
  cat > /etc/yum.repos.d/azure-cli.repo <<'REPO'
[azure-cli]
name=Azure CLI
baseurl=https://packages.microsoft.com/yumrepos/azure-cli
enabled=1
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
REPO
  "$PKG" install -y azure-cli
fi
if ! command -v tofu >/dev/null; then
  cat > /etc/yum.repos.d/opentofu.repo <<'REPO'
[opentofu]
name=OpenTofu
baseurl=https://packages.opentofu.org/opentofu/tofu/rpm_any/rpm_any/$basearch
repo_gpgcheck=0
gpgcheck=1
enabled=1
gpgkey=https://get.opentofu.org/opentofu.gpg https://packages.opentofu.org/opentofu/tofu/gpgkey
sslverify=1
REPO
  "$PKG" install -y tofu
fi
if ! command -v terraform >/dev/null; then
  case "$(uname -m)" in x86_64) ARCH=amd64;; aarch64) ARCH=arm64;; *) exit 1;; esac
  TMP="$(mktemp -d)"
  URL="https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}"
  FILE="terraform_${TERRAFORM_VERSION}_linux_${ARCH}.zip"
  curl -fsSL "$URL/$FILE" -o "$TMP/$FILE"
  curl -fsSL "$URL/terraform_${TERRAFORM_VERSION}_SHA256SUMS" -o "$TMP/SHA256SUMS"
  (cd "$TMP" && grep " $FILE$" SHA256SUMS | sha256sum -c -)
  unzip -q "$TMP/$FILE" terraform -d "$TMP"
  install -m 0755 "$TMP/terraform" /usr/local/bin/terraform
  rm -rf "$TMP"
fi
if ! id "$RUNNER_USER" >/dev/null 2>&1; then
  useradd --system --create-home --shell /bin/bash "$RUNNER_USER"
fi
install -d -o "$RUNNER_USER" -g "$RUNNER_USER" -m 0750 "$RUNNER_DIR"
if [[ ! -f "$RUNNER_DIR/.runner" ]]; then
  case "$(uname -m)" in x86_64) ARCH=x64;; aarch64) ARCH=arm64;; *) exit 1;; esac
  RELEASE="$(curl -fsSL https://api.github.com/repos/actions/runner/releases/latest)"
  VERSION="$(jq -r '.tag_name' <<< "$RELEASE")"
  ASSET="actions-runner-linux-${ARCH}-${VERSION#v}.tar.gz"
  URL="https://github.com/actions/runner/releases/download/${VERSION}/${ASSET}"
  TMP="$(mktemp -d)"
  curl -fsSL "$URL" -o "$TMP/$ASSET"
  DIGEST="$(jq -r --arg n "$ASSET" '.assets[] | select(.name==$n) | .digest // empty | sub("^sha256:";"")' <<< "$RELEASE")"
  [[ -n "$DIGEST" ]] || { echo 'Runner release digest missing; pin and verify manually' >&2; exit 1; }
  echo "$DIGEST  $TMP/$ASSET" | sha256sum -c -
  tar -xzf "$TMP/$ASSET" -C "$RUNNER_DIR"
  chown -R "$RUNNER_USER:$RUNNER_USER" "$RUNNER_DIR"
  rm -rf "$TMP"
  cd "$RUNNER_DIR"
  runuser -u "$RUNNER_USER" -- ./config.sh --unattended --url "https://github.com/${GITHUB_OWNER}/${GITHUB_REPOSITORY}" --token "$RUNNER_TOKEN" --name "$RUNNER_NAME" --labels "$RUNNER_LABELS" --work _work
fi
unset RUNNER_TOKEN
cd "$RUNNER_DIR"
if ! compgen -G '/etc/systemd/system/actions.runner.*.service' >/dev/null; then
  ./svc.sh install "$RUNNER_USER"
fi
./svc.sh start
az version --query '"azure-cli"' -o tsv
tofu version | head -n 1
terraform version | head -n 1
