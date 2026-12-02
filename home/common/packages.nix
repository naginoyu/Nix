# Mac と WSL の両方で使う CLI。OS 固有のものは home/darwin.nix / home/linux.nix に書く。
{ pkgs, ... }:
{
  home.packages = with pkgs; [
    fd
    gh
    git
    jq
    ripgrep
    uv
  ];
}
