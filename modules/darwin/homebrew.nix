# Homebrew の中身はこのファイルだけに書く（AGENTS.md）。CLI は Nix で入れる。
{
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      cleanup = "uninstall"; # D9
    };

    taps = [ ];
    # Phase 3（シェルと dotfiles の移行）で削除する一時的なもの
    brews = [
      "chezmoi"
      "mise"
      "sheldon"
      "zoxide"
    ];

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
      "playcover-community"
      "raycast"
      "stats" # D10
      "t3-code"
      "tailscale-app" # D5
      "visual-studio-code"
      "vlc"
    ];

    masApps = {
      Amphetamine = 937984704;
      LINE = 539883307;
    };
  };
}
