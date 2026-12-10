{
  inputs,
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.my.packages.gaming;
  sys = pkgs.stdenv.hostPlatform.system;
in
{
  options.my.packages.gaming = {
    enable = lib.mkEnableOption "Gaming software stack (Kryoto Desktop launcher, GameMode, MangoHud)";
  };

  config = lib.mkIf cfg.enable {
    programs = {
      gamemode.enable = true;
    };

    environment.systemPackages = [
      inputs.packaging-nixos-apps.packages.${sys}.kryoto-desktop
      inputs.chaotic.packages.${sys}.mangohud_git
    ];
  };
}
