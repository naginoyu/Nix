{
  config,
  pkgs,
  user,
  ...
}:
{
  imports = [ ./common ];

  home.username = user;
  home.homeDirectory = "/Users/${user}";

  home.packages = with pkgs; [
    _7zz # sevenzip
    cargo
    ccusage
    ffmpeg
    go
    imagemagick
    poppler-utils
    resvg
    rustc
    wimlib
  ];

  programs.mise.globalConfig.tools = {
    node = "latest";
    python = "latest";
  };

  programs.zsh.profileExtra = ''
    # Homebrew（cask のコマンドと brew 本体）。Nix のパスを隠さないよう後ろに回す
    if [ -x /opt/homebrew/bin/brew ]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
      path=(''${path:#/opt/homebrew/*})
      path=(/etc/profiles/per-user/$USER/bin /run/current-system/sw/bin /nix/var/nix/profiles/default/bin $path /opt/homebrew/bin /opt/homebrew/sbin)
      typeset -U path
    fi
    # Obsidian CLI
    path+=(/Applications/Obsidian.app/Contents/MacOS)
  '';

  my.installers.herdr = {
    bins = [
      "herdr-core"
      "hc"
    ];
    check = "$HOME/.local/bin/herdr-core";
    install = null; # herdr 自身のインストーラー / アップデーターが入れる
  };

  # Karabiner は設定ファイルを置き換えて保存するので、ディレクトリごとリンクする
  xdg.configFile."karabiner".source =
    config.lib.file.mkOutOfStoreSymlink "${config.my.dotfilesDir}/config/karabiner";
}
