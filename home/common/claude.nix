# Claude Code の設定（D15）。
# - config/claude/{skills,commands,hooks} の中身を、エントリ単位で ~/.claude/<subdir>/ にリンクする
#   （ツールが自動生成するもの、例えば skills/synced はそのまま残る）
# - settings.json は base + OS 別 + リポジトリ外の secrets.json をマージした実ファイル（600）
{
  config,
  lib,
  pkgs,
  ...
}:
let
  os = if pkgs.stdenv.hostPlatform.isDarwin then "darwin" else "linux";
  repoClaude = ../../config/claude;
  liveClaude = "${config.my.dotfilesDir}/config/claude";
  link = config.lib.file.mkOutOfStoreSymlink;

  entries =
    subdir:
    lib.filterAttrs (name: _: name != ".keep") (
      if builtins.pathExists (repoClaude + "/${subdir}") then
        builtins.readDir (repoClaude + "/${subdir}")
      else
        { }
    );
  linksFor =
    subdir:
    lib.mapAttrs' (
      name: _:
      lib.nameValuePair ".claude/${subdir}/${name}" { source = link "${liveClaude}/${subdir}/${name}"; }
    ) (entries subdir);

  base = repoClaude + "/settings.base.json";
  osFile = repoClaude + "/settings.${os}.json";
in
{
  home.file = linksFor "skills" // linksFor "commands" // linksFor "hooks";

  home.activation.claudeSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ -z "''${DRY_RUN:-}" ]; then
      secrets="$HOME/.config/claude-code/secrets.json"
      [ -f "$secrets" ] || secrets=${pkgs.writeText "empty.json" "{}"}
      mkdir -p "$HOME/.claude"
      tmp="$(umask 077; mktemp "$HOME/.claude/.settings.json.XXXXXX")"
      if ${lib.getExe pkgs.jq} -s '.[0] * .[1] * .[2]' ${base} ${osFile} "$secrets" > "$tmp"; then
        chmod 600 "$tmp"
        mv -f "$tmp" "$HOME/.claude/settings.json"
      else
        rm -f "$tmp"
        echo "warning: ~/.claude/settings.json の生成に失敗しました" >&2
      fi
    fi
  '';
}
