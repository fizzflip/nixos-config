{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.my.hardware.powerManagement;
in
{
  options.my.hardware.powerManagement = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable laptop power management, thermald, tuned (with PPD emulation), and PCI runtime PM.";
    };
  };

  config = lib.mkIf cfg.enable {
    powerManagement.enable = true;
    powerManagement.cpuFreqGovernor = lib.mkDefault "powersave";
    # SATA Link Power Management (ALPM): enables DIPM/HIPM link sleep without disk dropouts
    powerManagement.scsiLinkPolicy = "med_power_with_dipm";

    services.thermald = {
      enable = true;
      configFile = ./thermal-conf.xml;
    };
    # Dynamic 82C x86_pkg_temp + PPCC policy (--ignore-default-control prevents DPTF override)
    systemd.services.thermald.serviceConfig = {
      ExecStart = lib.mkForce [
        ""
        "${pkgs.thermald}/sbin/thermald --no-daemon --dbus-enable --ignore-default-control --config-file ${./thermal-conf.xml}"
      ];
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateNetwork = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      MemoryDenyWriteExecute = true;
      NoNewPrivileges = true;
    };

    # Enforce "cool" platform_profile at early boot (earliest firmware fan ramp)
    systemd.tmpfiles.rules = [
      "w /sys/class/platform-profile/platform-profile-0/profile - - - - cool"
    ];

    # Red Hat / Fedora power management & hardware tuning (A/B benchmark winner:
    # dynamic_balanced + 82C thermald holds 82.2C avg / 88.0C peak @ 3299 MHz, 2110 RPM, +0 throttles
    # vs static_cool_no_tuned at 73.9C avg @ 2992 MHz, 3034 RPM; powersave drops to 62.0C @ 1441 MHz)
    services.tuned = {
      enable = true;
      ppdSupport = true; # Emulates power-profiles-daemon D-Bus API for KDE/GNOME
      settings = {
        # Do not reapply sysctls on profile switches to avoid clobbering bpftune
        reapply_sysctl = false;
      };
    };

    # Declarative udev rules for Runtime PM & Peripheral responsiveness
    services.udev.extraRules = ''
      # Enable Runtime Power Management for all PCI devices (unlocks Tiger Lake CPU Package C8/C10 states)
      ACTION=="add", SUBSYSTEM=="pci", ATTR{power/control}="auto"

      # Enable Runtime Power Management for ATA host ports
      ACTION=="add", KERNEL=="ata[0-9]*", ATTR{power/control}="auto"
    '';
  };
}
