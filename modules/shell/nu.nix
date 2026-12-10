{
  config,
  lib,
  pkgs,
  ...
}:
{
  config = lib.mkIf ((config.my.user.shell.pname or "") == "nushell") {
    programs.nushell.enable = true;
    environment.systemPackages = [
      pkgs.nushellPlugins.formats
      pkgs.nushellPlugins.gstat
      pkgs.nushellPlugins.highlight
      pkgs.nushellPlugins.query
      pkgs.nushellPlugins.polars
      pkgs.nushellPlugins.skim
    ];
  };
}
