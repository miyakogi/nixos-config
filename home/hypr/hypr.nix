{ pkgs, ... }:
let
  # ScrollOverview: niri-like workspace overview plugin for the scrolling
  # layout. Built against nixpkgs' Hyprland (same source revision as the
  # running compositor); bump `rev`/`hash` together when updating.
  # `hyprland.dev` + the explicit include path are needed because nixpkgs
  # splits Hyprland's headers into the dev output under `include/hyprland`.
  scrolloverview = pkgs.hyprlandPlugins.mkHyprlandPlugin {
    pluginName = "scrolloverview";
    version = "3f8df166";
    hyprland = pkgs.hyprland;

    src = pkgs.fetchFromGitHub {
      owner = "yayuuu";
      repo = "hyprland-scroll-overview";
      rev = "3f8df16649dc13ddf6015003f05c6739704f69d0";
      hash = "sha256-qDglf+W130IiLabvhaz6R0acai5+Wcg3lkxKy26RDZ0=";
    };

    buildInputs = [
      pkgs.lua5_5
      pkgs.hyprland.dev
    ];

    enableParallelBuilding = true;
    dontUseCmakeConfigure = true;

    buildPhase = ''
      runHook preBuild
      export SCROLLOVERVIEW_BUILD_VERSION="3f8df166"
      make all EXTRA_FLAGS="-I${pkgs.hyprland.dev}/include"
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib"
      mv scrolloverview.so "$out/lib/libscrolloverview.so"
      runHook postInstall
    '';

    meta = {
      description = "Scrollable workspace overview plugin for Hyprland";
      homepage = "https://github.com/yayuuu/hyprland-scroll-overview";
      license = pkgs.lib.licenses.bsd3;
      platforms = pkgs.lib.platforms.linux;
    };
  };
in
{
  home.packages = with pkgs; [
    hyprpaper
    hypridle
    hyprlock
    hyprpicker
    hyprshutdown
    waycorner
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    systemd.enable = false;
    package = null;
    configType = "lua";
    plugins = [ scrolloverview ];
    # hyprland.lua stays the hand-written source in this repo; home-manager
    # only prepends the generated `hl.plugin.load(...)` line(s) for the
    # plugins above and writes the combined file to ~/.config/hypr/.
    extraConfig = builtins.readFile ./hyprland.lua;
  };

  services.hyprpolkitagent.enable = true;

  xdg.configFile."hypr/kanagawa-dragon.lua" = {
    source = ./kanagawa-dragon.lua;
  };
  xdg.configFile."hypr/hyprpaper.conf" = {
    source = ./hyprpaper.conf;
  };
  xdg.configFile."hypr/hypridle.conf" = {
    source = ./hypridle.conf;
  };
  xdg.configFile."hypr/hyprlock.conf" = {
    source = ./hyprlock.conf;
  };

  # Top-left hot corner on DP-1 opens the ScrollOverview overview on all
  # monitors. waycorner only enters the corner; the overview itself is
  # the plugin. timeout_ms = 0 fires as fast as waycorner polls (~5ms).
  xdg.configFile."waycorner/config.toml".text = ''
    [dp1]
    enter_command = [ "${pkgs.hyprland}/bin/hyprctl", "dispatch", "hl.plugin.scrolloverview.overview(\"open all\")" ]
    locations = ["top_left"]
    size = 20
    timeout_ms = 0

    [dp1.output]
    # DP-1 (VG28UQL1A); description is matched as a regex against the
    # output description reported by Hyprland.
    description = "VG28UQL1A"
  '';
}
