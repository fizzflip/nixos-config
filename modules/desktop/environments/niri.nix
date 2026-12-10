{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  sys = pkgs.stdenv.hostPlatform.system;
in
{
  imports = [
    ../components/dux.nix
    ../components/nautilus.nix
  ];

  config = lib.mkIf (config.my.desktop.environment == "niri") {
    programs.niri = {
      enable = true;
      package = inputs.chaotic.packages.${sys}.niri_git;
      # Route FileChooser portal to xdg-desktop-portal-gtk instead of Nautilus
      useNautilus = false;
    };
    programs.xwayland.enable = true;

    xdg.portal = {
      enable = true;
      extraPortals = [
        pkgs.xdg-desktop-portal-gtk
        pkgs.xdg-desktop-portal-gnome
      ];
      config.niri = {
        default = [
          "gnome"
          "gtk"
        ];
        # Route FileChooser to GTK to prevent D-Bus freeze when Nautilus is not a running daemon
        "org.freedesktop.impl.portal.FileChooser" = "gtk";
        # Niri natively implements Mutter ScreenCast and RemoteDesktop D-Bus interfaces
        "org.freedesktop.impl.portal.ScreenCast" = "gnome";
        "org.freedesktop.impl.portal.Screenshot" = "gnome";
        # Route idle/sleep inhibition to GTK (systemd-logind); GNOME portal fails without gnome-session
        "org.freedesktop.impl.portal.Inhibit" = "gtk";
        "org.freedesktop.impl.portal.Access" = "gtk";
        "org.freedesktop.impl.portal.Notification" = "gtk";
        "org.freedesktop.impl.portal.Secret" = "gnome-keyring";
      };
    };

    security = {
      polkit.enable = true;
    };

    # Auto-mounting stuff
    services = {
      devmon.enable = true;
      gvfs.enable = true;
      udisks2.enable = true;
    };

    environment.systemPackages = [
      pkgs.foot

      pkgs.polkit_gnome
      pkgs.xwayland-satellite
      pkgs.gnome-disk-utility
      pkgs.wsdd

      # Colors
      pkgs.wallust

      # Image viewer
      pkgs.nomacs
    ];
  };
}
