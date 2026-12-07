# AGENTS.md

NixOS + home-manager flake for the single host `nixos-desktop` (x86_64-linux). No CI, no tests — evaluation and building are the only verification. Anything under `home/` also follows `home/AGENTS.md`.

## Apply and verify

- `just build` — build the system without activating it → `nixos-rebuild build --impure --flake .#nixos-desktop`
- `just switch` — build and activate → `sudo nixos-rebuild switch --impure --flake .#nixos-desktop`
- Only `switch` needs root; `build` and `nix flake update` run unprivileged so that what they write (`result`, `flake.lock`) stays owned by `miyaco`
- `--impure` is required: `configuration.nix` imports `~/.config/nixos-local/local.nix` by absolute path and `throw`s when the file is missing
- Never run `just update` / `nix flake update` unless explicitly asked

## Layout

- Root Nix files are the system side: `flake.nix` (inputs, `nixosConfigurations.nixos-desktop`, `formatter`), `configuration.nix`, `hardware-configuration.nix` (installer-generated), `justfile`
- `home/` is the home-manager tree for user `miyaco`, imported by `flake.nix` as the `users.miyaco` home-manager module; it has its own `AGENTS.md`

## System-side gotchas

- `nixos-hardware` modules are imported for the Intel CPU, the AMD and Intel GPUs, and common PC SSDs. `hardware-configuration.nix` is machine-generated — touch it only for disk layout changes; regenerating it with `nixos-generate-config` drops the nixfmt formatting
- home-manager runs as a NixOS module with `useGlobalPkgs` and `useUserPackages`, so the flake exposes no `homeConfigurations`
- Unfree packages are allowlisted by name in `configuration.nix` (`nixpkgs.config.allowUnfreePredicate`), not with `allowUnfree = true` — add a name there to install another unfree package. home-manager shares this `pkgs` through `useGlobalPkgs`, so the same list covers `home/`
- `meltypeSrc` applies the patches in `home/patches/` to the `nix-meltype` input, and the module and packages are imported from that patched tree; keep the patches when updating that input
- `meltypeFcitx5` applies `home/patches/meltype-ignore-terminal-trait.patch` to the Meltype source so that terminals are not forced into code mode (the fcitx5 Wayland frontend passes no program name, so app rules cannot opt out). Meltype 1.8.0 added a General app profile for terminals, but it still keys off the program name, so the patch stays; drop it when upstream lets that case be configured without one
- `meltypeFcitx5` in `flake.nix` rebuilds the meltype package so that `lib/meltype/zenzai` holds a llama-server (the Vulkan build of `pkgs.llama-cpp`) and the zenz GGUF from `nix-hazkey`; Meltype only runs Zenzai when it finds them there, and nix-meltype installs neither. Keep this wiring when bumping `nix-meltype` or `nix-hazkey`

## Formatting

- `just fmt` formats every tracked Nix file with nixfmt (the flake `formatter`); pass explicit paths to `nix fmt` to format individual files
- Every tracked Nix file, including `configuration.nix` and the installer-generated `hardware-configuration.nix`, is nixfmt-formatted; `just fmt-check` must pass

## Commits

- `[area] lowercase imperative` in English, e.g. `[scx] add lavd` or `[system] move private values to local file`. `area` names the area of the system (a feature such as `kernel`, `scx`, `network`, an app directory under `home/`, or a real example like `[git] drop .jj from gitignore`)
- Ask before committing
- Global preferences (language, commit approval, dependency updates, secrets) live in `home/agents/AGENTS.md`, deployed to `~/.agents/AGENTS.md`, `~/.claude/CLAUDE.md`, and `~/.codex/AGENTS.md`; opencode and pi get them via `programs.opencode.context` and `programs.pi-coding-agent.context`, and dsh reads `~/.agents/AGENTS.md` natively — do not duplicate them here

## Secrets

- `~/.config/nixos-local/local.nix` holds `nextdnsProfileId`, `backupHost`, and `tailscaleIp`. Never copy those values into the repository
