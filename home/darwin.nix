{ pkgs, user, ... }:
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
}
