# 棚卸し（2026-12-02 時点）

移行前の状態と、移行後の置き場所の対応表。

> **移行は完了済み（2026-12-02）。** この表は移行時の記録として残している。「要確認」だった点の結論:
> - nixpkgs の名前: `ccusage`、`_7zz`、`poppler-utils`、`resvg`、`wimlib`、`supabase-cli`、`deno` はすべてそのまま使えた。Rust は `rustc` + `cargo`
> - cask: `stats` はある。`davinci-resolve`、`sideloadly`、DiXiM は無い。`muse` cask は別アプリ（muse.ai）で、手元の Muse は Meta の `com.meta.endo` → いずれも manual-apps
> - Stats は過去の Brewfile にあったものが消えていたので、cask で入れ直した
> - t3 は T3 Code（Mac は cask、WSL は SSH 接続時）が入れる。herdr-core / hc は herdr 自身が入れる（`install = null` で確認だけ）
> - `~/.config/zed` には設定ファイルが無く（会話履歴などだけ）、管理対象にしなかった。ghostty も設定ファイルが無い
> - Claude Code の skills / commands / hooks は、両ホストともツールが生成したものだけだった（リポジトリには入れていない）

## Mac（kzmnoMacBook-Air）

### Homebrew の formula（`brew leaves`）

| 現在 | 移行先 | nixpkgs の名前 | 備考 |
|---|---|---|---|
| ccusage | home/common | `ccusage`（要確認） | 無ければ npm-global.txt に書く |
| chezmoi | **削除** | | D2 |
| fd | home/common | `fd` | |
| ffmpeg | home/common | `ffmpeg` | |
| gh | home/common | `gh` | WSL と共通 |
| git | home/common | `git`（`programs.git`） | |
| go | home/common | `go` | |
| imagemagick | home/common | `imagemagick` | |
| jq | home/common | `jq` | |
| mas | **削除**（nix-darwin が自動で使う） | | |
| mise | home/common | `mise` | D4 |
| poppler | home/common | `poppler-utils` | |
| resvg | home/common | `resvg` | |
| ripgrep | home/common | `ripgrep` | |
| rust | home/common | `rustup`（要検討）または `rustc` + `cargo` | |
| sevenzip | home/common | `_7zz` | |
| sheldon | **削除** | | `pkgs.zsh-completions` に置き換え |
| tailscale | **削除** | | D5。cask 版だけ残す |
| wimlib | home/common | `wimlib` | |
| zoxide | home/common | `zoxide`（`programs.zoxide`） | |

### cask → `modules/darwin/homebrew.nix`

`adobe-creative-cloud`, `antigravity`, `antigravity-cli`, `azookey`, `claude`, `discord`, `ghostty`, `google-chrome`, `karabiner-elements`, `notion`, `notion-cli`, `obsidian`, `parsec`, `playcover-community`, `raycast`, `t3-code`, `tailscale-app`, `visual-studio-code`, `vlc`

tap: `steipete/tap` → **削除**（D14）

### App Store → `masApps`

| アプリ | ID |
|---|---|
| Amphetamine | 937984704 |
| LINE | 539883307 |

### VS Code 拡張

Settings Sync に任せる（D11）。今の Brewfile にある 14 個は、Settings Sync で同期されていることを確認してから Brewfile と一緒に削除する。

### Homebrew 以外で入れた GUI アプリ（`/Applications`）

| アプリ | 移行先 | 備考 |
|---|---|---|
| DaVinci Resolve、Blackmagic RAW、Blackmagic Proxy Generator | cask `davinci-resolve`（要確認）か manual-apps | D10。Blackmagic RAW と Proxy Generator は DaVinci に同梱か確認する |
| Adobe Illustrator 2026 | manual-apps（Creative Cloud から入れる） | |
| DiXiM Play U / U-1 | App Store にあれば masApps、無ければ manual-apps | 要確認 |
| Muse | manual-apps | 入手先を確認する |
| Sideloadly | cask `sideloadly`（要確認） | D10 |
| pydtcpip-GUI | manual-apps | |
| Stats | cask `stats` | chezmoi に「Add Stats.」のコミットがあるのに Brewfile にも /Applications にも無い。要確認 |
| Karabiner-EventViewer | （karabiner-elements に同梱） | |
| PlayCover の中のアプリ（`~/Applications/PlayCover`） | 管理しない | |

### Homebrew 以外で入れた CLI（`~/.local/bin`）

| ツール | 入れ方 | 移行先 |
|---|---|---|
| claude | 公式インストーラー | installers.nix（D12） |
| agy | `antigravity-cli` cask と `~/.local/bin/agy`（約 231MB の実体）が二重存在 | cask に統一。`~/.local/bin/agy` は削除する |
| browser-use、browser-use-tui、browseruse | `uv tool` | uv-tools.txt |
| claude-swap、cswap | `pipx`（`~/Library/Application Support/pipx/venvs/claude-swap`） | uv-tools.txt（WSL と共通）。`pipx uninstall` 後に移行 |
| herdr-app、herdr-core、hc | 公式インストーラー?（`herdr-app` は `~/Applications/Herdr.app` 不在でリンク切れ） | installers.nix か mise（WSL は mise）。リンク切れ整理 |
| t3 | t3-code の cask / 公式 | 要確認 |
| pipx、python3.13、python3.14、uv、uvx、userpath、argcomplete 関係 | uv / pipx の直接インストール | `uv` は Nix に移し、`~/.local/bin/{uv,uvx}` を削除。`pipx` と関連コマンドは削除 |

### mise

`node = "latest"`, `python = "latest"` → `home/common/mise.nix` に移す（WSL と共通にするか、ホストごとに分けるかは実装のときに決める）。

### 設定ファイル

| ファイル | 今の管理 | 移行先 |
|---|---|---|
| `~/.zshrc`, `~/.zprofile` | chezmoi | `programs.zsh`（`dot_zprofile` の Obsidian CLI パスが必要なら `home/darwin.nix` へ） |
| `~/.gitconfig` | chezmoi | `programs.git`（`user.name = "Kazuki Kazama"`、D13） |
| `~/.config/git/ignore` | 未管理 | `programs.git.ignores` |
| `~/.config/sheldon/plugins.toml` | chezmoi | 削除 |
| `~/Library/Preferences/com.apple.dock.plist` | chezmoi（plist をそのまま） | `system.defaults.dock` に変換する（plist の中身を確認する） |
| Finder などの設定 | `run_once_macos-defaults.sh` | `system.defaults.finder` / `NSGlobalDomain` |
| `~/.config/karabiner` | 未管理 | `config/karabiner/`（ディレクトリごとリンク） |
| `~/.config/zed` | 未管理 | 設定ファイルだけ `config/zed/` に置く（会話履歴などは除く） |
| `~/.config/herdr/config.toml` | 未管理 | `config/herdr/`（WSL と共通。`~/.config/herdr-app` の要否も確認） |
| ghostty の設定 | 無い（初期設定のまま） | 作るときは `config/ghostty/` |
| `~/.config/gh` | 未管理 | `programs.gh`（`hosts.yml` は管理しない） |
| `~/.config/raycast` | 未管理 | **管理しない**（D16） |
| `~/.config/cmux`, `browseruse`, `codexbar` | 未管理 | 管理しない（必要になったら追加） |
| `~/.claude/settings.json`（`model = sonnet`, `tui`, `theme`） | 未管理 | 生成する（D15）。`model` は darwin 用のファイルへ |
| `~/.claude/skills/` | 未管理 | `config/claude/skills/`（WSL の分と統合する） |
| `~/.claude/settings.local.json`, `settings.json.bak-*` | 未管理 | 管理しない。バックアップは中身を確認して削除 |

## Claude Code（両ホスト共通、D15）

| 項目 | Mac | WSL | 移行先 |
|---|---|---|---|
| `settings.json` の共通部分 | `tui = fullscreen`, `theme = dark` | 同じ | `config/claude/settings.base.json` |
| ホストごとの部分 | `model = sonnet` | herdr の `SessionStart` hook、`agentPushNotifEnabled` | `settings.darwin.json` / `settings.linux.json` |
| 秘密情報 | なし | `env.ANTHROPIC_BASE_URL`、**`env.ANTHROPIC_AUTH_TOKEN`（今は平文で settings.json に入っている）** | `~/.config/claude-code/secrets.json`（リポジトリの外） |
| `skills/` | あり（2 件） | あり（1 件） | `config/claude/skills/` に統合 |
| `commands/` | 無い | あり | `config/claude/commands/` |
| `hooks/` | 無い | あり（`herdr-agent-state.sh`） | `config/claude/hooks/` |

## WSL（KZM-WIN, Ubuntu 24.04）

WSL_dotfiles（commit `c10647c`, 2026-10-28）は origin と一致している。ただし、マシンにはそれ以降に入れたものがある。

### apt

| パッケージ | 現在 | 移行先 |
|---|---|---|
| build-essential, ca-certificates, curl, git, unzip | apt.txt | apt に残す（git は Nix にも入れる） |
| sqlite3, tmux | apt.txt | Nix（`sqlite`, `tmux`） |
| docker-ce 一式, tailscale | apt.txt | apt に残す（D3） |
| zip, gnupg2 | **マニフェスト外** | Nix（`zip`, `gnupg`） |
| libcurl4-openssl-dev, libpython3-dev, libxml2-dev, libncurses-dev, libz3-dev, pkg-config, zlib1g-dev, usbmuxd, libimobiledevice-utils, libfuse2t64 | **マニフェスト外**（Swift と xtool のため） | apt に残す（swiftly の Swift が使う。apt.txt に追記する） |
| zsh | 無い | apt で追加する（D8） |

### mise（`~/.config/mise/config.toml`）

| ツール | 移行先 |
|---|---|
| node = "lts" | mise のまま |
| gh | Nix |
| uv | Nix |
| herdr | mise のまま、または Nix（要確認） |

### マニフェストに無い、手で入れたもの

| ツール | 場所 | 移行先 |
|---|---|---|
| Swift 6.4.2（swiftly） | `~/.local/share/swiftly` | home/linux.nix（installers）。`.profile` の分岐も一緒に移す |
| xtool | `~/.local/bin/xtool` | home/linux.nix（installers） |
| supabase | `~/.local/bin/supabase` | Nix（`supabase-cli`） |
| deno | `~/.deno/bin/deno` | Nix（`deno`） |
| gh（直置き） | `~/.local/bin/gh` | 削除（Nix の gh を使う） |
| Node 22.23.4 | `~/.local/node`（`.bashrc` に PATH を直接追記） | mise（D17）。wol-controller のディレクトリの `mise.toml` に `node = "22"`。`~/.local/node` は削除 |
| claude, t3, agmsg, herdr-core | `~/.local/bin` | installers.nix |
| claude-swap | uv tool | uv-tools.txt |

### その他

| 内容 | 扱い |
|---|---|
| `/etc/wsl.conf`（`systemd=true`, `default=kzm`） | bootstrap-wsl.sh で適用（Nix の対象外） |
| docker グループ | bootstrap-wsl.sh で追加 |
| systemd ユーザーサービス（t3code, agmsgd-*, cswap-auto） | 各ツールが生成するので管理しない |
| `~/.gitconfig`（`autocrlf = input`, `pull.rebase = false`, `defaultBranch = main`, gh の credential helper） | `programs.git`。`user.name` は `Kazuki Kazama` にそろえる（D13）。その他の設定は共通モジュールへ |
| `~/.config/{cloudflare,.wrangler,astro,mapcat,xtool,gh}` | 認証情報と状態なので管理しない |
