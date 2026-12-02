# 移行手順

> 2026-12-02 に全フェーズ完了。実際の作業内容に合わせて注記している。新しいマシンを作るときは README.md の手順を使う。

各フェーズの終わりで、両ホストとも普段どおり使える状態にする。失敗したら前の世代に戻せる（Nix）か、まだ旧方式が残っている状態で進める。

## Phase 0: 準備

- [x] `~/Developer/Nix` を `github.com/naginoyu/Nix` と結びつける（`git init` + remote）
- [x] chezmoi のリポジトリと WSL_dotfiles は、この時点ではそのまま残す
- [x] 今の状態の記録を残す: `brew bundle dump --file=~/Brewfile.before-nix`、`defaults read > ~/defaults.before-nix.txt`（`~/nix-migration-backup/` に dotfiles、karabiner、chezmoi のソースと一緒に保存）
- [x] Settings Sync で VS Code 拡張が同期されていることを確認する（D11）
- [x] 未決事項 Q1〜Q5 を決める（D13〜D17 として決定済み）

## Phase 1: Mac に Nix と home-manager を入れ、CLI を移す

- [x] 公式インストーラーで Nix を入れる（D7）。Homebrew はそのまま
- [x] flake のひな形（`flake.nix`, `hosts/mac`, `home/common`）を作る
- [x] nix-darwin を最小構成で初めて適用する（`sudo -H nix run nix-darwin/master#darwin-rebuild -- switch --flake ~/Developer/Nix`、または非 `sudo` で `build` してから適用し、`~/.cache/nix` に root 所有を作らない）
  - この段階では `homebrew.enable = false` にしておき、Brewfile と chezmoi は今のまま動かす
- [x] `home/common/packages.nix` に CLI を書いて switch する（棚卸しの formula 表）
- [x] Brewfile から移した formula を削除し、`brew uninstall` する（chezmoi の `run_onchange` が cleanup するので、Brewfile の編集と chezmoi apply で消える）
- [x] `which <cmd>` が `/etc/profiles/per-user/kzm/bin` か `~/.nix-profile` を指すことを確認する（この時点では chezmoi の `.zprofile` が `/opt/homebrew/bin` を先に積むため、`brew uninstall` の後に確認する）

## Phase 2: nix-darwin に Homebrew と macOS の設定を移す

- [x] `modules/darwin/homebrew.nix` に cask、mas、tap を書く。`cleanup = "uninstall"`（D9）
- [x] tailscale の formula と自前の launchd デーモンを止めて削除する（D5）。cask 版でログインし直す
- [x] `modules/darwin/defaults.nix` に Finder の設定と Dock の設定（plist を変換）を書く
- [x] `homebrew.enable = true` にして switch する
- [x] chezmoi の `dot_Brewfile`、`run_onchange_before_brew-bundle.sh.tmpl`、`run_once_install-homebrew.sh`、`run_once_macos-defaults.sh` を削除する
- [x] `scripts/drift` の Mac 部分を作る

## Phase 3: Mac の dotfiles を home-manager に移し、chezmoi を廃止する

- [x] `programs.zsh`、`programs.git`、mise、zoxide を home-manager で設定する（今の `.zshrc` の PATH の重複は直し、`brew shellenv` で `/opt/homebrew/bin` が Nix より優先されない順序にする。必要なら `dot_zprofile` の Obsidian CLI パスも移す）
- [x] `config/` に karabiner、zed、herdr の設定を移し、`mkOutOfStoreSymlink` でリンクする（`~/.config/herdr-app` の扱いと `~/.local/bin/herdr-app` のリンク切れも整理）
- [x] `uv-tools.txt` と `installers.nix` を作る（browser-use、claude-swap、claude、herdr など）。シャドウイング防止のため、`~/.local/bin/{uv,uvx,agy}` の削除と `pipx` 版 `claude-swap` / `pipx` 関連コマンドの削除を行う
- [x] Claude Code の設定を移す（D15）: `settings.*.json` に分け、`config/claude/<subdir>/` の中身をエントリ単位でリンクする仕組みを作る（今ある skills はすべてツール生成のため、リポジトリには入れていない）。Mac には秘密情報が無いので `secrets.json` は空の `{}`（または未作成）で始め、`~/.claude/settings.json` は `600` で生成する
- [x] `backupFileExtension = "before-nix"` で switch する。できた `*.before-nix` を確認してから削除する
- [x] chezmoi を廃止する: `~/.local/share/chezmoi` と `~/.config/chezmoi` を削除し、GitHub の Mac_dotfiles はアーカイブする
- [x] 新しいターミナルで、zsh の補完、履歴、mise、zoxide、`which uv agy claude-swap` が意図したパスを指すことを確認する

## Phase 4: WSL に Nix と home-manager を入れる

- [x] WSL でリポジトリを `~/Developer/Nix` に clone する
- [x] Nix を公式インストーラー（`--daemon`、systemd 有効）で入れ、`/etc/nix/nix.conf` で `experimental-features = nix-command flakes` と `trusted-users = root kzm` を有効にする
- [x] `apt install zsh` → `chsh -s /usr/bin/zsh`（D8）
- [x] `home/linux.nix` を作る（`.profile` の POSIX 互換＋`hm-session-vars.sh` と `~/.local/share/mise/shims`、swiftly、xtool）
- [x] 初回の switch: `nix run home-manager/master -- switch --flake ~/Developer/Nix`
- [x] 重複を整理する: mise から gh と uv を外す、`~/.local/bin/{gh,uv,uvx,mise,supabase}` と `~/.deno` を削除、apt から sqlite3 と zip を外す（tmux は `ubuntu-wsl` の依存なので apt にも残す。一度 `apt remove tmux` で `ubuntu-wsl` ごと消えたため入れ直し、依存を `apt-mark auto` で戻した）
- [x] wol-controller の Node を mise に移す（D17）: wol-controller のディレクトリで `mise use node@22` → 動作確認 → `~/.local/node` と `.bashrc` の PATH の追記を削除
- [x] Claude Code の設定を移す（D15）: `settings.json` の `env`（トークン）を `~/.config/claude-code/secrets.json`（600）に移してから switch し、生成される `~/.claude/settings.json` も `600` になることを確認する。hooks と commands はツール（herdr、agmsg）が生成したものなので、リポジトリには入れずそのまま残す
- [x] `packages/apt.txt` に Swift と xtool のビルド依存を追記し、`bootstrap-wsl.sh` で `wsl.conf`、docker、tailscale を扱う
- [x] T3 の SSH 接続、t3code.service、agmsgd、docker、tailscale が動くことを確認する
- [x] WSL_dotfiles をアーカイブする

## Phase 5: 仕上げ

- [x] 手で入れた GUI アプリを cask に切り替える（D10）。残ったものは manual-apps.nix に書く（Stats は cask で導入。DaVinci Resolve、Sideloadly、DiXiM、Muse などは cask が無い、または別アプリだったため manual-apps）
- [x] `scripts/drift` を両ホストで完成させ、`nix run .#drift` に登録する
- [x] `bootstrap-mac.sh` と `bootstrap-wsl.sh` を、新しいマシン（または VM）で 1 から試すつもりで見直す（shellcheck を通し、今回の手作業の手順と突き合わせた。新しいマシンでの通しの実行はまだ）
- [x] Homebrew の cleanup を `"zap"` にするか検討する（D9: `"uninstall"` のまま運用すると決定）
- [x] README を書く

## 戻し方

| 状況 | 方法 |
|---|---|
| Mac の switch 後に問題が起きた | `sudo darwin-rebuild --rollback` |
| WSL の switch 後に問題が起きた | `home-manager generations` で前の世代のパスを確認し、`<path>/activate` を実行 |
| Nix ごとやめたい（Mac） | `nix-darwin` の uninstaller → Nix 公式のアンインストール手順。Homebrew はそのまま残る |
| home-manager が既存ファイルを上書きした | `*.before-nix` から元に戻す |
