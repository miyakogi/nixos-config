{
  description = "WeazyStroke - easystroke-style mouse/stylus gestures for Wayland";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    {
      self,
      nixpkgs,
    }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        weazystroke = pkgs.callPackage ./package.nix { };
        default = weazystroke;
      });

      overlays.default = final: _prev: {
        weazystroke = final.callPackage ./package.nix { };
      };

      # NixOS module: device permissions, uinput, and the autostart user service.
      nixosModules.weazystroke =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.programs.weazystroke;

          args =
            lib.optionals cfg.overlay [ "--overlay" ]
            ++ lib.optionals cfg.tray [ "--tray" ]
            ++ lib.optionals cfg.grab [ "--grab" ]
            ++ lib.optionals (cfg.screen != null) [
              "--screen"
              cfg.screen
            ];
        in
        {
          options.programs.weazystroke = {
            enable = lib.mkEnableOption "the WeazyStroke gesture daemon";

            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.weazystroke;
              defaultText = lib.literalMD "`self.packages.\${system}.weazystroke`";
              description = "The WeazyStroke package to use.";
            };

            users = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
              example = [ "miyaco" ];
              description = ''
                Users granted access to `/dev/input/event*` and `/dev/uinput`
                (added to the `input` and `uinput` groups). Re-login is required
                for group changes to take effect.
              '';
            };

            overlay = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = ''
                Draw the live stroke trail. Requires `wlr-layer-shell`, and only
                ever covers one output, so disable it on multi-monitor setups.
              '';
            };

            tray = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Show the tray icon (needs a StatusNotifierItem host such as waybar).";
            };

            grab = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = ''
                Grab mice with `EVIOCGRAB` so the trigger button is suppressed for
                gestures and replayed only for plain clicks. The pointer then goes
                through a virtual device named `easystroke-wayland virtual input`,
                so per-device compositor settings (e.g. Hyprland `device` blocks)
                must be duplicated for that name.
              '';
            };

            screen = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              example = "2560x1440";
              description = ''
                `WxH` of the output used as the pointer-tracking coordinate space.
                Set this to the real resolution when the trail overlay is enabled.
              '';
            };
          };

          config = lib.mkIf cfg.enable {
            environment.systemPackages = [ cfg.package ];

            # Kernel module, `uinput` group, and the /dev/uinput udev rule.
            hardware.uinput.enable = true;

            # libinput opens event devices with O_RDWR (see libinput's
            # src/evdev.c), so the `input` group needs write access too. The
            # MODE="0640" rule shipped by upstream is not enough: libinput logs
            # the resulting EACCES to a no-op handler and silently sees no
            # devices at all.
            services.udev.extraRules = ''
              KERNEL=="event*", SUBSYSTEM=="input", GROUP="input", MODE="0660"
            '';

            users.users = lib.genAttrs cfg.users (_: {
              extraGroups = [
                "input"
                "uinput"
              ];
            });

            systemd.user.services.weazystroke = {
              description = "WeazyStroke gesture daemon";
              wantedBy = [ "graphical-session.target" ];
              partOf = [ "graphical-session.target" ];
              after = [ "graphical-session.target" ];
              serviceConfig = {
                Type = "simple";
                ExecStart = "${lib.getExe' cfg.package "eswl-daemon"} ${lib.escapeShellArgs args}";
                Restart = "on-failure";
                RestartSec = 2;
              };
            };
          };
        };

      nixosModules.default = self.nixosModules.weazystroke;
    };
}
