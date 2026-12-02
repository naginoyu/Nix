#!/usr/bin/env bash
# Mac の新規環境を作る。何度実行しても安全。
#   curl -fsSL https://raw.githubusercontent.com/naginoyu/Nix/main/scripts/bootstrap-mac.sh | bash
# 途中で sudo のパスワードを聞かれる。
set -euo pipefail

REPO_URL="${DOTFILES_REPO:-https://github.com/naginoyu/Nix.git}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/Developer/Nix}"
NIX=/nix/var/nix/profiles/default/bin/nix

log() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

# --- Xcode Command Line Tools（git のため） ------------------------------------------
if ! xcode-select -p >/dev/null 2>&1; then
  log "Xcode Command Line Tools"
  xcode-select --install
  echo "インストールが終わったら、このスクリプトを再実行してください"
  exit 0
fi

# --- Homebrew（中身は nix-darwin が管理する） ------------------------------------------
if [ ! -x /opt/homebrew/bin/brew ]; then
  log "install Homebrew"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# --- Nix（公式インストーラー、D7） ---------------------------------------------------
if [ ! -x "$NIX" ]; then
  log "install Nix"
  sh <(curl -fsSL https://nixos.org/nix/install) --daemon --yes
fi

# --- リポジトリ -------------------------------------------------------------------
if [ -d "$DOTFILES_DIR/.git" ]; then
  git -C "$DOTFILES_DIR" pull --ff-only
else
  mkdir -p "$(dirname "$DOTFILES_DIR")"
  git clone "$REPO_URL" "$DOTFILES_DIR"
fi

# --- nix-darwin -----------------------------------------------------------------
HOST="$(scutil --get LocalHostName)"
log "darwin-rebuild switch ($HOST)"
if command -v darwin-rebuild >/dev/null; then
  sudo -H darwin-rebuild switch --flake "$DOTFILES_DIR#$HOST"
else
  sudo -H "$NIX" --extra-experimental-features 'nix-command flakes' \
    run --inputs-from "$DOTFILES_DIR" nix-darwin#darwin-rebuild -- switch --flake "$DOTFILES_DIR#$HOST"
fi

# --- 手動で必要な作業 ---------------------------------------------------------------
log "done"
echo "TODO: App Store にサインイン（masApps のため）してから darwin-rebuild switch を再実行"
echo "TODO: gh auth login / Tailscale.app にログイン / VS Code の Settings Sync を有効化"
echo "TODO: scripts/drift で manual-apps（手で入れる GUI アプリ）を確認"
