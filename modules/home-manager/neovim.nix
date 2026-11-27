{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    neovim

    # Tools LazyVim expects
    gcc gnumake      # compile Treesitter parsers
    ripgrep fd       # search
    lazygit          # git UI inside nvim (Space g g)
    nodejs           # needed by many language servers
    unzip
    tree-sitter
  ];

  # Default editor for terminal tools
  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };

  home.shellAliases = {
    vi = "nvim";
    vim = "nvim";
  };

  # Tell graphical apps which terminal to open terminal programs (like nvim) in
  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "Alacritty.desktop" ];
  };

  # Open text and code files in nvim (e.g. double-click in Thunar)
  xdg.mimeApps = {
    enable = true;
    defaultApplications =
      let nvim = "nvim.desktop";
      in {
        "text/plain" = nvim;
        "text/markdown" = nvim;
        "text/x-nix" = nvim;
        "text/x-lua" = nvim;
        "text/x-python" = nvim;
        "text/x-shellscript" = nvim;
        "application/x-shellscript" = nvim;
        "application/json" = nvim;
        "application/toml" = nvim;
        "application/x-yaml" = nvim;
      };
  };

  # LazyVim config lives next to this module, linked (writable) into ~/.config/nvim
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos/modules/home-manager/nvim";

  # LazyVim sets its own colorscheme, so Stylix stays out of nvim
  stylix.targets.neovim.enable = false;
}