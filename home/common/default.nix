{ config, lib, ... }:
{
  imports = [
    ./packages.nix
    ./shell.nix
    ./git.nix
    ./mise.nix
    ./lang-tools.nix
    ./installers.nix
    ./claude.nix
  ];

  options.my.dotfilesDir = lib.mkOption {
    type = lib.types.str;
    default = "${config.home.homeDirectory}/Developer/Nix";
    description = "このリポジトリの checkout。mkOutOfStoreSymlink のリンク先に使う";
  };

  config = {
    home.stateVersion = "25.11";
    programs.home-manager.enable = true;

    # アプリが書き換える設定は、リポジトリ内の実体へリンクする
    xdg.configFile."herdr/config.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${config.my.dotfilesDir}/config/herdr/config.toml";
  };
}
