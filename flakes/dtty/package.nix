{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  freetype,
  fontconfig,
  wayland,
  libxkbcommon,
  libX11,
  libXcursor,
  libXext,
  libXtst,
  libXi,
  libXrandr,
  libXfixes,
  libXScrnSaver,
  libdecor,
  libglvnd,
  vulkan-loader,
  udev,
  dbus,
  writeText,
}:

let
  version = "0.3.0";

  # Upstream ships a static binary (libghostty-vt and SDL3 linked in) that
  # only needs fontconfig and FreeType at runtime, so packaging the
  # prebuilt release is far simpler than the Zig + Go source build.
  targets = {
    x86_64-linux = {
      arch = "amd64";
      hash = "sha256-PvajRIYZEZ3eXTlCw3ieowknAEjGWDFtXA4ClZuThWE=";
    };
    aarch64-linux = {
      arch = "arm64";
      hash = "sha256-oInj++ZYFfngOuOyl87QnFP1MNXn7SvsK9TZH4ZnQmw=";
    };
  };

  target =
    targets.${stdenv.hostPlatform.system}
      or (throw "dtty: unsupported system ${stdenv.hostPlatform.system}");

  desktopFile = writeText "dtty.desktop" ''
    [Desktop Entry]
    Type=Application
    Name=dtty
    GenericName=Terminal
    Comment=Simple terminal emulator on libghostty-vt
    Exec=dtty
    Icon=utilities-terminal
    Terminal=false
    Categories=System;TerminalEmulator;
    Keywords=terminal;shell;pty;
  '';
in
stdenv.mkDerivation {
  pname = "dtty";
  inherit version;

  src = fetchurl {
    url = "https://github.com/Shougo/dtty/releases/download/v${version}/dtty-v${version}-linux-${target.arch}.tar.gz";
    hash = target.hash;
  };

  nativeBuildInputs = [ autoPatchelfHook ];

  # SDL3 is linked in statically and dlopens the Wayland/X11 client
  # libraries at runtime, so they must be present in the RPATH.
  buildInputs = [
    freetype
    fontconfig
    wayland
    libxkbcommon
    libX11
    libXcursor
    libXext
    libXtst
    libXi
    libXrandr
    libXfixes
    libXScrnSaver
    libdecor
    libglvnd
    vulkan-loader
    udev
    dbus.lib
  ];

  dontBuild = true;

  # SDL3 probes these at startup but does not need them (Steam integration
  # and the legacy GLES Common profile; dtty renders with OpenGL 3.3).
  autoPatchelfIgnoreMissingDeps = [
    "libsteam_api.so"
    "libGLES_CM.so.1"
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 dtty $out/bin/dtty
    install -Dm644 ${desktopFile} $out/share/applications/dtty.desktop
    runHook postInstall
  '';

  meta = {
    description = "Simple terminal emulator for Linux, written in Go on top of libghostty-vt";
    homepage = "https://github.com/Shougo/dtty";
    license = lib.licenses.mit;
    mainProgram = "dtty";
    platforms = builtins.attrNames targets;
  };
}
