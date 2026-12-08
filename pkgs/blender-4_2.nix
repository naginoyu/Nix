# Blender 4.2 LTS（Intel Mac 用の公式ビルド）。
# 更新するときは download.blender.org/release/Blender4.2/ の blender-<version>.sha256 を確認して
# version と sha256 を書き換える。
{
  lib,
  stdenvNoCC,
  fetchurl,
  undmg,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "blender-lts";
  version = "4.2.23";

  src = fetchurl {
    url = "https://download.blender.org/release/Blender4.2/blender-${finalAttrs.version}-macos-x64.dmg";
    sha256 = "c85e18c5d4bd5fe94a43414409ebe4bbc0139ad67a14b2db584b0fcbd67b77b6";
  };

  nativeBuildInputs = [ undmg ];
  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications"
    cp -R Blender.app "$out/Applications/"
    runHook postInstall
  '';

  # strip などでバイナリを書き換えると、公式のコード署名が壊れる
  dontFixup = true;

  meta = {
    description = "Blender 4.2 LTS";
    homepage = "https://www.blender.org/";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
