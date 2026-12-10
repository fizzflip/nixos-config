{
  config,
  lib,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
  ];

  networking.hostName = "machine";

  # Disable scx schedulers on legacy server and plymouth when headless
  services.scx-loader.enable = false;
  boot.plymouth.enable = lib.mkIf (config.my.desktop.environment == "none") false;

  # Headless daemon deactivations (desktop variant keeps them)
  xdg.portal.enable = lib.mkIf (config.my.desktop.environment == "none") false;

  # Headless disk & documentation daemon optimizations
  services.fstrim.enable = false; # Rotational HDD does not support TRIM (disks.nix uses mkDefault true)
  services.accounts-daemon.enable = lib.mkIf (config.my.desktop.environment == "none") false;
  documentation.enable = lib.mkIf (config.my.desktop.environment == "none") false;
  documentation.man.enable = lib.mkIf (config.my.desktop.environment == "none") false;

  # Mask sleep, suspend, and hibernation targets on unattended server
  systemd.targets.sleep.enable = false;
  systemd.targets.suspend.enable = false;
  systemd.targets.hibernate.enable = false;
  systemd.targets.hybrid-sleep.enable = false;

  # Headless recovery: disable emergency console stall & auto-reboot on kernel panic
  systemd.enableEmergencyMode = false;

  # Minimal package set (no heavy GUI IDEs, ArtCraft, etc.)
  my.packages.minimal = lib.mkDefault true;

  # Hardware acceleration & rotational HDD protection
  my.hardware.ivyBridgeGpu.enable = true;
  my.hardware.rotationalHdd.enable = true;

  # Remote access, low-latency streaming & media server
  my.services.sunshine.enable = true;
  my.services.jellyfin.enable = true;
  my.services.avahi.enable = true;

  # Red Hat / Fedora system tuning for headless server & low-latency Sunshine streaming
  services.tuned = {
    enable = true;
    ppdSupport = false; # Headless server without battery or graphical DE
    settings = {
      reapply_sysctl = false; # Avoid stomping on bpftune dynamic kernel tuning
    };
    recommend.throughput-performance = { };
  };

  boot.kernelParams = [
    "panic=1"
    "boot.panic_on_fail"
  ];
  boot.blacklistedKernelModules = [
    "floppy"
    "pcspkr"
    "snd_pcsp"
  ];

  # Remote access: OpenSSH daemon & client config
  my.services.ssh.enable = true;

  # Passwordless sudo-rs for wheel group on headless server (enables unattended remote deployments)
  security.sudo-rs.wheelNeedsPassword = false;

  # Resource distribution slices & Nix daemon limits for 2-core / 2-thread Pentium
  systemd.slices.user.sliceConfig = {
    CPUWeight = 500;
    IOWeight = 500;
  };
  systemd.slices.background.sliceConfig = {
    CPUWeight = 20;
    IOWeight = 10;
    CPUQuota = "150%";
  };
  nix.settings = {
    max-jobs = 1;
    cores = 1;
  };

  system.stateVersion = "24.11";
}
