# Build and switch flakes
default: switch

# Build the system without activating it, then show package changes
build:
	#!/usr/bin/env bash
	set -euo pipefail
	nixos-rebuild build --impure --flake .#nixos-desktop --log-format internal-json 2>&1 | nom --json
	nvd diff /run/current-system result

# Show package changes between the running system and the last build
diff:
	nvd diff /run/current-system result

# Switch flakes
switch:
	sudo nixos-rebuild switch --impure --flake .#nixos-desktop

# Format every tracked Nix file
fmt:
	nix fmt $(git ls-files '*.nix')

# Check that every tracked Nix file is formatted
fmt-check:
	nix fmt -- --check $(git ls-files '*.nix')

update:
	nix flake update
