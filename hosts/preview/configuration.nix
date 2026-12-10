{
  config,
  lib,
  ...
}:
let
  username = config.my.user.name;
in
{
  system.stateVersion = "25.05";
  networking.hostName = "preview";

  # Dummy file system for evaluation (VM builder overrides mounts/bootloader)
  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  # Use standard X11 SDDM greeter inside QEMU to avoid Weston core dumps
  services.xserver.enable = true;
  services.displayManager.sddm.wayland.enable = false;

  # Skip host eBPF/CPU schedulers inside QEMU VM and fit nix-daemon inside 4 GiB RAM
  services.scx-loader.enable = false;
  services.bpftune.enable = false;
  systemd.services.nix-daemon.serviceConfig = {
    MemoryHigh = "2000M";
    MemoryMax = "3000M";
  };

  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true;

  virtualisation.vmVariant = {
    virtualisation.memorySize = 4096;
    virtualisation.cores = 4;
    virtualisation.resolution = {
      x = 1920;
      y = 1080;
    };
    virtualisation.qemu.options = [
      "-vga none"
      "-device virtio-vga-gl"
      "-display gtk,gl=on"
    ];
    environment.sessionVariables = {
      WLR_NO_HARDWARE_CURSORS = "1";
      WLR_RENDERER = "pixman";
      LIBGL_ALWAYS_SOFTWARE = "1";
    };
    my.user.hashedPasswordFile = lib.mkForce null;
    users.users.${username}.password = "nixos";
  };
}
