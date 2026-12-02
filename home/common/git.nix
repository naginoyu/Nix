{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Kazuki Kazama"; # D13
        email = "side.of.the.apple@gmail.com";
      };
      init.defaultBranch = "main";
      pull.rebase = false;
    };
    ignores = [ "**/.claude/settings.local.json" ];
  };

  # config.yml は読み取り専用になる。hosts.yml（認証情報）には触れない
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
    settings = {
      git_protocol = "https";
      prompt = "enabled";
      aliases.co = "pr checkout";
    };
  };
}
