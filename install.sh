#!/usr/bin/env bash
# Idempotent installer for local-llm-rig-config.
# User configs are symlinked into ~/.config/llama-swap/; system configs are
# copied (not symlinked) into /etc and /usr/local/sbin so early-boot systemd
# and sysctl work even when /home is on a separate partition.
# Usage:
#   ./install.sh --dry-run          Preview all changes (no writes)
#   ./install.sh --user             Symlink user configs (~/.config/llama-swap/...)
#   sudo ./install.sh --system      Copy system configs (/usr/local/sbin, /etc/systemd/system, /etc/sysctl.d) and enable services
#   sudo ./install.sh --all         Install both user and system configs
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${SUDO_USER:-$USER}"
TARGET_HOME="$(eval echo "~${TARGET_USER}")"
DRY_RUN=0
DO_USER=0
DO_SYSTEM=0
STAMP="$(date +%Y%m%d-%H%M%S)"

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --user)    DO_USER=1 ;;
    --system)  DO_SYSTEM=1 ;;
    --all)     DO_USER=1; DO_SYSTEM=1 ;;
    -h|--help)
      sed -n '2,8p' "$0"
      exit 0
      ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

if [[ $DO_USER -eq 0 && $DO_SYSTEM -eq 0 ]]; then
  DO_USER=1
fi

link_file() {
  local src="$1" dst="$2"
  if [[ ! -e "$src" ]]; then
    echo "ERROR: missing source $src" >&2
    exit 1
  fi
  if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
    echo "OK      $dst -> $src"
    return
  fi
  if [[ $DRY_RUN -eq 1 ]]; then
    echo "WOULD   $dst -> $src"
    return
  fi
  mkdir -p "$(dirname "$dst")"
  if [[ -e "$dst" || -L "$dst" ]]; then
    local bak="${dst}.bak-${STAMP}"
    mv "$dst" "$bak"
    echo "BACKUP  $dst -> $bak"
  fi
  ln -s "$src" "$dst"
  echo "LINKED  $dst -> $src"
}

if [[ $DO_USER -eq 1 ]]; then
  echo "=== User configs (${TARGET_HOME}/.config/llama-swap) ==="
  link_file "$REPO_DIR/llama-swap/config.yaml"                     "$TARGET_HOME/.config/llama-swap/config.yaml"
  link_file "$REPO_DIR/llama-swap/llama-pool.py"                   "$TARGET_HOME/.config/llama-swap/llama-pool.py"
  link_file "$REPO_DIR/llama-swap/radiance/flashnext.compose.yml"  "$TARGET_HOME/.config/llama-swap/radiance/flashnext.compose.yml"
  link_file "$REPO_DIR/llama-swap/radiance/qwen4-35b.compose.yml"  "$TARGET_HOME/.config/llama-swap/radiance/qwen4-35b.compose.yml"
  link_file "$REPO_DIR/llama-swap/maya/deepseek-v4.1-tp4.json"     "$TARGET_HOME/.config/llama-swap/maya/deepseek-v4.1-tp4.json"
  link_file "$REPO_DIR/llama-swap/maya/mistral-5-nano-95b-tp4.json" "$TARGET_HOME/.config/llama-swap/maya/mistral-5-nano-95b-tp4.json"
fi

copy_file() {
  local src="$1" dst="$2" mode="$3"
  if [[ ! -e "$src" ]]; then
    echo "ERROR: missing source $src" >&2
    exit 1
  fi
  if [[ ! -L "$dst" && -f "$dst" ]] && cmp -s "$src" "$dst"; then
    echo "OK      $dst (matches $src)"
    return
  fi
  if [[ $DRY_RUN -eq 1 ]]; then
    echo "WOULD   copy $src -> $dst (mode $mode)"
    return
  fi
  mkdir -p "$(dirname "$dst")"
  if [[ -L "$dst" ]]; then
    # Remove symlink first so install(1) does not follow it into the repo.
    rm -f "$dst"
  elif [[ -e "$dst" ]]; then
    local bak="${dst}.bak-${STAMP}"
    mv "$dst" "$bak"
    echo "BACKUP  $dst -> $bak"
  fi
  install -m "$mode" -o root -g root "$src" "$dst"
  echo "COPIED  $dst <- $src (mode $mode)"
}

if [[ $DO_SYSTEM -eq 1 ]]; then
  if [[ $DRY_RUN -eq 0 && "$(id -u)" -ne 0 ]]; then
    echo "ERROR: --system requires root (run with sudo)" >&2
    exit 1
  fi
  echo "=== System configs (/usr/local/sbin, /etc/systemd/system, /etc/sysctl.d) ==="
  # Copy rather than symlink: /home may live on a separate partition that is not
  # mounted yet when PID 1 loads /etc/systemd/system or runs systemd-sysctl.
  copy_file "$REPO_DIR/system/sbin/gpu-tuning.sh"                           "/usr/local/sbin/gpu-tuning.sh"                           0755
  copy_file "$REPO_DIR/system/systemd/gpu-tuning.service"                   "/etc/systemd/system/gpu-tuning.service"                  0644
  copy_file "$REPO_DIR/system/systemd/llama-swap.service"                   "/etc/systemd/system/llama-swap.service"                  0644
  copy_file "$REPO_DIR/system/systemd/llama-swap-docker-proxy.socket"       "/etc/systemd/system/llama-swap-docker-proxy.socket"      0644
  copy_file "$REPO_DIR/system/systemd/llama-swap-docker-proxy.service"      "/etc/systemd/system/llama-swap-docker-proxy.service"     0644
  copy_file "$REPO_DIR/system/sysctl/99-llm-perf.conf"                      "/etc/sysctl.d/99-llm-perf.conf"                          0644
  if [[ $DRY_RUN -eq 0 ]]; then
    systemctl daemon-reload
    systemctl enable gpu-tuning.service llama-swap.service llama-swap-docker-proxy.socket >/dev/null
    sysctl -p /etc/sysctl.d/99-llm-perf.conf >/dev/null
    echo "RELOADED systemd (enabled gpu-tuning + llama-swap + docker proxy socket) + sysctl"
  fi
fi
