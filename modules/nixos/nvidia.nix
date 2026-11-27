{ config, lib, pkgs, ... }:

let
  cfg = config.nvidia;
in
{
  options.nvidia = {
    enable = lib.mkEnableOption "NVIDIA hybrid graphics (PRIME offload)";

    intelBusId = lib.mkOption {
      type = lib.types.str;
      description = "PCI bus ID of the integrated GPU";
    };

    nvidiaBusId = lib.mkOption {
      type = lib.types.str;
      description = "PCI bus ID of the NVIDIA GPU";
    };
  };

  config = lib.mkIf cfg.enable {
    services.xserver.videoDrivers = [ "nvidia" ];  # also needed on Wayland

    hardware.graphics = {
      enable = true;
      enable32Bit = true;  # needed for Steam/Proton
    };

    hardware.nvidia = {
      open = true;                 # recommended for RTX 20-series and newer
      modesetting.enable = true;
      package = config.boot.kernelPackages.nvidiaPackages.latest;

      # dGPU sleeps when nothing is using it
      powerManagement.enable = true;
      powerManagement.finegrained = true;

      prime = {
        offload.enable = true;
        offload.enableOffloadCmd = false;  # replaced by our own below
        intelBusId = cfg.intelBusId;
        nvidiaBusId = cfg.nvidiaBusId;
      };
    };

    # Keep everyday apps on the Intel GPU so the NVIDIA GPU can sleep
    environment.sessionVariables = {
      __EGL_VENDOR_LIBRARY_FILENAMES = "/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json";
      __GLX_VENDOR_LIBRARY_NAME = "mesa";
      GSK_RENDERER = "ngl";  # GTK4 apps (swaync) use OpenGL, not Vulkan
    };

    # nvidia-offload: run a program on the NVIDIA GPU
    environment.systemPackages = [
      (pkgs.writeShellScriptBin "nvidia-offload" ''
        export __NV_PRIME_RENDER_OFFLOAD=1
        export __NV_PRIME_RENDER_OFFLOAD_PROVIDER=NVIDIA-G0
        export __GLX_VENDOR_LIBRARY_NAME=nvidia
        export __VK_LAYER_NV_optimus=NVIDIA_only
        export __EGL_VENDOR_LIBRARY_FILENAMES=/run/opengl-driver/share/glvnd/egl_vendor.d/10_nvidia.json
        exec "$@"
      '')
    ];
  };
}