{ self, user, ... }:
{
  imports = [
    ../../modules/darwin/nix.nix
    ../../modules/darwin/homebrew.nix
    ../../modules/darwin/defaults.nix
    ../../modules/darwin/manual-apps.nix
  ];

  nixpkgs.hostPlatform = "aarch64-darwin";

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
