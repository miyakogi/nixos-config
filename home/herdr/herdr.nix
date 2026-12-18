{ pkgs, ... }:
let
  # Herdr picks its terminal notification backend from TERM_PROGRAM and only
  # knows Ghostty, iTerm2, WezTerm and Kitty. Inside odango (TERM_PROGRAM=odango)
  # masquerade as Ghostty so it emits OSC 9 notifications, which odango already
  # shows on the desktop. Other terminals keep their own TERM_PROGRAM so herdr
  # uses its native backend, or none if the terminal lacks notification support.
  herdr =
    (pkgs.symlinkJoin {
      name = "herdr";
      paths = [ pkgs.herdr ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        rm "$out/bin/herdr"
        makeWrapper ${pkgs.herdr}/bin/herdr "$out/bin/herdr" \
          --run 'if [ "''${TERM_PROGRAM:-}" = odango ]; then export TERM_PROGRAM=ghostty; fi'
      '';
    }).overrideAttrs
      (old: {
        meta = (old.meta or { }) // {
          mainProgram = "herdr";
        };
      });
in
{
  programs.herdr = {
    enable = true;
    package = herdr;
    settings = {
      onboarding = false;
      theme = {
        name = "terminal";
        auto_switch = false;
      };
      ui = {
        toast = {
          delivery = "terminal";
        };
        show_agent_labels_on_pane_borders = true;
      };
      keys = {
        focus_pane_left = [
          "prefix+h"
          "alt+h"
        ];
        focus_pane_down = [
          "prefix+j"
          "alt+j"
        ];
        focus_pane_up = [
          "prefix+k"
          "alt+k"
        ];
        focus_pane_right = [
          "prefix+l"
          "alt+l"
        ];
      };
    };
  };
}
