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
      # Video/Audio
      inputs.chaotic.packages.${sys}.mpv-vapoursynth
      inputs.chaotic.packages.${sys}.yt-dlp_git
      pkgs.ffmpeg

      # Reading/Note-taking
      pkgs.mochi
      pkgs.foliate
      pkgs.obsidian

      inputs.packaging-nixos-apps.packages.${sys}.bitchord-desktop-revived
    ]
    ++ lib.optionals (inputs ? opentubex && inputs.opentubex.packages ? ${sys}) [
      (inputs.opentubex.packages.${sys}.opentubex or inputs.opentubex.packages.${sys}.default)
    ];
  };
}
