{
  lib,
  pkgs,
  user,
  ...
}:
{
  # Mac Pro は 5 分で画面だけを消し、本体はスリープさせない（SSH などを切らないため）。
  # ノートの Air には適用しない。
  power.sleep = lib.mkIf pkgs.stdenv.hostPlatform.isx86_64 {
    display = 5;
    computer = "never";
  };

  system.defaults = {
    finder = {
      AppleShowAllFiles = true;
      AppleShowAllExtensions = true;
      FXPreferredViewStyle = "Nlsv"; # リスト表示
      ShowStatusBar = true;
      ShowPathbar = true;
    };

    NSGlobalDomain = {
      AppleShowAllExtensions = true;
      "com.apple.swipescrolldirection" = false; # ナチュラルスクロールをオフ
    };

    dock = {
      autohide = false;
      tilesize = 48;
      show-recents = false;
      persistent-apps = [
        { app = "/Applications/Parsec.app"; }
        { app = "/Applications/LINE.app"; }
        { app = "/Applications/Discord.app"; }
        { app = "/System/Applications/Music.app"; }
        { app = "/Applications/Nix Apps/IINA.app"; }
        { app = "/Applications/Obsidian.app"; }
        { app = "/Applications/Google Chrome.app"; }
        { app = "/Applications/Ghostty.app"; }
        { app = "/Applications/Muse.app"; }
        { app = "/Applications/T3 Code (Beta).app"; }
        { app = "/Applications/Orca.app"; }
        { app = "/Applications/Claude.app"; }
        { app = "/Applications/Antigravity.app"; }
        { app = "/Applications/Visual Studio Code.app"; }
      ];
      persistent-others = [ "/Users/${user}/Downloads" ];
    };
  };
}
