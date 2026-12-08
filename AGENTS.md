# AGENTS.md

Mac（nix-darwin）と WSL Ubuntu（home-manager 単体）の環境を、1 つの Nix flake で宣言的に管理するリポジトリ。
エージェント・人間ともに、作業前にこのファイルと `docs/` を読むこと。

- 設計と決定事項: [docs/design.md](docs/design.md)
- 現状の棚卸しと移行先: [docs/inventory.md](docs/inventory.md)
- 移行手順とチェックリスト: [docs/migration.md](docs/migration.md)

> **現在のステータス**: 移行完了（2026-12-02）。Mac と WSL の両方が、このリポジトリの宣言で動いている。使い方は [README.md](README.md)。

## 対象ホスト

| ホスト | OS | 管理方法 | flake の出力 | 適用コマンド |
|---|---|---|---|---|
| `kzmnoMacBook-Air` | macOS (arm64) | nix-darwin + home-manager（darwin モジュールとして） | `darwinConfigurations."kzmnoMacBook-Air"` | `sudo darwin-rebuild switch --flake ~/Developer/Nix` |
| `kzmnoMac-Pro` | macOS (Intel, x86_64) | 同上。**nixpkgs / nix-darwin / home-manager は 26.05 に固定**（`*-intel` の inputs） | `darwinConfigurations."kzmnoMac-Pro"` | 同上 |
| `KZM-WIN` | WSL2 Ubuntu 24.04 (x86_64) | home-manager 単体 | `homeConfigurations."kzm@KZM-WIN"` | `home-manager switch --flake ~/Developer/Nix` |

Intel Mac の注意: nixpkgs は 26.11 で x86_64-darwin をやめ、26.05 も 2026 年末でサポートが終わる。Homebrew も公式インストーラーが Intel を拒否するため、`bootstrap-mac.sh` が `/usr/local` に手動で clone する（brew 本体は Tier 3 として 2027 年 9 月ごろまで動く予定）。`nix flake update` しても `*-intel` の inputs は 26.05 のブランチから先には進まない。

リポジトリは両ホストとも `~/Developer/Nix` に置く（`mkOutOfStoreSymlink` が絶対パスに依存するため、パスはそろえる）。
リモートリポジトリは `https://github.com/naginoyu/Nix.git`。

## ディレクトリ構成

```
flake.nix / flake.lock   # darwinConfigurations, homeConfigurations, packages/apps.drift, formatter
hosts/
  mac/default.nix        # nix-darwin のホスト設定（primaryUser, home-manager の読み込み）
  mac/macbook-air.nix    # kzmnoMacBook-Air だけの設定（DNS）
  mac/mac-pro.nix        # kzmnoMac-Pro だけの設定（DNS）
  wsl/default.nix        # WSL 用 home-manager の入口
modules/darwin/
  nix.nix                # nix.settings, gc, optimise
  homebrew.nix           # cask / masApps（Homebrew の中身はここだけに書く）
  defaults.nix           # system.defaults（Finder, Dock など）
  manual-apps.nix        # 自動導入できない GUI アプリの一覧（my.manualApps。drift で存在を確認する）
pkgs/                    # nixpkgs に無いバージョンなどの自前パッケージ（blender-4_2.nix: Intel Mac 用）
home/
  common/                # Mac と WSL で共通
    default.nix          # my.dotfilesDir、herdr の設定リンク
    packages.nix         # nixpkgs から入れる CLI（両 OS 共通のもの）
    shell.nix            # zsh, エイリアス, 履歴, zoxide, ~/.local/bin
    git.nix              # git, gh
    mise.nix             # mise 本体と、宣言したランタイムの mise install
    lang-tools.nix       # packages/uv-tools*.txt と npm-global*.txt を適用
    installers.nix       # my.installers（公式インストーラーで入れるもの。無ければ入れる）
    claude.nix           # Claude Code の settings.json 生成と skills / commands / hooks のリンク
  darwin.nix             # Mac 専用（CLI、mise のランタイム、Homebrew の PATH、karabiner）
  linux.nix              # WSL 専用（CLI、mise のランタイム、.profile / .zshenv、swiftly, xtool, agmsg）
config/                  # アプリが書き換える設定の実体。mkOutOfStoreSymlink でリンクする
  claude/                # settings.{base,darwin,linux}.json と skills/ commands/ hooks/
  herdr/ karabiner/
  wsl/wsl.conf           # bootstrap-wsl.sh が /etc/wsl.conf に書く
packages/
  uv-tools.txt           # 共通。OS 固有は uv-tools.darwin.txt / uv-tools.linux.txt
  npm-global.txt         # 同上（npm-global.<os>.txt）
  apt.txt                # WSL で apt に残すもの（docker, tailscale, zsh, swift のビルド依存）
  apt-base.txt           # Ubuntu の初期パッケージ（drift の比較から除外）
scripts/
  bootstrap-mac.sh       # 新しい Mac を作る（Homebrew, Nix, darwin-rebuild switch）
  bootstrap-wsl.sh       # 新しい WSL を作る（apt, wsl.conf, Nix, home-manager switch, chsh）
  drift                  # 宣言とマシンの差分を表示（nix run .#drift）
docs/
```

## パッケージをどこに追加するか（上から順に判断する）

1. **CLI で nixpkgs にある** → `home/common/packages.nix`（OS 固有なら `home/darwin.nix` / `home/linux.nix`）
2. **Mac の GUI アプリ** → cask があれば `modules/darwin/homebrew.nix` の `casks`、App Store なら `masApps`
3. **言語ランタイム（node, python など）** → mise（`home/common/mise.nix`）。Nix ではランタイムを入れない
4. **uv tool / npm -g でしか入らない、または最新版が必要なツール** → `packages/uv-tools.txt` / `packages/npm-global.txt`（片方の OS だけなら `uv-tools.darwin.txt` などの OS 別ファイル）
5. **自分で更新する公式インストーラーのツール**（claude, t3, herdr, agmsg, swiftly, xtool など） → `my.installers` に `bins` / `check` / `install` を書く（共通は `home/common/installers.nix`、OS 固有は `home/darwin.nix` / `home/linux.nix`）。ツール側が入れるものは `install = null` にして確認だけする
6. **上のどれでもない**（手作業でしか入らない GUI アプリなど） → `modules/darwin/manual-apps.nix` に一覧として書く
7. **WSL でシステム全体に必要なもの**（docker, tailscale, `-dev` ライブラリ） → `packages/apt.txt`

迷ったら、なるべく番号の小さい方（より宣言的な方）を選ぶ。

## ルール

- **Homebrew の中身は `modules/darwin/homebrew.nix` だけに書く。** Brewfile は作らない。`brew install` を手で実行したら、同じ変更をここに書く。
- **CLI を Homebrew で入れない**（例外は、nixpkgs に無い、または macOS で壊れているものだけ。その場合は理由をコメントに書く）。
- **dotfiles は home-manager で管理する。** chezmoi は廃止済み。chezmoi のファイルを追加・編集しない。
- **アプリ自身が書き換える設定ファイル**（karabiner, zed, herdr など）は `config/` に置き、`config.lib.file.mkOutOfStoreSymlink` でリンクする。Nix ストアに入れると読み取り専用になり、アプリの保存が失敗する。karabiner はファイル単体ではなく `~/.config/karabiner` ディレクトリごとリンクする。
- **秘密情報をコミットしない**（`gh/hosts.yml`、各種トークン、`.claude.json`、`~/.claude/.credentials.json`、`~/.config/cloudflare` など）。必要になったら sops-nix などを別途検討する。
- **`~/.claude/settings.json` はシンボリックリンクにしない。** `config/claude/settings.base.json` + OS ごとのファイル + リポジトリ外の `~/.config/claude-code/secrets.json`（未作成時は `{}` として扱う）を activation でマージし、**パーミッション `600`（`umask 077`）** で生成する（`docs/design.md` の「Claude Code の設定」）。`config/claude/{skills,commands,hooks}/` の中身は**エントリ単位**で `~/.claude/<subdir>/<name>` にリンクする（`~/.claude/skills/synced` など、ツールが自動生成するものと共存させるため。ディレクトリごとリンクしない）。トークンや `env` の値をリポジトリ内の JSON に書かない。
- git の `user.name` は両ホストとも `Kazuki Kazama`。
- **WSL の apt で、Ubuntu のメタパッケージ（`ubuntu-wsl` など）の依存を `apt remove` しない。** メタパッケージごと消え、依存がすべて手動インストール扱いになる（tmux で一度起きた）。Nix 版を優先したいだけなら、apt 側はそのまま残してよい（PATH は Nix が先）。
- **WSL の `~/.profile` は POSIX sh で読めるように保つ。** T3 の SSH 接続は `sh` で読み込むので、bash 専用の構文は `BASH_VERSION` / `ZSH_VERSION` の判定の中に書く。`sh` から Nix や mise 管理のコマンドを使う場合は、`hm-session-vars.sh` と `~/.local/share/mise/shims` を `PATH` に含める（`mise activate` は POSIX sh 非対応）。
- **activation スクリプト**（インストーラー、uv tool、npm -g など）は最小限の `PATH` で動くため、Nix プロファイルの `PATH` を明示する。`npm` は `mise` 管理のため `mise x node -- npm ...` で実行し、`mise` ランタイム導入の後に走らせる。冪等にし、ネットワークエラーで switch 全体が失敗しないようにする。
- **`flake.lock` の更新は単独のコミットにする**（`nix flake update` → switch → 問題なければコミット）。
- 新しいモジュールは `git add` してから評価する（flake は git で追跡していないファイルを無視する）。

## 検証コマンド

```bash
nix flake check                                   # 評価エラーがないか
nix fmt                                           # nixfmt で整形
darwin-rebuild build --flake ~/Developer/Nix      # Mac: 適用せずにビルドだけ
home-manager build --flake ~/Developer/Nix        # WSL: 適用せずにビルドだけ
scripts/drift                                     # 宣言とマシンの差分
```

switch の前に build を通すこと。macOS の `sudo` はデフォルトで `HOME` を保持するため、`sudo nix ...` を使う場面では `sudo -H` を使う（または非 `sudo` で `build` を済ませてから適用する）と `~/.cache/nix` に root 所有のファイルが残らない。問題が起きたら前の世代に戻す（`darwin-rebuild --rollback` / `home-manager generations` から該当世代の `activate` を実行）。

## コミットメッセージ

Conventional Commits の形式にそろえる。`type` と `scope` は英語、要約と本文は日本語で書く。

```
<type>(<scope>): <要約>

<本文: なぜ変更したか。必要なときだけ>

<トレーラー: 手動作業、関連する決定事項など>
```

### type

| type | 使う場面 | 例 |
|---|---|---|
| `feat` | パッケージ、アプリ、設定、モジュールを**追加**する | `feat(home): ripgrep と fd を追加` |
| `fix` | 壊れている挙動を直す | `fix(wsl): .profile を POSIX sh で読めるように修正` |
| `remove` | パッケージ、アプリ、設定を**削除**する | `remove(homebrew): steipete/tap を削除` |
| `refactor` | 結果（入るもの・設定値）を変えずに構成を整理する | `refactor(home): git の設定を git.nix に分離` |
| `deps` | `flake.lock` の更新（**単独のコミット**にする） | `deps: flake.lock を更新` |
| `docs` | `AGENTS.md`、`docs/`、README | `docs: Claude Code の設定方針を追記` |
| `chore` | 上のどれにも当てはまらない雑務（`.gitignore`、整形だけ、など） | `chore: nix fmt を適用` |

### scope

変更した場所を 1 つ書く。複数にまたがる場合は、主な場所を書くか、scope を省く。

| scope | 対象 |
|---|---|
| `flake` | `flake.nix`（inputs、outputs） |
| `darwin` | `hosts/mac/`、`modules/darwin/nix.nix` など nix-darwin 全般 |
| `homebrew` | `modules/darwin/homebrew.nix` |
| `defaults` | `modules/darwin/defaults.nix` |
| `home` | `home/common/packages.nix` など、home-manager の共通部分 |
| `shell` / `git` / `mise` / `claude` | 各ツールの設定（`home/common/*.nix`、`config/<tool>/`） |
| `mac` / `wsl` | `home/darwin.nix` / `home/linux.nix`、`hosts/wsl/` などホスト固有の部分 |
| `apt` / `lang-tools` | `packages/apt.txt` / `packages/uv-tools.txt`、`npm-global.txt` |
| `scripts` | `scripts/`（bootstrap、drift） |

### 要約

- 50 文字程度まで。末尾に句点を付けない。
- 「何をしたか」を `〜を追加`、`〜を削除`、`〜を修正` の形で書く。パッケージ名やファイル名はそのまま書く。

### 本文とトレーラー

- 要約だけで理由が分からないときは、本文に**なぜ**を書く（例: cask ではなく manual-apps にした理由、Homebrew の CLI を例外的に使う理由）。
- switch のほかに**手作業が必要な変更**は、`手動作業:` のトレーラーに書く（例: `chsh`、App Store へのサインイン、`secrets.json` の作成、`wsl --shutdown`）。
- 設計の決定事項（`docs/design.md` の D 番号）に基づく変更は、`決定事項: D15` のように書く。
- `deps` のコミットは、本文に更新した input と、`nix flake update` が表示する変更前後のリビジョンを貼る。
- AI エージェントがコミットする場合は、そのツールが定める `Co-Authored-By:` トレーラーを最後に付ける。

### 1 コミットの単位

- 1 つのコミットには 1 つの論理的な変更だけを入れる（パッケージの追加と、モジュールの整理を混ぜない）。
- コミットする前に、そのコミットの時点で `nix flake check` と、対象ホストの `build` が通ること。
- `git diff --cached` で、秘密情報（トークン、`env` の値、`hosts.yml` など）が含まれていないことを確認する。

### 例

```
feat(homebrew): stats を cask で追加

手動で入れていたものを cask に切り替える。

決定事項: D10
```

```
fix(claude): settings.json を 600 で生成するように修正

secrets.json のトークンが他のユーザーから読める状態になっていた。
```

```
feat(wsl): zsh をログインシェルにする

手動作業: sudo apt install zsh && chsh -s /usr/bin/zsh
決定事項: D8
```

## リモート操作

WSL には Mac から `tailscale ssh kzm@kzm-wsl` で接続できる（Tailscale 上の名前は `kzm-wsl`、OS のホスト名は `KZM-WIN`）。
