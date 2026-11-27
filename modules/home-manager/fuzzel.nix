{ config, lib, ... }:

let
  c = config.lib.stylix.colors;

  # App launcher entries to hide (they stay installed, just not listed)
  hidden = [
    "kvantummanager"
    "qt5ct"
    "qt6ct"
    "nvidia-settings"
    "thunar-volman-settings"
    "thunar-bulk-rename"
    "thunar-settings"
  ];
in
{
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        terminal = "alacritty -e";   # used for terminal apps like Neovim
        font = lib.mkForce "${config.stylix.fonts.sansSerif.name}:size=16";
        prompt = "\"󰍉  \"";
        placeholder = "Search apps…";
        icons-enabled = "yes";
        icon-theme = config.stylix.icons.dark;
        anchor = "center";
        width = 50;           # characters wide (default 30)
        lines = 12;
        horizontal-pad = 32;
        vertical-pad = 24;
        inner-pad = 16;
        line-height = 34;
        layer = "overlay";
      };

      border = {
        width = 2;
        radius = 18;
      };

      # Nord colours with a translucent background (last two digits = opacity)
      colors = lib.mkForce {
        background      = "${c.base00}e0";
        text            = "${c.base05}ff";
        prompt          = "${c.base0D}ff";
        placeholder     = "${c.base03}ff";
        input           = "${c.base06}ff";
        match           = "${c.base0C}ff";
        selection       = "${c.base0D}ff";
        selection-text  = "${c.base00}ff";
        selection-match = "${c.base00}ff";
        counter         = "${c.base03}ff";
        border          = "${c.base0D}ff";
      };
    };
  };

  xdg.desktopEntries =
    # Hide clutter from the launcher
    lib.genAttrs hidden (id: {
      name = id;
      noDisplay = true;
    })
    // {
      # "Neovim wrapper" → "Neovim", opens in a terminal
      nvim = {
        name = "Neovim";
        genericName = "Text Editor";
        exec = "nvim %F";
        terminal = true;
        icon = "nvim";
        categories = [ "Utility" "TextEditor" ];
      };

    };
}