{ config, ... }:
let
  cfg = config.my.user;
in
{
  imports = [
    ./nini.nix
  ];

  users.users.${cfg.name} = {
    isNormalUser = true;
    homeMode = "0700";
    inherit (cfg)
      shell
      extraGroups
      hashedPasswordFile
      ;
    openssh.authorizedKeys = {
      keys = cfg.authorizedKeys;
      keyFiles = cfg.authorizedKeyFiles;
    };
  };
}
