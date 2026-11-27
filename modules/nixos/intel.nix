{ config, lib, pkgs, ... }:

let
  cfg = config.intel;
in
{
  options.intel.enable = lib.mkEnableOption "Intel CPU and integrated GPU support";

  config = lib.mkIf cfg.enable {
    # CPU security and stability fixes
    hardware.cpu.intel.updateMicrocode = true;

    # Thermal management (less throttling under load)
    services.thermald.enable = true;

    # Hardware video decode/encode on the iGPU (saves battery)
    hardware.graphics.extraPackages = with pkgs; [
      intel-media-driver
      vpl-gpu-rt
    ];
    environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";
  };
}