{
  config,
  lib,
  osConfig,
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
    ffmpeg
    go
    imagemagick
    poppler-utils
    resvg
    rustc
    wimlib
  ];

  programs.mise.globalConfig = {
    tools = {
      node = "latest";
      python = "latest";
    };
    # Intel Mac は nixpkgs-26.05 固定で mise が古く、Sigstore の証明書更新により
    # Python の GitHub artifact attestations 検証が失敗するため無効にする
    settings = lib.mkIf (pkgs.stdenv.hostPlatform.system == "x86_64-darwin") {
      python.github_attestations = false;
    };
  };

  # Homebrew の場所は nix-darwin が CPU から決める（Apple Silicon: /opt/homebrew、Intel: /usr/local）
  programs.zsh.profileExtra =
    let
      brewPrefix = osConfig.homebrew.prefix;
    in
    ''
      # Homebrew（cask のコマンドと brew 本体）。Nix のパスを隠さないよう後ろに回す
      if [ -x ${brewPrefix}/bin/brew ]; then
        eval "$(${brewPrefix}/bin/brew shellenv)"
        path=(''${path:#${brewPrefix}/*})
        path=(/etc/profiles/per-user/$USER/bin /run/current-system/sw/bin /nix/var/nix/profiles/default/bin $path ${brewPrefix}/bin ${brewPrefix}/sbin)
        typeset -U path
      fi
      # Obsidian CLI
      path+=(/Applications/Obsidian.app/Contents/MacOS)
    '';

  # Karabiner は設定ファイルを置き換えて保存するので、ディレクトリごとリンクする
  xdg.configFile."karabiner".source =
    config.lib.file.mkOutOfStoreSymlink "${config.my.dotfilesDir}/config/karabiner";
}
