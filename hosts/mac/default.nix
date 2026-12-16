{
  self,
  lib,
  pkgs,
  user,
  ...
}:
{
  imports = [
    ../../modules/darwin/nix.nix
    ../../modules/darwin/homebrew.nix
    ../../modules/darwin/defaults.nix
    ../../modules/darwin/manual-apps.nix
    ../../modules/darwin/auto-upgrade.nix
  ];

  # /Applications/Nix Apps に入る（iina は CLI の bin/iina も含む）
  environment.systemPackages = [
    pkgs.iina
  ]
  # Intel Mac の Blender 4.2 LTS。Apple Silicon は homebrew.nix の cask
  ++ lib.optionals pkgs.stdenv.hostPlatform.isx86_64 [
    (pkgs.callPackage ../../pkgs/blender-4_2.nix { })
  ];

  my.autoUpgrade.enable = true;

  system.primaryUser = user;
  users.users.${user}.home = "/Users/${user}";

  # /etc/zshrc などに Nix の環境変数を入れる
  programs.zsh.enable = true;

  system.configurationRevision = self.rev or self.dirtyRev or null;
  system.stateVersion = 6;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "before-nix";
    extraSpecialArgs = { inherit user; };
    users.${user} = import ../../home/darwin.nix;
  };
}
