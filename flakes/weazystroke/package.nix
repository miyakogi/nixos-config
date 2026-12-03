{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  libinput,
  libevdev,
  libxkbcommon,
  udev,
  gtk4,
  gtk4-layer-shell,
  libadwaita,
  glib,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "weazystroke";
  version = "0-unstable-2026-06-30";

  src = fetchFromGitHub {
    owner = "nine7nine";
    repo = "WeazyStroke";
    rev = "433cfb1d0f941c3669aaf8efdbce1169f422ceb9";
    hash = "sha256-fMmTGVaNxbztx7mB0/wmxLsVkLf83Xwen8ZbzqOfLzM=";
  };

  # Chords, not upstream: while a configured gate button is held, wheel detents
  # and button presses run named gesture actions and are withheld from the
  # compositor instead of scrolling/clicking. See chord_gate_button and
  # GestureEntry::button in src/gesture_config.h.
  patches = [ ./chord-actions.patch ];

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
  ];

  buildInputs = [
    libinput
    libevdev
    libxkbcommon
    udev
    gtk4
    gtk4-layer-shell
    libadwaita
    glib
  ];

  cmakeFlags = [
    "-DENABLE_ASAN=OFF"
    (lib.cmakeFeature "CMAKE_BUILD_TYPE" "Release")
  ];

  meta = {
    description = "Mouse and stylus gesture recognition for Wayland (easystroke, reimagined)";
    homepage = "https://github.com/nine7nine/WeazyStroke";
    license = lib.licenses.isc;
    platforms = lib.platforms.linux;
    mainProgram = "eswl-daemon";
  };
})
