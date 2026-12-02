{ lib, config, pkgs, ... }:

let
  cfg = config.main-user;
in
{
  options.main-user = {
    enable = lib.mkEnableOption "main user module";

    userName = lib.mkOption {
      type = lib.types.str;
      default = "mainuser";
      description = "username";
    };

    fullName = lib.mkOption {
      type = lib.types.str;
      default = cfg.userName;
      description = "Display name";
    };

    extraGroups = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Groups to add on top of wheel";
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.${cfg.userName} = {
      isNormalUser = true;
      initialPassword = "password";
      description = cfg.fullName;
      extraGroups = [ "wheel" "docker" ] ++ cfg.extraGroups;
    };
  };
}