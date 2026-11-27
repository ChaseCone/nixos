{ ... }:

{
  # Terminal
  programs.alacritty = {
    enable = true;
    settings = {
      window = {
        padding = { x = 14; y = 12; };
        dynamic_padding = true;
      };
      cursor = {
        style = { shape = "Beam"; blinking = "On"; };
        blink_interval = 600;
      };
      font.offset.y = 2;             # a little more line spacing
      mouse.hide_when_typing = true;
      scrolling.history = 10000;
    };
  };

  # Colourful prompt (uses the terminal's Nord palette)
  programs.starship = {
    enable = true;
    enableBashIntegration = true;
    settings = {
      add_newline = true;
      format = "$os$directory$git_branch$git_status$nix_shell$cmd_duration$line_break$character";

      os = {
        disabled = false;
        style = "bold blue";
        symbols.NixOS = " ";
      };
      directory = {
        style = "bold cyan";
        truncation_length = 3;
      };
      git_branch = {
        symbol = " ";
        style = "bold purple";
      };
      git_status.style = "bold yellow";
      nix_shell = {
        symbol = " ";
        style = "bold blue";
        format = "via [$symbol$state]($style) ";
      };
      cmd_duration = {
        min_time = 2000;             # only show for commands over 2s
        style = "bold yellow";
      };
      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };
    };
  };

  # Modern ls with icons and colours (replaces ls, ll, la)
  programs.eza = {
    enable = true;
    icons = "auto";
    git = true;
    enableBashIntegration = true;
  };

  # cat with syntax highlighting (Stylix themes it)
  programs.bat.enable = true;

  # NixOS logo + system info (trimmed, with icons)
  programs.fastfetch = {
    enable = true;
    settings = {
      logo.padding = { right = 3; };
      display.separator = "  ";
      modules = [
        "title"
        "separator"
        { type = "os";       key = " OS"; }
        { type = "kernel";   key = " Kernel"; }
        { type = "uptime";   key = "󰅐 Uptime"; }
        { type = "packages"; key = "󰏖 Packages"; }
        { type = "wm";       key = " WM"; }
        { type = "terminal"; key = " Terminal"; }
        { type = "cpu";      key = " CPU"; }
        { type = "gpu";      key = "󰢮 GPU"; }
        { type = "memory";   key = " Memory"; }
        { type = "disk";     key = "󰋊 Disk"; }
        { type = "battery";  key = "󰁹 Battery"; }
        "break"
        "colors"
      ];
    };
  };

  # Show fastfetch on new terminals, sized to fit (not in popups or nested shells)
  programs.bash.initExtra = ''
    if [[ $- == *i* ]] && [ -z "$FASTFETCH_SHOWN" ]; then
      export FASTFETCH_SHOWN=1
      cols=$(tput cols)
      if [ "$cols" -ge 100 ]; then
        fastfetch
      elif [ "$cols" -ge 60 ]; then
        fastfetch --logo nixos_small
      fi
    fi
  '';
}