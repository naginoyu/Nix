# 自分で更新する公式インストーラーのツール。無ければ入れるだけで、更新はツールに任せる。
# OS 固有のものは home/darwin.nix / home/linux.nix で my.installers に追加する。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  installerType = lib.types.submodule {
    options = {
      bins = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        description = "~/.local/bin などに置かれるコマンド名（drift が直置きバイナリの判定に使う）";
      };
      check = lib.mkOption {
        type = lib.types.str;
        description = "このパスがあれば導入済みとみなす（$HOME を使える）";
      };
      install = lib.mkOption {
        type = lib.types.nullOr lib.types.lines;
        default = null;
        description = "導入コマンド。null ならツール側（アプリなど）が入れるので確認だけする";
      };
    };
  };
in
{
  options.my.installers = lib.mkOption {
    type = lib.types.attrsOf installerType;
    default = { };
  };

  config.my.installers = {
    claude = {
      bins = [ "claude" ];
      check = "$HOME/.local/bin/claude";
      install = "curl -fsSL https://claude.ai/install.sh | bash"; # D12
    };
    t3 = {
      bins = [ "t3" ];
      check = "$HOME/.local/bin/t3";
      install = null; # T3 Code（Mac は cask、WSL は SSH 接続時）が入れる
    };
    herdr = {
      bins = [
        "herdr-core"
        "hc"
      ];
      check = "$HOME/.local/bin/herdr-core";
      install = null; # herdr 自身（Mac はアプリ、WSL は mise の herdr）が入れる
    };
  };

  config.home.activation.installers = lib.hm.dag.entryAfter [ "uvTools" ] ''
    if [ -z "''${DRY_RUN:-}" ]; then
      export PATH="${
        lib.makeBinPath [
          pkgs.curl
          pkgs.git
          pkgs.gnutar
          pkgs.gzip
          pkgs.coreutils
          pkgs.bash
          pkgs.perl # shasum（Claude Code のインストーラーが macOS で使う）
        ]
      }:$PATH"
      ${lib.concatStrings (
        lib.mapAttrsToList (
          name: i:
          if i.install == null then
            ''
              [ -e "${i.check}" ] || echo "notice: ${name} が見つかりません（ツール側で導入されます）" >&2
            ''
          else
            ''
              if [ ! -e "${i.check}" ]; then
                echo "installing ${name}"
                ( set -e
                  ${i.install}
                ) || echo "warning: ${name} の導入に失敗しました" >&2
              fi
            ''
        ) config.my.installers
      )}
    fi
  '';
}
