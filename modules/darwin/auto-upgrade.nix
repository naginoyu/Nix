# リポジトリの main を定期的に取り込み、darwin-rebuild switch する launchd デーモン（root）。
# git は repo の所有ユーザー（primaryUser）として実行し、root で .git を汚さない。
{
  config,
  lib,
  pkgs,
  user,
  ...
}:
let
  cfg = config.my.autoUpgrade;
  home = config.users.users.${user}.home;

  script = pkgs.writeShellScript "nix-auto-upgrade" ''
    set -u
    export PATH=${
      lib.makeBinPath [
        pkgs.git
        pkgs.coreutils
        pkgs.gnugrep
      ]
    }:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/usr/bin:/bin:/usr/sbin:/sbin
    repo=${lib.escapeShellArg cfg.repoPath}
    log=${lib.escapeShellArg cfg.logFile}
    lock=/var/run/nix-auto-upgrade.lock
    stamp=/var/db/nix-auto-upgrade.rev

    say() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*"; }
    as_user() { /usr/bin/sudo -H -u ${lib.escapeShellArg user} "$@"; }

    # ログが 1MB を超えたら 1 世代だけ残して切り詰める
    if [ -f "$log" ] && [ "$(stat -f %z "$log")" -gt 1048576 ]; then
      mv -f "$log" "$log.old"
      exec >>"$log" 2>&1
    fi

    # 多重起動防止（mkdir は原子的。PID が死んでいれば奪う）
    if ! mkdir "$lock" 2>/dev/null; then
      if kill -0 "$(cat "$lock/pid" 2>/dev/null)" 2>/dev/null; then
        say "別の実行が進行中のためスキップ"
        exit 0
      fi
      rm -rf "$lock"
      mkdir "$lock" || exit 0
    fi
    echo $$ > "$lock/pid"
    trap 'rm -rf "$lock"' EXIT

    say "開始"
    cd "$repo" || { say "$repo が無いためスキップ"; exit 0; }

    if ! as_user git fetch --quiet; then
      say "git fetch に失敗したためスキップ"
      exit 0
    fi

    if [ -n "$(as_user git status --porcelain)" ]; then
      say "作業ツリーが dirty のためスキップ"
      exit 0
    fi

    if ! as_user git pull --ff-only --quiet; then
      say "fast-forward できないためスキップ"
      exit 0
    fi

    rev=$(as_user git rev-parse HEAD)
    if [ "$(cat "$stamp" 2>/dev/null)" = "$rev" ]; then
      say "$rev は適用済みのためスキップ"
      exit 0
    fi

    say "darwin-rebuild switch ($rev)"
    if darwin-rebuild switch --flake "$repo" --no-update-lock-file; then
      echo "$rev" > "$stamp"
      say "成功"
    else
      say "失敗（現世代のまま）"
    fi
  '';
in
{
  options.my.autoUpgrade = {
    enable = lib.mkEnableOption "main の自動取り込みと darwin-rebuild switch";
    intervalMinutes = lib.mkOption {
      type = lib.types.ints.positive;
      default = 30;
      description = "実行間隔（分）";
    };
    repoPath = lib.mkOption {
      type = lib.types.str;
      default = "${home}/Developer/Nix";
      description = "flake のリポジトリ（primaryUser の所有）";
    };
    logFile = lib.mkOption {
      type = lib.types.str;
      default = "/var/log/nix-auto-upgrade.log";
    };
  };

  config = lib.mkIf cfg.enable {
    launchd.daemons.nix-auto-upgrade = {
      script = "exec ${script}";
      serviceConfig = {
        StartInterval = cfg.intervalMinutes * 60;
        RunAtLoad = false;
        ProcessType = "Background";
        StandardOutPath = cfg.logFile;
        StandardErrorPath = cfg.logFile;
      };
    };
  };
}
