{
  config,
  lib,
  ...
}:
{
  options.my.users.nini = {
    enable = lib.mkEnableOption "Secondary user profile nini";
    hashedPasswordFile = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Path to nini's hashed password file.";
    };
  };

  config = lib.mkIf config.my.users.nini.enable {
    users.users.nini = {
      isNormalUser = true;
      homeMode = "0700";
      description = "nini";
      hashedPasswordFile = lib.mkDefault config.my.users.nini.hashedPasswordFile;
      extraGroups = [ ];
    };
  };
}
