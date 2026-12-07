# Homebrew の中身はこのファイルだけに書く（AGENTS.md）。CLI は Nix で入れる。
{ lib, pkgs, ... }:
{
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      cleanup = "uninstall"; # D9
    };

    taps = [ ];
    brews = [ ];

    casks = [
      "adobe-creative-cloud"
      "antigravity"
      "antigravity-cli" # agy。cask が自動更新を管理する
      "azookey"
      "claude"
      "discord"
      "ghostty"
      "google-chrome"
      "karabiner-elements"
      "notion"
      "notion-cli"
      "obsidian"
      "parsec"
      "raycast"
      "t3-code"
      "tailscale-app" # D5
      "visual-studio-code"
      "vlc"
    ]
    # Intel Mac の Blender は 4.2 LTS を手で入れる（manual-apps.nix）。
    # 4.3 以降は Cycles の Metal GPU レンダリングが Apple Silicon 専用になった。
    ++ lib.optionals pkgs.stdenv.hostPlatform.isAarch64 [ "blender" ];

    masApps = {
      Amphetamine = 937984704;
      LINE = 539883307;
    };
  };
}
