{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  cfg = config.my.hardware.intelGpu;
in
{
  options.my.hardware.intelGpu = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable Intel Gen 11/12 GPU acceleration packages, early KMS, and kernel driver parameters.";
    };

    driver = lib.mkOption {
      type = lib.types.enum [
        "i915"
        "xe"
      ];
      default = "i915";
      description = "Underlying kernel graphics driver to bind to the Intel GPU.";
    };

    pciId = lib.mkOption {
      type = lib.types.str;
      default = "9a78";
      description = "Hexadecimal PCI device ID for 11th Gen Tiger Lake GPU.";
    };

    psrMode = lib.mkOption {
      type = lib.types.enum [
        (-1)
        0
        1
        2
      ];
      default = 1;
      description = "Intel i915 Panel Self-Refresh mode (-1=chip default, 0=disabled, 1=PSR1, 2=PSR2).";
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        assertions = [
          {
            assertion = !config.my.hardware.ivyBridgeGpu.enable;
            message = "my.hardware.intelGpu and my.hardware.ivyBridgeGpu are mutually exclusive hardware profiles.";
          }
        ];
      }
      (lib.optionalAttrs (options ? hardware.intelgpu) {
        hardware.intelgpu.driver = cfg.driver;
      })
      {
        # Bleeding-edge Mesa / Intel ANV from chaotic-cx/nyx (cached on nyx-cache.chaotic.cx)
        chaotic.mesa-git = {
          enable = true;
          fallbackSpecialisation = false;
        };

        # Core drivers for 11th Gen (Tiger Lake) Intel Iris Xe Graphics
        hardware.graphics = {
          extraPackages = [
            pkgs.intel-media-driver # Primary VA-API driver for Gen 9+
            pkgs.vpl-gpu-rt # Hardware video encoding/decoding runtime
            pkgs.intel-compute-runtime # Gen 12+ OpenCL NEO & Level Zero compute runtime
            pkgs.libvdpau-va-gl # VDPAU-to-VA-API bridge
          ];
          extraPackages32 = [
            pkgs.pkgsi686Linux.intel-media-driver
            pkgs.pkgsi686Linux.libvdpau-va-gl
          ];
        };

        # Early KMS initialization in initrd (fallback if nixos-hardware is absent)
        boot.initrd.kernelModules = lib.mkIf (!(options ? hardware.intelgpu)) [ cfg.driver ];

        # Driver-specific kernel parameters
        boot.kernelParams =
          if cfg.driver == "xe" then
            [
              "i915.force_probe=!${cfg.pciId}"
              "xe.force_probe=${cfg.pciId}"
            ]
          else
            [
              "i915.enable_guc=3"
              "i915.enable_fbc=1"
              "i915.enable_psr=${toString cfg.psrMode}"
            ];

        # Hardware-accelerated media environment variables
        environment.sessionVariables = {
          LIBVA_DRIVER_NAME = "iHD";
          VDPAU_DRIVER = "va_gl";
        };
      }
    ]
  );
}
