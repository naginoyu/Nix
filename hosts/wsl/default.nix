{ user, ... }:
{
  imports = [ ../../home/linux.nix ];

  home.username = user;
  home.homeDirectory = "/home/${user}";
}
