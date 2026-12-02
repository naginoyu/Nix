{ pkgs, ... }:
{
  imports = [ ./common ];

  targets.genericLinux.enable = true;

  home.packages = with pkgs; [
    deno
    gnupg
    sqlite
    supabase-cli
    tmux
    zip
  ];
}
