#!/usr/bin/env bash
# WSL（Ubuntu）の新規環境を作る。何度実行しても安全。
#   curl -fsSL https://raw.githubusercontent.com/naginoyu/Nix/main/scripts/bootstrap-wsl.sh | bash
# 途中で sudo のパスワードを聞かれる。
set -euo pipefail

REPO_URL="${DOTFILES_REPO:-https://github.com/naginoyu/Nix.git}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/Developer/Nix}"
FLAKE_HOST="${FLAKE_HOST:-$USER@$(hostname)}"
NIX_DAEMON_SH=/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

log() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
manifest() { grep -vE '^\s*(#|$)' "$1" || true; }

# --- リポジトリ --------------------------------------------------------------
if ! command -v git >/dev/null; then
  sudo apt-get update && sudo apt-get install -y git
fi
if [ -d "$DOTFILES_DIR/.git" ]; then
  git -C "$DOTFILES_DIR" pull --ff-only
else
  mkdir -p "$(dirname "$DOTFILES_DIR")"
  git clone "$REPO_URL" "$DOTFILES_DIR"
fi

# shellcheck disable=SC1091
CODENAME="$(. /etc/os-release && echo "$VERSION_CODENAME")"
ARCH="$(dpkg --print-architecture)"

# --- apt リポジトリ ------------------------------------------------------------
log "apt repositories"
sudo install -m 0755 -d /etc/apt/keyrings
if [ ! -f /etc/apt/sources.list.d/docker.list ]; then
  sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$ARCH signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $CODENAME stable" |
    sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
fi
if [ ! -f /etc/apt/sources.list.d/tailscale.list ]; then
  curl -fsSL "https://pkgs.tailscale.com/stable/ubuntu/$CODENAME.noarmor.gpg" |
    sudo tee /usr/share/keyrings/tailscale-archive-keyring.gpg >/dev/null
  curl -fsSL "https://pkgs.tailscale.com/stable/ubuntu/$CODENAME.tailscale-keyring.list" |
    sudo tee /etc/apt/sources.list.d/tailscale.list >/dev/null
fi

# --- apt パッケージ ------------------------------------------------------------
log "apt packages"
# 初回だけ、このマシンの初期状態の手動パッケージを記録（drift の比較対象から除外する）
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/nix-dotfiles"
if [ ! -f "$STATE_DIR/apt-base.txt" ]; then
  mkdir -p "$STATE_DIR"
  apt-mark showmanual | sort >"$STATE_DIR/apt-base.txt"
fi
sudo apt-get update
# shellcheck disable=SC2046
sudo apt-get install -y $(manifest "$DOTFILES_DIR/packages/apt.txt")

# --- /etc/wsl.conf -------------------------------------------------------------
log "wsl.conf"
wsl_conf="$(sed "s/__USER__/$USER/" "$DOTFILES_DIR/config/wsl/wsl.conf")"
if [ "$wsl_conf" != "$(cat /etc/wsl.conf 2>/dev/null)" ]; then
  echo "$wsl_conf" | sudo tee /etc/wsl.conf >/dev/null
  NEED_RESTART=1
fi

# --- docker グループ -------------------------------------------------------------
if ! id -nG "$USER" | grep -qw docker; then
  log "add $USER to docker group"
  sudo usermod -aG docker "$USER"
  NEED_RESTART=1
fi

# --- Nix（公式インストーラー、マルチユーザー） ----------------------------------------
if [ ! -e "$NIX_DAEMON_SH" ]; then
  log "install Nix"
  if [ "$(ps -p 1 -o comm=)" != systemd ]; then
    echo "systemd が動いていません。'wsl --shutdown' してから再実行してください" >&2
    exit 1
  fi
  sh <(curl -fsSL https://nixos.org/nix/install) --daemon --yes
fi
for line in "experimental-features = nix-command flakes" "trusted-users = root $USER"; do
  grep -qxF "$line" /etc/nix/nix.conf || echo "$line" | sudo tee -a /etc/nix/nix.conf >/dev/null
done
sudo systemctl restart nix-daemon
# shellcheck disable=SC1090
. "$NIX_DAEMON_SH"

# --- home-manager --------------------------------------------------------------
log "home-manager switch ($FLAKE_HOST)"
nix run --inputs-from "$DOTFILES_DIR" home-manager -- \
  switch -b before-nix --flake "$DOTFILES_DIR#$FLAKE_HOST"

# --- ログインシェル --------------------------------------------------------------
if [ "$(getent passwd "$USER" | cut -d: -f7)" != /usr/bin/zsh ]; then
  log "chsh -> zsh"
  sudo chsh -s /usr/bin/zsh "$USER"
fi

# --- 手動で必要な作業 --------------------------------------------------------------
log "done"
[ -f "$HOME/.config/claude-code/secrets.json" ] ||
  echo "TODO: 必要なら ~/.config/claude-code/secrets.json（600）に Claude Code の env を書いて home-manager switch"
gh auth status >/dev/null 2>&1 || echo "TODO: gh auth login"
tailscale status >/dev/null 2>&1 || echo "TODO: sudo tailscale up"
if [ "${NEED_RESTART:-0}" = 1 ]; then
  echo "TODO: PowerShell で 'wsl --shutdown' してから開き直す（systemd / docker グループの反映）"
fi
