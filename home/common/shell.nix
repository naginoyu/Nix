{ config, pkgs, ... }:
{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    defaultKeymap = "emacs";

    history = {
      path = "${config.home.homeDirectory}/.zsh_history";
      size = 10000;
      save = 10000;
      ignoreDups = true; # 重複コマンドを履歴に保存しない
      ignoreSpace = true; # スペースで始まるコマンドを履歴に保存しない
      share = true; # 複数ターミナル間で履歴を共有
      append = true;
    };

    shellAliases = {
      ll = "ls -la";
      la = "ls -a";
      ".." = "cd ..";
      "..." = "cd ../..";
    };

    initContent = ''
      setopt AUTO_CD   # ディレクトリ名だけで cd
      setopt CORRECT   # コマンドのスペルミス修正を提案
      setopt NO_BEEP

      zstyle ':completion:*' menu select                   # 補完候補をメニュー選択
      zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'  # 大文字小文字を区別しない

      bindkey '^[[A' history-search-backward  # 上矢印で履歴検索
      bindkey '^[[B' history-search-forward   # 下矢印で履歴検索
    '';
  };

  home.packages = [ pkgs.zsh-completions ];

  programs.zoxide.enable = true;

  # 公式インストーラーや uv tool が入れるコマンド（claude, t3, uv tool など）
  home.sessionPath = [ "$HOME/.local/bin" ];
}
