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
    inputs.chaotic.packages.${pkgs.stdenv.hostPlatform.system}.mpv-vapoursynth
    inputs.chaotic.packages.${pkgs.stdenv.hostPlatform.system}.yt-dlp_git
    pkgs.ffmpeg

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
