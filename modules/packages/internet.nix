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
  config = lib.mkIf (config.my.desktop.environment != "none" && !config.my.packages.minimal) {
    environment.systemPackages = [
      # Browsers
      pkgs.mullvad-browser
      inputs.helium.packages.${sys}.default

      # Email
      pkgs.thunderbird

      # Torrent
      pkgs.qbittorrent-enhanced

      # Local Sharing
      pkgs.localsend
    ];
  };
}
