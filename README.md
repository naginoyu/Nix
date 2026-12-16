# Nix

Mac（nix-darwin）と WSL Ubuntu（home-manager 単体）の環境を、1 つの Nix flake で管理するリポジトリ。
設計と作業ルールは [AGENTS.md](AGENTS.md) と [docs/](docs/) を参照。

| ホスト | 管理方法 | 設定の入口 |
|---|---|---|
| `kzmnoMacBook-Air`（macOS, arm64） | nix-darwin + home-manager | `hosts/mac/` |
| `kzmnoMac-Pro`（macOS, Intel） | nix-darwin + home-manager（26.05 に固定） | `hosts/mac/` |
| `KZM-WIN`（WSL2 Ubuntu 24.04） | home-manager 単体 | `hosts/wsl/` |

## 普段の使い方

リポジトリは両ホストとも `~/Developer/Nix` に置く。

```bash
# 設定を変えたら（Mac）
darwin-rebuild build --flake ~/Developer/Nix     # まずビルドだけ
sudo -H darwin-rebuild switch --flake ~/Developer/Nix

# 設定を変えたら（WSL）
home-manager build --flake ~/Developer/Nix
home-manager switch --flake ~/Developer/Nix

# 宣言とマシンの差分（手で入れたもの、Claude Code が書き換えた設定など）
nix run ~/Developer/Nix#drift
nix run ~/Developer/Nix#drift -- --outdated   # 更新できるものも表示

# パッケージを全部更新する
cd ~/Developer/Nix && nix flake update   # → build → switch → flake.lock だけをコミット
```

何かを追加するときは、AGENTS.md の「パッケージをどこに追加するか」に従う（CLI は nixpkgs、Mac の GUI アプリは cask、ランタイムは mise …）。

## 自動更新（Mac）

両 Mac では launchd デーモン `nix-auto-upgrade`（`modules/darwin/auto-upgrade.nix`）が 30 分ごとに `~/Developer/Nix` で `git fetch` → `git pull --ff-only` → `darwin-rebuild switch` を実行する（間隔は `my.autoUpgrade.intervalMinutes`）。作業ツリーが dirty、または fast-forward できないときはスキップし、ビルドや switch が失敗したら現世代のまま残る。`flake.lock` は更新しない。ログは `/var/log/nix-auto-upgrade.log`。止めるには `sudo launchctl bootout system/org.nixos.nix-auto-upgrade`（再度の switch で復活する）、恒久的には `my.autoUpgrade.enable = false` にして switch する。

## 新しいマシンを作る

### Mac

```bash
curl -fsSL https://raw.githubusercontent.com/naginoyu/Nix/main/scripts/bootstrap-mac.sh | bash
```

Xcode Command Line Tools、Homebrew、Nix を入れ、リポジトリを clone して `darwin-rebuild switch` する。
ホスト名（`scutil --get LocalHostName`）が flake の `darwinConfigurations` に無い場合は、先に `flake.nix` に追加する。

その後の手作業:

- App Store にサインインして、もう一度 `darwin-rebuild switch`（App Store アプリのため）
- `gh auth login`、`sudo tailscale up --ssh`、VS Code の Settings Sync の有効化
- `nix run ~/Developer/Nix#drift` で、手で入れる GUI アプリ（`modules/darwin/manual-apps.nix`）を確認

### WSL

```bash
curl -fsSL https://raw.githubusercontent.com/naginoyu/Nix/main/scripts/bootstrap-wsl.sh | bash
```

apt（Docker、Tailscale、zsh など）、`/etc/wsl.conf`、docker グループ、Nix、home-manager、ログインシェルの zsh 化までを行う。
`homeConfigurations."<user>@<hostname>"` が flake に無い場合は、先に追加する。

その後の手作業:

- Claude Code でプロキシなどの `env` を使う場合は `~/.config/claude-code/secrets.json`（パーミッション 600）に書いて `home-manager switch`
- `gh auth login`、`sudo tailscale up`
- 表示された場合は PowerShell で `wsl --shutdown`（systemd と docker グループの反映）

## 秘密情報

リポジトリには入れない。Claude Code の `env`（API のトークンなど）は `~/.config/claude-code/secrets.json` に置き、switch のたびに `~/.claude/settings.json`（600）へマージされる。

## 戻し方

| 状況 | 方法 |
|---|---|
| Mac の switch 後に問題が起きた | `sudo darwin-rebuild --rollback` |
| WSL の switch 後に問題が起きた | `home-manager generations` で前の世代を確認し、`<path>/activate` を実行 |
| 移行前の dotfiles を見たい | 各ホストの `~/nix-migration-backup/` |
