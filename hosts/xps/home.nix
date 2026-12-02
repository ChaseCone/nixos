{ config, lib, pkgs, ... }:

{
  imports = [ 
    ../../modules/home-manager/hyprland.nix
    ../../modules/home-manager/waybar.nix
    ../../modules/home-manager/swaync.nix
    ../../modules/home-manager/terminal.nix
    ../../modules/home-manager/neovim.nix
    ../../modules/home-manager/fuzzel.nix
    ../../modules/home-manager/browser.nix
    ../../modules/home-manager/git.nix
  ];
  xdg.configFile."hypr/host.lua".source = ./hypr/host.lua;

  home.stateVersion = "26.05"; # Please read the comment before changing.

  # The home.packages option allows you to install Nix packages into your
  # environment.
  home.packages = with pkgs; [
    grim slurp wl-clipboard
    (writeShellScriptBin "polkit-agent"
      "exec ${polkit_gnome}/libexec/polkit-gnome-authentication-agent-1")
    spotify 
    discord
    prismlauncher
    bitwarden-desktop
    ungoogled-chromium
    godot
  ];

  xdg.desktopEntries.google-messages = {
    name = "Messages";
    exec = "chromium --app=https://messages.google.com/web --class=google-messages";
    icon = "internet-chat";
    categories = [ "Network" "Chat" ];
  };

  xdg.desktopEntries."org.godotengine.Godot${lib.versions.majorMinor pkgs.godot.version}" = {
    name = "Godot Engine";
    exec = "${pkgs.godot}/bin/godot --display-driver wayland %f";
    icon = "godot";
    categories = [ "Development" "IDE" ];
    mimeType = [ "application/x-godot-project" ];
  };

  programs.vscode = {
    enable = true;
    package = pkgs.vscode.fhsWithPackages (ps: with ps; [ openssl ]);
  };

   # Standard home folders (Documents, Pictures, etc.)
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    desktop = null;       # not used on Hyprland
    publicShare = null;
    templates = null;
  };

  xdg.mimeApps.defaultApplications = {
    "application/zip" = "org.gnome.FileRoller.desktop";
    "application/x-7z-compressed" = "org.gnome.FileRoller.desktop";
    "application/x-tar" = "org.gnome.FileRoller.desktop";
    "application/gzip" = "org.gnome.FileRoller.desktop";
    "application/x-compressed-tar" = "org.gnome.FileRoller.desktop";
    "application/x-xz-compressed-tar" = "org.gnome.FileRoller.desktop";
    "application/vnd.rar" = "org.gnome.FileRoller.desktop";
  };

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;

    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3600000
    # '';
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/chase/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    
  };

  # Manage shell
  programs.bash.enable = true;
  programs.alacritty.enable = true;  

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
