# 言語ランタイムは mise で管理する（D4）。ツールの一覧はホストごとに
# home/darwin.nix / home/linux.nix の programs.mise.globalConfig.tools に書く。
{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs.mise = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
  };

  # 宣言したランタイムを入れる。ネットワークエラーでも switch は止めない
  home.activation.miseInstall = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ -z "''${DRY_RUN:-}" ]; then
      ${lib.getExe config.programs.mise.package} install --yes \
        || echo "warning: mise install に失敗しました（後で mise install を実行してください）" >&2
    fi
  '';
}
