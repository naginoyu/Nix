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
# Apple Silicon は /opt/homebrew、Intel は /usr/local に入る
if [ "$(uname -m)" = arm64 ]; then
  if [ ! -x /opt/homebrew/bin/brew ]; then
    log "install Homebrew"
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  fi
elif [ ! -x /usr/local/bin/brew ]; then
  # 公式インストーラーは Intel を拒否する（brew 本体は Tier 3 としてまだ動く）。
  # インストーラーがすることを手で行う: /usr/local の各ディレクトリを自分の所有にして clone する
  log "install Homebrew (Intel, manual)"
  sudo install -d -o "$(whoami)" -g admin -m 0755 \
    /usr/local/Homebrew /usr/local/Cellar /usr/local/Caskroom /usr/local/Frameworks \
    /usr/local/bin /usr/local/etc /usr/local/include /usr/local/lib /usr/local/opt \
    /usr/local/sbin /usr/local/share /usr/local/share/zsh /usr/local/share/zsh/site-functions \
    /usr/local/var /usr/local/var/homebrew /usr/local/var/homebrew/linked
  git clone --depth 1 https://github.com/Homebrew/brew.git /usr/local/Homebrew
  ln -sf /usr/local/Homebrew/bin/brew /usr/local/bin/brew
  /usr/local/bin/brew update --force --quiet
fi

# --- Nix（公式インストーラー、D7） ---------------------------------------------------
if [ ! -x "$NIX" ]; then
  log "install Nix"
  # Nix 2.36 以降は Intel Mac 版を配布していないので、配布している最後の 2.35.0 を入れる
  if [ "$(uname -m)" = arm64 ]; then
    NIX_INSTALL_URL=https://nixos.org/nix/install
  else
    NIX_INSTALL_URL=https://releases.nixos.org/nix/nix-2.35.0/install
  fi
  sh <(curl -fsSL "$NIX_INSTALL_URL") --daemon --yes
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
# Intel Mac は 26.05 に固定した nix-darwin を使う（unstable は x86_64-darwin 非対応）
if [ "$(uname -m)" = arm64 ]; then DARWIN_INPUT=nix-darwin; else DARWIN_INPUT=nix-darwin-intel; fi
log "darwin-rebuild switch ($HOST)"
if command -v darwin-rebuild >/dev/null; then
  sudo -H darwin-rebuild switch --flake "$DOTFILES_DIR#$HOST"
else
  sudo -H "$NIX" --extra-experimental-features 'nix-command flakes' \
    run --inputs-from "$DOTFILES_DIR" "$DARWIN_INPUT#darwin-rebuild" -- switch --flake "$DOTFILES_DIR#$HOST"
fi

# --- 手動で必要な作業 ---------------------------------------------------------------
log "done"
echo "TODO: App Store にサインイン（masApps のため）してから darwin-rebuild switch を再実行"
echo "TODO: gh auth login / sudo tailscale up --ssh / VS Code の Settings Sync を有効化"
echo "TODO: scripts/drift で manual-apps（手で入れる GUI アプリ）を確認"
