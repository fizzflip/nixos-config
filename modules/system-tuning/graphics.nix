{
  config,
  lib,
  ...
}:
let
  isDesktop = config.my.desktop.environment != "none";
  hasGpu = isDesktop || config.my.hardware.intelGpu.enable || config.my.hardware.ivyBridgeGpu.enable;
in
{
  # Enable OpenGL/VA-API graphics when desktop or GPU acceleration is active
  hardware.graphics = lib.mkIf hasGpu {
    enable = true;
    enable32Bit = lib.mkDefault isDesktop;
  };

  # Desktop Mesa optimizations & single-file disk shader cache
  environment.sessionVariables = lib.mkIf isDesktop {
    MESA_GL_THREAD = lib.mkDefault "true";
    MESA_DISK_CACHE_SINGLE_FILE = "1";
    MESA_SHADER_CACHE_MAX_SIZE = "4G";
    GSK_RENDERER = "ngl";
  };
}
