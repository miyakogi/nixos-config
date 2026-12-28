{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Rust 1.100 in nixos-unstable breaks taskwarrior3 3.6.0's cxxbridge install;
    # pin the package to the last nixpkgs revision that builds/caches it.
    nixpkgs-taskwarrior.url = "github:NixOS/nixpkgs/0e38b80e89954d74990f056730ca713b6d95cdd6";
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
    # nix-hazkey = {
    #   url = "github:aster-void/nix-hazkey";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };
    # nix-mozkey = {
    #   url = "path:./flakes/nix-mozkey";
    # };
    meltype = {
      url = "github:meltype/Meltype/v1.9.0-rc.2";
    };
    sweet-ime = {
      url = "github:frost-1256/sweet-ime/v2.4.0";
    };
    weazystroke = {
      url = "path:./flakes/weazystroke";
    };
    glry = {
      url = "path:./flakes/glry";
    };
    helix = {
      url = "github:helix-editor/helix";
    };
    helixnotes = {
      url = "github:miyakogi/helixnotes?ref=miyaco";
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
      url = "github:niri-wm/niri/d6754e6ceac9fcbb19c7fd573799d457400b2a3e";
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
                  inherit inputs;
                };

                users.miyaco = {
                  imports = [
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
