{ pkgs, ... }:
let
  nixDaemonSh = "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh";
in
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

  programs.git.settings.core.autocrlf = "input";

  programs.mise.globalConfig.tools = {
    node = "lts";
    herdr = "latest";
  };

  # bash は最小限（ログインシェルは zsh、D8）。~/.profile は POSIX sh で読めること（AGENTS.md）
  programs.bash = {
    enable = true;
    profileExtra = ''
      # Nix（マルチユーザー）
      if [ -e ${nixDaemonSh} ]; then . ${nixDaemonSh}; fi
      # sh からも mise のランタイムを使えるように shims を通す（mise activate は POSIX sh 非対応）
      PATH="$HOME/.local/share/mise/shims:$PATH"
      export PATH
      # swiftly の env.sh は bash 専用の構文を使うので、sh では読まない
      if [ -n "''${BASH_VERSION:-}" ] || [ -n "''${ZSH_VERSION:-}" ]; then
        if [ -f "$HOME/.local/share/swiftly/env.sh" ]; then . "$HOME/.local/share/swiftly/env.sh"; fi
      fi
    '';
  };

  programs.zsh = {
    envExtra = ''
      if [ -e ${nixDaemonSh} ]; then . ${nixDaemonSh}; fi
      # 非対話（ssh のコマンド実行など）でも mise のランタイムを使えるようにする
      [[ -o interactive ]] || path=("$HOME/.local/share/mise/shims" $path)
      # Swift（swiftly）。非対話のシェルでも使えるよう .zshenv で読む
      if [ -f "$HOME/.local/share/swiftly/env.sh" ]; then . "$HOME/.local/share/swiftly/env.sh"; fi
    '';
  };

  my.installers = {
    agmsg = {
      bins = [ "agmsg" ];
      check = "$HOME/.local/bin/agmsg";
      install = ''
        [ -d "$HOME/src/agmsg" ] || git clone https://github.com/fujibee/agmsg.git "$HOME/src/agmsg"
        cd "$HOME/src/agmsg" && ./install.sh --cmd agmsg
      '';
    };
    swiftly = {
      bins = [ ];
      check = "$HOME/.local/share/swiftly/bin/swiftly";
      install = ''
        cd "$(mktemp -d)"
        curl -fsSLO "https://download.swift.org/swiftly/linux/swiftly-$(uname -m).tar.gz"
        tar zxf "swiftly-$(uname -m).tar.gz"
        ./swiftly init --assume-yes --no-modify-profile --quiet-shell-followup
      '';
    };
    xtool = {
      bins = [ "xtool" ];
      check = "$HOME/.local/bin/xtool";
      install = ''
        mkdir -p "$HOME/.local/bin"
        curl -fL -o "$HOME/.local/bin/xtool" https://github.com/xtool-org/xtool/releases/latest/download/xtool-x86_64.AppImage
        chmod +x "$HOME/.local/bin/xtool"
      '';
    };
  };
}
