{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.my.security.secureboot;
  isDesktop = config.my.desktop.environment != "none";
in
{
  options.my.security.secureboot = {
    enable = lib.mkEnableOption "UEFI Secure Boot using Lanzaboote Unified Kernel Images (UKIs) signed via sbctl";
  };

  config = {
    # Hardware security & Secure Boot key management tooling
    environment.systemPackages = lib.mkIf cfg.enable [
      pkgs.sbctl
      pkgs.tpm2-tools
    ];

    boot = {
      # Standard GRUB bootloader configuration (active unless Secure Boot or host overrides)
      loader.grub = {
        enable = lib.mkDefault (!cfg.enable);
        font = "${pkgs.catppuccin-grub}/font.pf2";
        devices = [ "nodev" ];
        theme = pkgs.catppuccin-grub;
        default = "saved";
        efiSupport = true;
        useOSProber = lib.mkDefault isDesktop;
        efiInstallAsRemovable = true;
        splashImage = null;
        configurationLimit = lib.mkDefault 3;
      };

      # Lanzaboote UEFI Secure Boot integration (active when my.security.secureboot.enable = true)
      loader.systemd-boot.enable = lib.mkIf cfg.enable (lib.mkForce false);
      lanzaboote = lib.mkIf cfg.enable {
        enable = true;
        pkiBundle = "/var/lib/sbctl";
        configurationLimit = lib.mkDefault 3;
      };

      initrd.systemd.emergencyAccess = lib.mkDefault isDesktop;
      consoleLogLevel = 3;
      loader.timeout = 10;
    };

    boot.kernelParams = [
      "udev.log_priority=3"
      "rd.udev.log_level=3"
      "rd.systemd.show_status=auto"
      "tpm_tis.interrupts=0"
    ]
    ++ lib.optionals (config.boot.plymouth.enable || isDesktop) [
      "quiet"
      "vt.global_cursor_default=0"
    ];
  };
}
