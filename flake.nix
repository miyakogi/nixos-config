{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    ai-memory = {
      url = "github:akitaonrails/ai-memory";
    };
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
    odango = {
      url = "github:frost-1256/odango";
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
      url = "github:frost-1256/sweet-ime/v2.3.2";
    };
    weazystroke = {
      url = "path:./flakes/weazystroke";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    glry = {
      url = "path:./flakes/glry";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    helix = {
      url = "github:helix-editor/helix";
    };
    helixnotes = {
      url = "github:miyakogi/helixnotes?ref=miyaco";
      inputs.nixpkgs.follows = "nixpkgs";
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
    # dsh source pinned to an upstream release tag so nixpkgs does not gate
    # updates. To bump: change the rev to the commit of the new
    # `dsh-v<version>` tag, run `nix flake lock --update-input dsh-src`,
    # then update version and the pnpmDeps hash in
    # pkgs/deepseek-harness/package.nix and check the patch there.
    dsh-src = {
      url = "github:deepseek-ai/deepseek-harness/22a53e17f6b4c38096bfa655da76c46f2f9887b3";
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
      meltypeFcitx5 = (
        meltypeOutputs.packages.${system}.fcitx5-meltype.override {
          meltype = meltypeOutputs.packages.${system}.meltype.overrideAttrs (old: {
            installPhase = old.installPhase + ''
              ln -s ${meltypeZenzai} $out/lib/meltype/zenzai
            '';
          });
        }
      );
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
