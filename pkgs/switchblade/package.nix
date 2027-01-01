{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  cairo,
  curl,
  fontconfig,
  freetype,
  harfbuzz,
  libnotify,
  libpng,
  libxcb,
  libxkbcommon,
  vulkan-loader,
  wayland,
  wl-clipboard,
  xdg-utils,
}:

let
  version = "0.1.37";
  binary = fetchurl {
    url = "https://github.com/anomalyco/switchblade/releases/download/v${version}/switchblade-${version}-linux-x64";
    hash = "sha256-ZSlE1ZZMli4iHuWFQoeSdjud0kUKCibGRXH2DKCI5bk=";
  };
in
stdenv.mkDerivation {
  pname = "switchblade";
  inherit version;

  # Source is only used for the desktop entry, icon and license files.
  src = fetchFromGitHub {
    owner = "anomalyco";
    repo = "switchblade";
    tag = "v${version}";
    hash = "sha256-PDYDjD5wJrHap6g0cogSckK3/Ns0x/OPxIblgk0vC6w=";
  };

  dontUnpack = true;
  strictDeps = true;

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    cairo
    fontconfig
    freetype
    harfbuzz
    libpng
    libxcb
    libxkbcommon
    wayland
    (lib.getLib stdenv.cc.cc)
  ];

  # Loaded at runtime with dlopen by the statically linked wgpu-native.
  runtimeDependencies = [ vulkan-loader ];

  installPhase = ''
    runHook preInstall

    install -Dm755 ${binary} $out/libexec/switchblade/switchblade

    makeWrapper $out/libexec/switchblade/switchblade $out/bin/switchblade \
      --argv0 switchblade \
      --prefix PATH : ${
        lib.makeBinPath [
          curl
          wl-clipboard
          libnotify
          xdg-utils
        ]
      }

    install -Dm644 $src/packaging/aur/switchblade.desktop \
      $out/share/applications/switchblade.desktop
    install -Dm644 $src/assets/AppIcon-1024.png \
      $out/share/icons/hicolor/1024x1024/apps/switchblade.png
    install -Dm644 $src/LICENSE $out/share/licenses/switchblade/LICENSE
    install -Dm644 $src/libs/bwasm/LICENSE $out/share/licenses/switchblade/LICENSE.bwasm

    runHook postInstall
  '';

  meta = {
    description = "Native launcher for apps, files, clipboard history and quick answers";
    homepage = "https://github.com/anomalyco/switchblade";
    changelog = "https://github.com/anomalyco/switchblade/releases/tag/v${version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "switchblade";
  };
}
