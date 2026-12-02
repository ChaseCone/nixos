# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, inputs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ../../modules/nixos/main-user.nix
      ../../modules/nixos/stylix.nix
      ../../modules/nixos/greeter.nix
      ../../modules/nixos/nvidia.nix
      ../../modules/nixos/intel.nix
    ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  services.fwupd.enable = true;
  services.hardware.bolt.enable = true;

  networking.hostName = "xps"; # Define your hostname.

  # Configure network connections interactively with nmcli or nmtui.
  networking.networkmanager.enable = true;

  # Enable Bluetooth
  hardware.bluetooth.enable = true;

  # Fingerprint
  services.fprintd.enable = true;

  # Phone
  programs.kdeconnect.enable = true;   # also opens the firewall ports it needs

  # Face unlock (Windows Hello style)
  services.howdy = {
    enable = true;
    control = "sufficient";
    settings.video = {
      device_path = "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:6:1.2-video-index0";
      dark_threshold = 90;   # tolerate a darker IR image
    };
  };
  services.linux-enable-ir-emitter.enable = true;

  # sudo: try face first, then fingerprint, then password
  security.pam.services.sudo.rules.auth.howdy.order =
    config.security.pam
    .services.sudo.rules.auth.fprintd.order - 10;

  # Set your time zone.
  time.timeZone = "America/Chicago";

  # Non Free
  nixpkgs.config.allowUnfree = true;

  # Intel
  intel.enable = true;

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  # i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;

  #Hyprland
  programs.hyprland.enable = true;
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # Hyprlock
  security.pam.services.hyprlock = {};

  # GPU
  nvidia.enable = true;
  nvidia.intelBusId = "PCI:0:2:0";
  nvidia.nvidiaBusId = "PCI:1:0:0";

  # Power profiles (Waybar toggle)
  services.power-profiles-daemon.enable = true;

  # Configure keymap in X11
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  # services.pulseaudio.enable = true;
  # OR
  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  # Greeter
  boot.loader.timeout = 0;
  boot.initrd.kernelModules = [ "i915" ];

  greeter.enable = true;
  greeter.user = config.main-user.userName;

services.udev.extraRules = ''
  KERNEL=="card*", SUBSYSTEM=="drm", ENV{ID_PATH}=="pci-0000:00:02.0", SYMLINK+="dri/intel-igpu"
'';

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Define a user account. Don't forget to set a password with ‘passwd’.  
  main-user.enable = true;
  main-user.userName = "chase";
  main-user.fullName = "Chase";
  main-user.extraGroups = [ "input" ];  # Waybar WPM counter

  # Enable Home Manager 
  home-manager = {
    extraSpecialArgs = {inherit inputs; };
    useGlobalPkgs = true;
    useUserPackages = true;
    users.${config.main-user.userName} = import ./home.nix;
  };

  # Lets pre-built binaries (e.g. LazyVim's Mason tools) run on NixOS
  programs.nix-ld.enable = true;

  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };
  
  programs.gamemode.enable = true;
  services.tailscale.enable = true;
  services.netbird.enable = true;
  services.mullvad-vpn = {
    enable = true;
    gui.enable = true;   # the Mullvad VPN app
  };

  virtualisation.docker.enable = true;

  # File manager
  programs.thunar = { 
    enable = true;
    plugins = with pkgs; [ thunar-archive-plugin thunar-volman ];
  };
  services.gvfs.enable = true;
  services.tumbler.enable = true;

  #Tmpfiles rules
  systemd.tmpfiles.rules = [ 
    "L+ /etc/nixos - - - - /home/${config.main-user.userName}/nixos"
  ];

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    neovim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    git
    usbutils
    file-roller
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?

}

