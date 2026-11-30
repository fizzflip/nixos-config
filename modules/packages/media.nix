{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
lib.mkIf (!config.my.packages.minimal) {
  environment.systemPackages = [
    # Video/Audio
    pkgs.mpv
    pkgs.yt-dlp
    pkgs.ffmpeg-headless

    # Reading/Note-taking
    pkgs.mochi
    pkgs.foliate
    pkgs.obsidian

    inputs.packaging-nixos-apps.packages.${pkgs.stdenv.hostPlatform.system}.bitchord-desktop-revived
  ]
  ++
    lib.optionals (inputs ? opentubex && inputs.opentubex.packages ? ${pkgs.stdenv.hostPlatform.system})
      [
        (inputs.opentubex.packages.${pkgs.stdenv.hostPlatform.system}.opentubex
          or inputs.opentubex.packages.${pkgs.stdenv.hostPlatform.system}.default
        )
      ];
}
