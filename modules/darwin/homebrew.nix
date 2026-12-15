# Homebrew の中身はこのファイルだけに書く（AGENTS.md）。CLI は Nix で入れる。
{
  config,
  lib,
  pkgs,
  ...
}:
{
  # Tailscale は formula 版の tailscaled を root で常駐させる（D5）。
  # GUI 版は Tailscale SSH のサーバーになれない。
  launchd.daemons.tailscaled.serviceConfig = {
    ProgramArguments = [ "${config.homebrew.prefix}/opt/tailscale/bin/tailscaled" ];
    RunAtLoad = true;
    KeepAlive = true;
    StandardErrorPath = "/var/log/tailscaled.log";
  };

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      cleanup = "uninstall"; # D9
    };

    # 公式以外の tap。tap 全体は信頼せず、casks に完全名で書いたものだけを信頼する
    # （nix-darwin が cask ごとに trusted: true を付ける）。
    taps = [
      "saffsanity/sill"
      "stablyai/orca"
    ];
    brews = [
      # CLI だが例外的に Homebrew で入れる（D5）。デーモンは上の launchd.daemons で起動する
      "tailscale"
    ];

    casks = [
      "adobe-creative-cloud"
      "antigravity"
      "antigravity-cli" # agy。cask が自動更新を管理する
      "azookey"
      "claude"
      "codexbar"
      "discord"
      "ghostty"
      "google-chrome"
      "karabiner-elements"
      "notion"
      "notion-cli"
      "obsidian"
      "parsec"
      "raycast"
      "saffsanity/sill/sill" # Mac のウィンドウを iPhone / iPad に映して操作する
      "stablyai/orca/orca" # AI エージェント用 IDE。ただの orca は Plotly の別アプリ
      "stats"
      "t3-code"
      "visual-studio-code"
      "vlc"
    ]
    # Intel Mac の Blender は Nix の 4.2 LTS（pkgs/blender-4_2.nix）。
    # 4.3 以降は Cycles の Metal GPU レンダリングが Apple Silicon 専用になった。
    ++ lib.optionals pkgs.stdenv.hostPlatform.isAarch64 [ "blender" ];

    masApps = {
      Amphetamine = 937984704;
      LINE = 539883307;
    };
  };
}
