# 設計

## 目的

- Mac（現在は Homebrew と chezmoi）と WSL Ubuntu（現在は WSL_dotfiles のスクリプト）の環境を、**1 つのリポジトリで宣言的に管理する**。
- Homebrew で入れたものだけでなく、**それ以外の方法で入れたもの**（公式インストーラー、uv tool、手で入れた GUI アプリ、macOS の設定）も管理するか、少なくとも一覧にして差分を検出できるようにする。
- 新しいマシンを、ブートストラップ用のスクリプト 1 本と switch で再現できるようにする。

## 決定事項

2026-12-02 にオーナーと合意した内容。

| # | 項目 | 決定 | 理由 |
|---|---|---|---|
| D1 | 基盤 | Nix Flakes + nix-darwin + home-manager | `flake.lock` で全ホストのバージョンを固定できる。Mac のシステム設定は nix-darwin、ユーザー環境は home-manager で共通化する |
| D2 | dotfiles | **chezmoi を廃止**し、home-manager に一本化 | 管理場所を 1 つにする |
| D3 | WSL | **Ubuntu のまま home-manager を単体で使う**（NixOS-WSL は将来の検討） | リスクが低く、共通モジュールがすぐ使える。Docker と Tailscale は apt のまま |
| D4 | 言語ランタイム | **Node / Python は mise のまま**。mise 本体は Nix で入れる | プロジェクトごとのバージョン切り替えに慣れているため。devShell は将来の検討 |
| D5 | Tailscale（Mac） | **formula の `tailscale` だけ**。`tailscaled` は nix-darwin の `launchd.daemons` で起動し、cask の `tailscale-app` は廃止（2026-12-08 に cask 版から変更） | GUI 版は Tailscale SSH のサーバーになれない |
| D6 | リポジトリ | `~/Developer/Nix` → `github.com/naginoyu/Nix` | 両ホストで同じパスにする |
| D7 | Nix のインストーラー | **公式インストーラー**（マルチユーザー） | nix-darwin が `nix.conf` まで管理でき、構成が単純になる |
| D8 | シェル | **Mac も WSL も zsh にそろえる**。WSL の bash は最小限の設定だけ残す | シェル設定を共通モジュールに 1 回書けば済む |
| D9 | Homebrew のお掃除 | `cleanup = "uninstall"` のまま運用する（`"zap"` にはしない。2026-12-02 に確定） | `zap` は宣言から外しただけのアプリの設定データまで消す。誤って外したときに取り返せなくなるため |
| D10 | 手で入れたアプリ | cask があるもの（DaVinci Resolve, Sideloadly, Stats など）は**移行の最後に cask へ切り替える** | 入れ直しになるので、最後にまとめて行う |
| D11 | VS Code 拡張 | **VS Code の Settings Sync に任せる**（Nix では管理しない） | 二重管理を避ける |
| D12 | Claude Code | **公式インストーラーのまま**（nixpkgs 版は使わない） | 自動で更新でき、nixpkgs 版より新しい |
| D13 | git の名前 | 両ホストとも `user.name = "Kazuki Kazama"`、email は共通 | ホストごとに名前が違うのを解消する |
| D14 | `steipete/tap` | **削除** | どのパッケージにも使われていない |
| D15 | Claude Code の設定 | **管理する**（詳しくは「Claude Code の設定」の節） | Mac と WSL で skills や hooks を共有したい |
| D16 | Raycast | **管理しない**（Raycast 自身の書き出し・同期機能を使う） | 設定の形式が非公開で、宣言的に扱えない |
| D17 | WSL の Node 22（wol-controller 用） | **mise に寄せる**（wol-controller のディレクトリで `mise.toml` に `node = "22"`）。`~/.local/node` と `.bashrc` の PATH の追記は削除 | ランタイムは mise にまとめる（D4） |
| D18 | Intel Mac（`kzmnoMac-Pro`） | **管理対象に加える**。Nix は 26.05 に固定、Homebrew は `/usr/local` に手動で clone する（2026-12-04） | nixpkgs と Homebrew の公式インストーラーが Intel をやめた。CLI と設定は 26.05 のまま、cask は brew が動くうち（2027 年 9 月ごろまで）は使う |

## 全体の構成

```
                       flake.nix（inputs は flake.lock で固定）
                ┌──────────────┴───────────────┐
  darwinConfigurations                 homeConfigurations
  "kzmnoMacBook-Air"                   "kzm@KZM-WIN"
        │                                    │
  nix-darwin                          home-manager（単体）
   ├ modules/darwin/*                       │
   │   ├ nix 設定, GC                       │
   │   ├ homebrew（cask, mas）              │
   │   └ system.defaults                    │
   └ home-manager（darwin モジュール）      │
        └──────────── home/common ──────────┘   ← Mac と WSL で共通
                 home/darwin.nix   home/linux.nix
```

### flake の inputs

| input | ブランチ | 備考 |
|---|---|---|
| `nixpkgs` | `nixpkgs-unstable` | Mac と Linux で共通にする（新しいツールの追従を優先） |
| `nix-darwin` | `master`（`inputs.nixpkgs.follows = "nixpkgs"`） | |
| `home-manager` | `master`（`inputs.nixpkgs.follows = "nixpkgs"`） | |
| `nixpkgs-intel`、`nix-darwin-intel`、`home-manager-intel` | `nixpkgs-26.05-darwin`、`nix-darwin-26.05`、`release-26.05` | Intel Mac（`kzmnoMac-Pro`）専用。nixpkgs は 26.11 で x86_64-darwin をやめたため、最後に対応している 26.05 に固定する（D18） |

安定性を優先したくなったら、nixpkgs をリリースブランチ（`nixpkgs-YY.MM-darwin` / `nixos-YY.MM`）に切り替え、nix-darwin と home-manager も対応するブランチにそろえる。

将来追加を検討するもの: `nix-homebrew`（Homebrew 本体のインストールも宣言的にする）、`sops-nix`（秘密情報）。

### 各層の担当

| 層 | 担当 | 担当しないもの |
|---|---|---|
| nix-darwin | `nix.conf`、GC、`/etc/zshrc`（`programs.zsh.enable`）、Homebrew の cask と App Store アプリ、`system.defaults`、`system.primaryUser` | ユーザーの dotfiles |
| home-manager（共通） | CLI パッケージ、zsh、git、mise の設定、uv tool と npm -g の適用、公式インストーラーの確認、`~/.config` の各種設定 | GUI アプリ、システム全体のサービス |
| home-manager（darwin） | karabiner、ghostty、zed、Homebrew の PATH | |
| home-manager（linux） | `~/.profile`、bash の最小限の設定、swiftly と xtool、systemd ユーザーサービス（必要になったら） | docker、tailscale、`wsl.conf` |
| apt（WSL） | docker、tailscale、build-essential、Swift と xtool のビルド依存の `-dev` ライブラリ | CLI ツール全般 |
| Homebrew（Mac） | GUI アプリ（cask）、App Store（mas 経由） | CLI ツール |
| mise | node、python（WSL では node の LTS 版も） | mise 以外の CLI（gh、uv などは Nix に移す） |

## 方針の詳細

### Homebrew（Mac）

- Homebrew 本体はブートストラップで公式インストーラーから入れる。中身は nix-darwin の `homebrew` モジュールで宣言する。
- `homebrew.onActivation`: `autoUpdate = false`、`upgrade = false`、`cleanup = "uninstall"`（D9）。
  - cask の更新は、アプリ自身の自動更新か、たまに `brew upgrade --cask` を手で実行する。
- `masApps = { Amphetamine = 937984704; LINE = 539883307; }` の形式で書く。App Store へのサインインは手作業。
- tap は `homebrew.taps` に書く。今の `steipete/tap` は削除する（D14）。

### dotfiles

- 書き換えられない設定（zsh、git、mise など） → home-manager の `programs.*` か `xdg.configFile` / `home.file` で生成する（Nix ストアへのシンボリックリンクになる）。
- アプリが書き換える設定 → `config/` に実体を置き、`mkOutOfStoreSymlink "${dotfilesDir}/config/..."` でリンクする。編集するとそのまま `git diff` に出る（WSL_dotfiles のシンボリックリンクと同じ使い勝手）。
- 既存ファイルとぶつかったときのために `home-manager.backupFileExtension = "before-nix"` を設定する。
- `dotfilesDir = "${config.home.homeDirectory}/Developer/Nix"` を共通の変数として定義する。

### シェル（D8）

- zsh の設定は `home/common/shell.nix` の `programs.zsh` に集約する（履歴、補完、キーバインド、エイリアスは今の `.zshrc` から移す）。
- sheldon は廃止する。zsh-completions は `pkgs.zsh-completions` で入れる。
- Mac: nix-darwin の `programs.zsh.enable = true` で、Nix の環境変数を `/etc/zshrc` に入れる。Homebrew の `brew shellenv` は `home/darwin.nix` で読み込むが、`/opt/homebrew/bin` が Nix の PATH（`/etc/profiles/per-user/kzm/bin` 等）を隠さないよう、Nix の PATH を優先する順序にそろえる。今の `.zprofile` にある Obsidian CLI パス（`/Applications/Obsidian.app/Contents/MacOS`）も必要なら `home/darwin.nix` に移す。
- WSL: ログインシェル用の zsh は apt で入れ、`chsh` する（`/etc/shells` に載っている必要があるため）。設定は home-manager が生成する。
  - `~/.profile` は POSIX sh で読めるように保つ（AGENTS.md のルール参照）。今ある swiftly の分岐を移すほか、T3 の SSH 接続（`sh`）で Nix や mise 管理のコマンドを使うために `hm-session-vars.sh` と `~/.local/share/mise/shims` を `PATH` に含める（`mise activate` は POSIX sh 非対応のため shims を使う）。
- 今の `.zshrc` にある間違い（`/usr/local/bin/git` を PATH に追加している、`~/.local/bin` の追加が 3 回ある）は、移行のときに直す。

### Homebrew 以外で入れたもの

| 種類 | 仕組み | 冪等性 |
|---|---|---|
| uv tool | `packages/uv-tools.txt` を `home.activation` で読み、入っていないものだけ `uv tool install` | リストに無いものは消さない（drift で警告する） |
| npm -g | `packages/npm-global.txt`、仕組みは同上（Node は mise 管理のため `mise x node -- npm` で実行） | 同上 |
| 公式インストーラー | `home/common/installers.nix` に「コマンド名、インストールコマンド、対象 OS」を書き、無ければ実行する | 自動更新はツールに任せる |
| 手で入れた GUI アプリ | `modules/darwin/manual-apps.nix` に「アプリ名、入手先の URL」を書く | drift で存在を確認するだけ |
| macOS の設定 | `system.defaults.*`（Finder, Dock, NSGlobalDomain など）。対応するオプションが無いものは `system.defaults.CustomUserPreferences` に書く | switch のたびに反映される |

activation スクリプトは最小限の `PATH` で実行されるため、冒頭で Nix プロファイルの `PATH` を明示し、`npm -g` は `mise` のランタイム導入より後に実行する順序にする。また、ネットワークエラーで switch を失敗させないようにし（`|| echo warn`）、ログだけ残す。

### 差分の検出（`scripts/drift`）

WSL の `envdiff` の考え方を両ホストに広げる。宣言とマシンの差分を `+`（マシンにだけある）と `-`（宣言にだけある）で表示する。

| 調べる対象 | Mac | WSL |
|---|---|---|
| `brew leaves` / `brew list --cask` と `homebrew.nix` | ✓ | |
| `/Applications` と（cask + mas + manual-apps） | ✓ | |
| apt の手動マークのパッケージと `packages/apt.txt`（ベースのパッケージは除外） | | ✓ |
| `uv tool list` と `uv-tools.txt` | ✓ | ✓ |
| `npm ls -g` と `npm-global.txt` | ✓ | ✓ |
| `mise ls` と `mise.nix` | ✓ | ✓ |
| `~/.local/bin`、`~/.deno/bin`、`~/.cargo/bin`、`~/go/bin` の直置きバイナリ | ✓ | ✓ |
| `~/.claude/settings.json` と生成結果（D15） | ✓ | ✓ |
| リポジトリの未コミットの変更 | ✓ | ✓ |

- `homebrew.nix` との比較はテキスト解析ではなく、`nix eval --json` で評価済みの設定（`brews` / `casks` / `masApps`）を取得して行う。`masApps` があると nix-darwin が `mas` を暗黙的に Homebrew へ追加するため、`mas` の存在も考慮する。
- `~/.claude/settings.json` の比較は、キー順やインデントの差で誤検知しないよう `jq -S .` で正規化してから差分を取る。
- `nix run .#drift` でも実行できるように、flake の `apps` に登録する。

### Nix の運用

- `nix.settings`: `experimental-features = nix-command flakes`、`trusted-users`。WSL の `/etc/nix/nix.conf` にも `trusted-users = root kzm` を入れておく。
- GC: nix-darwin の `nix.gc.automatic`、`nix.optimise.automatic`。WSL（マルチユーザー Nix）は home-manager の `nix.gc` を使うと `nix.package` の設定有無で公式インストーラー側と二重になりやすいため、実装時に公式 `nix` との整合（または自前の systemd タイマー）を確認する。
- macOS で `sudo nix ...` を実行する場合は、root 所有のファイルが `~/.cache/nix` に残らないよう `sudo -H` を使う（または非 `sudo` で `build` してから適用する）。
- 更新の流れ: `nix flake update` → build → switch → 問題なければ `flake.lock` を単独でコミット。

### Claude Code の設定（D15）

`~/.claude` の中には、共有したい設定、ホストごとの設定、秘密情報、状態が混ざっている。種類ごとに分けて扱う。

| 対象 | 扱い |
|---|---|
| `skills/`、`commands/`、`hooks/` | `config/claude/<subdir>/` に実体を置き、**中のエントリ単位**で `~/.claude/<subdir>/<name>` に `mkOutOfStoreSymlink` でリンクする。Mac と WSL で共有する。`~/.claude/skills/synced`（Anthropic の同期）、`commands/agmsg.md`（agmsg）、`hooks/herdr-agent-state.sh`（herdr）のように**ツールが生成するものはリポジトリに入れず、そのまま残す** |
| `settings.json` | 下の「生成する」方式で作る |
| `.credentials.json`、`~/.claude.json`、`history.jsonl`、`projects/`、`sessions/`、`session-env/`、`file-history/`、`plugins/`、`cache/`、`backups/`、`telemetry/` など | **管理しない**（認証情報と状態） |
| `settings.local.json` | 管理しない |

`settings.json` は Claude Code 自身が書き換える（`/config`、`/model` など）。また、ホストごとに違う値（hooks のパス、model）と秘密情報（WSL の `env.ANTHROPIC_AUTH_TOKEN`）が入る。そのため、シンボリックリンクにはせず、activation で **3 つのファイルを `jq` でマージした実ファイル**を書き出す。

1. `config/claude/settings.base.json`: 両ホスト共通（`tui`、`theme` など）
2. `config/claude/settings.darwin.json` / `settings.linux.json`: ホストごとの値（`model`、herdr の hook など）
3. `~/.config/claude-code/secrets.json`: **リポジトリの外**に置き、パーミッションは 600。`env.ANTHROPIC_BASE_URL` と `env.ANTHROPIC_AUTH_TOKEN` など

- `jq -s '.[0] * .[1] * .[2]'` のように後のファイルが優先される形でマージする。`secrets.json` が未作成の環境では `{}` として扱い、初回ブートストラップで失敗しないようにする。
- 生成される `~/.claude/settings.json` には秘密情報がそのまま入るため、`umask 077` で一時ファイルへ書き出して `chmod 600` のうえで置き換える。
- `jq` の `*` はオブジェクトを再帰マージするが**配列は結合せず上書きする**ため、`base` と OS 別ファイルの両方に同じキーの配列（`hooks` や `permissions.allow` など）を持たせないよう注意する。
- Claude Code が `settings.json` を書き換えると次の switch で上書きされるので、`scripts/drift` で生成結果と実ファイルの差分を表示し、残したい変更は 1 か 2 に書き戻す。
- hooks のコマンドは `$HOME/.claude/hooks/...` のようにホームディレクトリに依存しない書き方にする。
- plugins（マーケットプレイスから入れたもの）は当面管理しない。必要になったら一覧を書いて、activation で入れる方式を検討する。

### 秘密情報

- 今はリポジトリに入れない（`gh/hosts.yml`、`.claude.json`、`~/.claude/.credentials.json`、Claude Code の `secrets.json`、`~/.config/cloudflare`、`.supabase` など）。
- `programs.gh` は `config.yml` だけを生成し、`hosts.yml`（認証情報）には触れない。なお `config.yml` は Nix ストアへの読み取り専用リンクになるため、`gh config set` や `gh auth login` での `git_protocol` 書き込みは不可となり、設定は `home-manager` 側で管理する。
- git の credential helper は `gh auth git-credential` を使う（WSL で今 `mise x -- gh` としている部分は、Nix の `gh` を直接使う形に変える）。

## 実装で決めたこと・設計から変えたこと（2026-12-02）

| 項目 | 内容 |
|---|---|
| Claude Code のリンク単位 | ディレクトリ単位ではなくエントリ単位にした。Mac の `~/.claude/skills/synced` は Anthropic が同期しており、ディレクトリごとリンクすると壊れるため。今あるものはすべてツールが生成したもので、リポジトリに入れたものは無い |
| uv tool / npm -g の一覧 | 共通の `uv-tools.txt` に加えて OS 別の `uv-tools.darwin.txt` / `uv-tools.linux.txt` を使えるようにした（browser-use は Mac だけ） |
| 公式インストーラー | `my.installers` オプション（`bins` / `check` / `install`）にした。drift は `bins` を使って直置きのバイナリを判定する。ツール側が入れるもの（t3, herdr）は `install = null` で確認だけ |
| mise のランタイム | ホストごとに `programs.mise.globalConfig.tools` を書く（Mac: node latest / python latest、WSL: node lts / herdr）。プロジェクトの `mise.toml`（wol-controller の node 22 など）は drift で参考表示のみ |
| CLI の置き場所 | 片方のホストにしか無かったものは、そのホストのモジュールに置いた（例: ffmpeg や go は Mac、deno や supabase は WSL）。両方で使うようになったら `home/common/packages.nix` へ移す |
| WSL の tmux / sqlite3 | tmux は `ubuntu-wsl` メタパッケージの依存なので apt にも残る（自動インストール扱い）。PATH は Nix 版が先。sqlite3 と zip は apt から外した |
| WSL のシェル初期化 | Nix（`nix-daemon.sh`）、mise の shims（非対話時）、swiftly の `env.sh` は `.zshenv` で読む。`.profile` も同じものを POSIX sh で読める形で持つ |
| Mac の Tailscale | formula 版のデーモンは未ログインで使われていなかったので、`tailscaled uninstall-system-daemon` で外した |
| Homebrew の mas | `masApps` があっても `mas` コマンドは残らない（brew bundle が内部で扱う）。drift は App Store アプリを `Contents/_MASReceipt` で判定する |
| 旧リポジトリ | Mac_dotfiles と WSL_dotfiles は GitHub でアーカイブ済み。Mac_dotfiles のローカルの最終状態は `mac-local-final` ブランチに残した |

## 未決事項

なし（Q1〜Q5 は D13〜D17 として決定済み）。実装のときに確認する細かい点は `docs/inventory.md` に「要確認」として書いてある。
