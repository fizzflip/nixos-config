{
  config,
  lib,
  pkgs,
  ...
}:
let
  isDesktop = config.my.desktop.environment != "none";
in
{
  config = lib.mkIf isDesktop {
    # Foreign binary execution via nix-ld
    programs.nix-ld = {
      enable = true;
      libraries = [
        pkgs.stdenv.cc.cc.lib
        pkgs.zlib
        pkgs.fuse
        pkgs.fuse3
        pkgs.glib
        pkgs.nss
        pkgs.nspr
        pkgs.dbus
        pkgs.atk
        pkgs.at-spi2-atk
        pkgs.at-spi2-core
        pkgs.expat
        pkgs.libxkbcommon
        pkgs.pango
        pkgs.cairo
        pkgs.gdk-pixbuf
        pkgs.librsvg
        pkgs.alsa-lib
        pkgs.openssl
        pkgs.curl
        pkgs.systemd
        pkgs.libglvnd
        config.hardware.graphics.package
        pkgs.vulkanPackages_latest.vulkan-loader
        pkgs.wayland
        pkgs.wayland-protocols
        pkgs.libdecor
        pkgs.libgpg-error
        pkgs.libx11
        pkgs.libxcomposite
        pkgs.libxdamage
        pkgs.libxext
        pkgs.libxfixes
        pkgs.libxrandr
        pkgs.libxcb
        pkgs.libxcursor
        pkgs.libxi
        pkgs.libxrender
        pkgs.libxtst
      ];
    };

    # Seamless direct AppImage execution and FUSE permissions
    programs.appimage = {
      enable = true;
      binfmt = true;
    };
    programs.fuse.userAllowOther = true;

    environment.systemPackages = lib.mkIf (!config.my.packages.minimal) [
      pkgs.steam-run
    ];
  };
}
