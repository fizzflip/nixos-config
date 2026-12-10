{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.services.printing;
  isDesktop = config.my.desktop.environment != "none";
  isKde = config.my.desktop.environment == "kde";
in
{
  options.my.services.printing = {
    enable = lib.mkEnableOption "CUPS printing, SANE scanning, and GUI management";
  };

  config = lib.mkIf cfg.enable {
    # Enable CUPS
    services.printing.enable = true;

    # Enable HP drivers (includes the proprietary plugin)
    services.printing.drivers = [ pkgs.hplipWithPlugin ];

    # Enable SANE scanning (HP hpaio + driverless eSCL/WSD airscan)
    hardware.sane = {
      enable = true;
      extraBackends = [
        pkgs.hplipWithPlugin
        pkgs.sane-airscan
      ];
    };
    users.users.${config.my.user.name}.extraGroups = [
      "scanner"
      "lp"
    ];

    # Enable Avahi for network printer/scanner discovery (crucial for Wi-Fi printers)
    my.services.avahi.enable = lib.mkDefault true;

    # GUI printer and scanner management on desktop environments
    programs.system-config-printer.enable = lib.mkIf isDesktop true;

    environment.systemPackages = lib.mkIf isDesktop (
      if isKde then
        [
          pkgs.kdePackages.print-manager
          pkgs.kdePackages.skanpage
        ]
      else
        [ pkgs.simple-scan ]
    );
  };
}
