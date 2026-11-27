{ config, lib, pkgs, ... }:

let
  cfg = config.greeter;
in
{
  options.greeter = {
    enable = lib.mkEnableOption "autologin into a locked Hyprland";
    user = lib.mkOption {
      type = lib.types.str;
      description = "User to log in";
    };
  };

  config = lib.mkIf cfg.enable {
    # Boot (and logout) straight into Hyprland, which locks itself
    services.greetd = {
      enable = true;
      settings.default_session = {
        user = cfg.user;
        command = "${pkgs.writeShellScript "hyprland-locked" ''
          export LOCK_ON_START=1
          exec start-hyprland >/dev/null 2>&1
        ''}";
      };
    };
    systemd.services.greetd.serviceConfig.Type = "idle";

    # Quiet boot
    boot.consoleLogLevel = 0;
    boot.kernelParams = [
      "quiet" "loglevel=3" "rd.udev.log_level=3" "udev.log_priority=3"
      "systemd.show_status=false" "vt.global_cursor_default=0"
    ];
  };
}