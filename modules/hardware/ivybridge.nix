{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.hardware.ivyBridgeGpu;
  isDesktop = config.my.desktop.environment != "none";
in
{
  options.my.hardware.ivyBridgeGpu = {
    enable = lib.mkEnableOption "Intel HD Graphics 2500 (Ivy Bridge Gen7) hardware acceleration & VA-API drivers";
  };

  config = lib.mkIf cfg.enable {
    hardware.graphics = {
      extraPackages = [
        pkgs.intel-vaapi-driver
        pkgs.libvdpau-va-gl
      ];
      extraPackages32 = lib.mkIf isDesktop [
        pkgs.pkgsi686Linux.intel-vaapi-driver
        pkgs.pkgsi686Linux.libvdpau-va-gl
      ];
    };

    environment.sessionVariables = {
      LIBVA_DRIVER_NAME = "i965";
    }
    // lib.optionalAttrs isDesktop {
      MESA_GL_THREAD = lib.mkForce "false";
    };
  };
}
