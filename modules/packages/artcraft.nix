{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.packages.artcraft;
in
{
  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      pkgs.deckcraft
      pkgs.gridcraft
      pkgs.pdfcraft
      pkgs.photocraft
      # pkgs.vectorcraft
      pkgs.wordcraft
    ];
  };
}
