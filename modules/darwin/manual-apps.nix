# cask も App Store も無く、手で入れるしかない GUI アプリの一覧。
# インストールはしない。scripts/drift が /Applications にあるかを確認する。
{ lib, ... }:
{
  options.my.manualApps = lib.mkOption {
    type = lib.types.listOf (
      lib.types.submodule {
        options = {
          path = lib.mkOption {
            type = lib.types.str;
            description = "/Applications からの相対パス";
          };
          source = lib.mkOption {
            type = lib.types.str;
            description = "入手先";
          };
        };
      }
    );
    default = [ ];
  };

  config.my.manualApps = [
    {
      path = "DaVinci Resolve";
      source = "https://www.blackmagicdesign.com/products/davinciresolve（DaVinci Resolve のフォルダごと）";
    }
    {
      path = "Blackmagic RAW";
      source = "https://www.blackmagicdesign.com/products/blackmagicraw";
    }
    {
      path = "Blackmagic Proxy Generator.app";
      source = "DaVinci Resolve のインストーラーに同梱";
    }
    {
      path = "Adobe Illustrator 2026";
      source = "Adobe Creative Cloud から";
    }
    {
      path = "DiXiM Play U.app";
      source = "https://www.digion.com/dixim-play/";
    }
    {
      path = "DiXiM Play U-1.app";
      source = "https://www.digion.com/dixim-play/";
    }
    {
      path = "Muse.app";
      source = "Meta（com.meta.endo）。cask の muse は別アプリ";
    }
    {
      path = "Sideloadly.app";
      source = "https://sideloadly.io/";
    }
    {
      path = "pydtcpip-GUI.app";
      source = "手動ビルド / 配布元から";
    }
  ];
}
