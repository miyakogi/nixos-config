{ pkgs, ... }:
{
  home.packages = [
    pkgs.opencode-desktop
  ];
  programs.opencode = {
    enable = true;
    mutableSettings = true;
    settings = {
      default_agent = "plan";
      instructions = [
        "~/.agents/AGENTS.local.md"
      ];
      plugins = [
        "superpowers@git+https://github.com/obra/superpowers.git"
      ];
      # The last matching rule wins, so keep broad rules before exceptions.
      permissions = [
        {
          action = "external_directory";
          resource = "*";
          effect = "ask";
        }
        {
          action = "external_directory";
          resource = "~/.opencode/plan/*";
          effect = "allow";
        }
        {
          action = "external_directory";
          resource = "/tmp/*";
          effect = "allow";
        }
        {
          action = "external_directory";
          resource = "~/.config/opencode/*";
          effect = "allow";
        }
        {
          action = "external_directory";
          resource = "~/.agents/*";
          effect = "allow";
        }
        {
          action = "external_directory";
          resource = "~/nixos-config/*";
          effect = "allow";
        }
        {
          action = "edit";
          resource = "~/nixos-config/*";
          effect = "ask";
        }
        {
          action = "shell";
          resource = "sudo *";
          effect = "deny";
        }
        {
          action = "shell";
          resource = "rm -rf *";
          effect = "deny";
        }
        {
          action = "shell";
          resource = "rm -fr *";
          effect = "deny";
        }
        {
          action = "shell";
          resource = "git reset --hard *";
          effect = "ask";
        }
        {
          action = "shell";
          resource = "git clean -f*";
          effect = "ask";
        }
        {
          action = "shell";
          resource = "git push *";
          effect = "ask";
        }
        {
          action = "shell";
          resource = "git status *";
          effect = "allow";
        }
        {
          action = "shell";
          resource = "git diff *";
          effect = "allow";
        }
        {
          action = "shell";
          resource = "git log *";
          effect = "allow";
        }
      ];
    };
    cli = {
      theme.name = "system";
      mouse = true;
      animations = true;
      attention = {
        enabled = true;
        notifications = true;
        sound = true;
        volume = 0.4;
      };
      session = {
        tps = true;
        thinking = "hide";
      };
      diffs = {
        source = "turn";
        tree = true;
      };
      keybinds = {
        "input.submit" = "ctrl+return";
        "input.newline" = [
          "return"
          "shift+return"
          "alt+return"
          "ctrl+j"
        ];
      };
      terminal.title = true;
    };
    context = ../agents/AGENTS.md;
  };
}
