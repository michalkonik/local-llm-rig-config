#!/usr/bin/env bash
# Idempotent symlink installer for local-llm-rig-config.
# Usage:
#   ./install.sh --dry-run          Preview all symlinks (no changes)
#   ./install.sh --user             Symlink user configs (~/.config/llama-swap/...)
#   sudo ./install.sh --system      Symlink system configs (/usr/local/sbin, /etc/systemd/system, /etc/sysctl.d)
#   sudo ./install.sh --all         Symlink both user and system configs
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
  link_file "$REPO_DIR/llama-swap/maya/deepseek-v4.1-tp2.json"     "$TARGET_HOME/.config/llama-swap/maya/deepseek-v4.1-tp2.json"
  link_file "$REPO_DIR/llama-swap/maya/deepseek-v4.1-tp4.json"     "$TARGET_HOME/.config/llama-swap/maya/deepseek-v4.1-tp4.json"
  link_file "$REPO_DIR/llama-swap/maya/mistral-5-nano-95b-tp4.json" "$TARGET_HOME/.config/llama-swap/maya/mistral-5-nano-95b-tp4.json"
fi

if [[ $DO_SYSTEM -eq 1 ]]; then
  if [[ $DRY_RUN -eq 0 && "$(id -u)" -ne 0 ]]; then
    echo "ERROR: --system requires root (run with sudo)" >&2
    exit 1
  fi
  echo "=== System configs (/usr/local/sbin, /etc/systemd/system, /etc/sysctl.d) ==="
  link_file "$REPO_DIR/system/sbin/gpu-tuning.sh"           "/usr/local/sbin/gpu-tuning.sh"
  link_file "$REPO_DIR/system/systemd/gpu-tuning.service"   "/etc/systemd/system/gpu-tuning.service"
  link_file "$REPO_DIR/system/systemd/llama-swap.service"   "/etc/systemd/system/llama-swap.service"
  link_file "$REPO_DIR/system/sysctl/99-llm-perf.conf"      "/etc/sysctl.d/99-llm-perf.conf"
  if [[ $DRY_RUN -eq 0 ]]; then
    systemctl daemon-reload
    sysctl -p /etc/sysctl.d/99-llm-perf.conf >/dev/null
    echo "RELOADED systemd + sysctl"
  fi
fi
