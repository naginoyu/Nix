# packages/uv-tools*.txt と npm-global*.txt に書いたものを、入っていなければ入れる。
# リストに無いものは消さない（scripts/drift で表示する）。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  os = if pkgs.stdenv.hostPlatform.isDarwin then "darwin" else "linux";
  isIntelDarwin = pkgs.stdenv.hostPlatform.system == "x86_64-darwin";
  readList =
    name:
    let
      path = ../../packages + "/${name}";
    in
    lib.optionals (builtins.pathExists path) (
      lib.filter (l: l != "" && !(lib.hasPrefix "#" l)) (
        map lib.trim (lib.splitString "\n" (builtins.readFile path))
      )
    );
  uvTools = readList "uv-tools.txt" ++ readList "uv-tools.${os}.txt";
  npmGlobals = readList "npm-global.txt" ++ readList "npm-global.${os}.txt";
  mise = lib.getExe config.programs.mise.package;
in
{
  home.activation.uvTools = lib.hm.dag.entryAfter [ "miseInstall" ] ''
    if [ -z "''${DRY_RUN:-}" ]; then
      export PATH="${
        lib.makeBinPath (
          [
            pkgs.uv
            pkgs.gawk
            pkgs.gnugrep
            pkgs.git
          ]
          ++ lib.optionals isIntelDarwin [
            pkgs.cargo
            pkgs.rustc
            pkgs.pkg-config
          ]
        )
      }:$PATH${lib.optionalString isIntelDarwin ":/usr/bin:/bin"}"
      ${lib.optionalString isIntelDarwin ''
        # Intel Mac は cryptography などの wheel が無くソースビルドになるため、OpenSSL を参照させる
        export PKG_CONFIG_PATH="${pkgs.openssl.dev}/lib/pkgconfig''${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
      ''}
      installed="$(uv tool list 2>/dev/null | awk '/^[^-]/ {print $1}')"
      for t in ${lib.escapeShellArgs uvTools}; do
        if ! printf '%s\n' "$installed" | grep -qxF "$t"; then
          echo "uv tool install $t"
          uv tool install "$t" || echo "warning: uv tool install $t に失敗しました" >&2
        fi
      done
    fi
  '';

  home.activation.npmGlobals = lib.hm.dag.entryAfter [ "miseInstall" ] ''
    if [ -z "''${DRY_RUN:-}" ] && [ ${toString (builtins.length npmGlobals)} -gt 0 ]; then
      for p in ${lib.escapeShellArgs npmGlobals}; do
        if ! ${mise} x node -- npm ls -g --depth=0 "$p" >/dev/null 2>&1; then
          echo "npm install -g $p"
          ${mise} x node -- npm install -g "$p" || echo "warning: npm install -g $p に失敗しました" >&2
        fi
      done
    fi
  '';
}
