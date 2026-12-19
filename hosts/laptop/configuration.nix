{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  gamingBase = {
    my.packages.gaming.enable = true;

    # CachyOS kernel (x86-64-v4 microarchitecture with BORE scheduler & Clang ThinLTO)
    boot.kernelPackages =
      inputs.nix-cachyos-kernel.legacyPackages.x86_64-linux."linuxPackages-cachyos-bore-lto-x86_64-v4";

    # Specialization-specific latency and memory optimizations
    services.bpftune.enable = false;
    services.scx-loader.enable = false;
    boot.kernel.sysctl."kernel.sched_autogroup_enabled" = 0;

    # Low-latency gaming runtime kernel overrides: disable zero-on-alloc overhead
    boot.kernelParams = [
      "init_on_alloc=0"
    ];
  };
in
{
  imports = [
    ./hardware-configuration.nix
  ];

  networking.hostName = "laptop";

  # Enable scheduled Btrfs extent-level deduplication via duperemove
  my.services.dedup.enable = true;

  # Enable secondary user nini in base system
  my.users.nini.enable = true;

  # Enable Lanzaboote UEFI Secure Boot
  my.security.secureboot.enable = true;
  boot.lanzaboote.configurationLimit = 2; # Fit base + gaming + gaming-xe UKIs inside 511M ESP

  # Zen kernel (upstream nixpkgs interactive desktop tuning with sched-ext support)
  boot.kernelPackages = lib.mkOverride 900 pkgs.linuxPackages_zen;

  # Hardware acceleration & laptop power tuning
  my.hardware.intelGpu = {
    enable = true;
    psrMode = 2; # Enable up to PSR2 (Selective Update)
  };
  my.hardware.powerManagement.enable = true;
  my.hardware.peripherals.enable = true;
  boot.kernelParams = [ "8250.nr_uarts=0" ];

  # Allow physical Android USB debugging (adb in devshells) on base boot without needing lab
  users.users.${config.my.user.name}.extraGroups = [ "adbusers" ];

  # Enable NextDNS encrypted resolver with hostname-only privacy and RAM caching
  my.services.nextdns.enable = true;

  # Enable Gaze facial authentication
  my.services.gaze.enable = true;

  # Enable spectraNET real-time network monitor, CLI, and daemon
  my.services.spectranet.enable = true;

  specialisation.lab.configuration = {
    my.services.podman.enable = true;
    my.services.virtualisation.enable = true;
    my.services.android.enable = true;
    my.services.printing.enable = true;
    my.services.bluetooth.enable = true;
    users.users.${config.my.user.name}.extraGroups = [ "podman" ];
  };

  specialisation.windows.configuration = {
    my.services.virtualisation = {
      enable = true;
      windows.enable = true;
    };
    virtualisation.libvirtd.qemu.runAsRoot = true;
    environment.systemPackages = [
      pkgs.freerdp
    ];
  };

  # Isolated specialisation for Kryoto Desktop gaming stack with CachyOS kernel
  specialisation.gaming.configuration = gamingBase;

  # Gaming specialisation variant binding the Intel xe kernel graphics driver (drm/xe)
  # specialisation.gaming-xe.configuration = lib.mkMerge [
  #   gamingBase
  #   {
  #     my.hardware.intelGpu.driver = "xe";
  #   }
  # ];

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?
}
