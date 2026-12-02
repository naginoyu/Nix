{ config, lib, ... }:
{
  imports = [
    ./packages.nix
  ];

  options.my.dotfilesDir = lib.mkOption {
    type = lib.types.str;
    default = "${config.home.homeDirectory}/Developer/Nix";
    description = "このリポジトリの checkout。mkOutOfStoreSymlink のリンク先に使う";
  };

  config = {
    home.stateVersion = "25.11";
    programs.home-manager.enable = true;
  };
}
