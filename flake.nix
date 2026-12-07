{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak = {
      url = "github:gmodena/nix-flatpak";
    };
    nix-hazkey = {
      url = "github:aster-void/nix-hazkey";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-mozkey = {
      url = "path:./flakes/nix-mozkey";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-meltype = {
      url = "github:aster-void/nix-meltype";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.meltype-src.url = "github:yksr-melt/Meltype/v1.8.0";
    };
    sweet-ime = {
      url = "github:frost-1256/sweet-ime/v1.6.1";
    };
    weazystroke = {
      url = "path:./flakes/weazystroke";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    helix = {
      url = "github:helix-editor/helix";
    };
    waybar = {
      url = "github:Alexays/Waybar";
    };
    shaders = {
      url = "github:miyakogi/Anime4K-mpv-glsl";
      flake = false;
    };
    # niri source pinned to a commit on the official main branch, so that
    # `nix flake update` does not bump it (and invalidate the vendor hash in
    # configuration.nix). To bump: change the rev here, run
    # `nix flake lock --update-input niri-src`, then fix the vendor hash there.
    niri-src = {
      url = "github:niri-wm/niri/af0f7f382300633a8fe672a8306c4c9215f3a5b0";
      flake = false;
    };
  };

  outputs =
    { nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
      };

      meltypeSrc = pkgs.applyPatches {
        name = "nix-meltype-patcked";
        src = inputs.nix-meltype.outPath;
        patches = [
          ./home/patches/nix-meltype-session-vars.patch
          # Meltype 1.7.0 moved the NativeAOT project from src/Meltype.Mac.Native to
          # src/Meltype.Core.CApi; nix-meltype still points at the old path.
          ./home/patches/nix-meltype-native-project-path.patch
          # Meltype 1.8.0 moved <Version> from src/Meltype.Core/Meltype.Core.csproj
          # to src/Directory.Build.props; nix-meltype only reads the csproj.
          ./home/patches/nix-meltype-version-props.patch
          # Meltype 1.8.0 targets net11.0 and names the NativeAOT shared library
          # libMeltypeNative.so; nix-meltype pins the .NET 10 SDK and installs
          # MeltypeNative.so.
          ./home/patches/nix-meltype-dotnet-11.patch
        ];
      };
      # Import the patched flake so that the module and the packages it installs
      # (meltype, fcitx5-meltype) all come from the patched tree. The outputs
      # function does not use `self`, so an empty set is enough.
      meltypeOutputs = (import "${meltypeSrc}/flake.nix").outputs {
        self = { };
        nixpkgs = inputs.nixpkgs;
        meltype-src = inputs.nix-meltype.inputs.meltype-src;
      };
      meltypeModule = meltypeOutputs.homeModules.default;

      # Meltype reads Zenzai (a llama-server binary and a zenz GGUF) from
      # MELTYPE_DIR/zenzai.  nix-meltype installs neither even though upstream
      # ships both in its deb/rpm, so build the directory here and add it to the
      # package.  The llama-server is a Vulkan build; meltype passes -ngl 0 and
      # stays on the CPU until ZenzaiDevice is set.  The model comes from
      # nix-hazkey so that both IMEs share one copy of the same zenz version.
      meltypeZenzai = pkgs.linkFarm "meltype-zenzai" [
        {
          name = "llama-server";
          path = "${pkgs.llama-cpp.override { vulkanSupport = true; }}/bin/llama-server";
        }
        {
          name = "zenzai.gguf";
          path = "${inputs.nix-hazkey.packages.${system}.zenzai_v3_2-small}/share/zenzai/zenzai.gguf";
        }
      ];
      # The fcitx5 addon compiles MELTYPE_DIR in, so it has to use this meltype.
      # The patch stops Meltype from treating a terminal as "code" (English
      # only, Japanese in comments and strings).  Meltype 1.8.0 added a General
      # app profile for terminals, but it keys off the program name, which the
      # fcitx5 Wayland frontend does not pass; drop the patch once upstream
      # lets that case be configured without one.
      meltypeFcitx5 =
        (meltypeOutputs.packages.${system}.fcitx5-meltype.override {
          meltype = meltypeOutputs.packages.${system}.meltype.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [ ./home/patches/meltype-ignore-terminal-trait.patch ];
            installPhase = old.installPhase + ''
              ln -s ${meltypeZenzai} $out/lib/meltype/zenzai
            '';
          });
        }).overrideAttrs
          (_old: {
            # testterminal asserts that a terminal is put in code mode, which
            # the patch deliberately removes.  Keep the other tests.
            checkPhase = ''
              runHook preCheck
              ctest --output-on-failure -E '^testterminal$'
              runHook postCheck
            '';
          });
    in
    {
      formatter.x86_64-linux = pkgs.nixfmt;

      nixosConfigurations = {
        nixos-desktop = inputs.nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = {
            inherit inputs;
          };
          modules = [
            ./configuration.nix
            inputs.home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                extraSpecialArgs = {
                  inherit inputs meltypeFcitx5;
                };

                users.miyaco = {
                  imports = [
                    meltypeModule
                    ./home/home.nix
                  ];
                };
              };
            }
          ];
        };
      };
    };
}
