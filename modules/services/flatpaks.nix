{
  config,
  lib,
  ...
}:
let
  cfg = config.my.services.flatpaks;
in
{
  options.my.services.flatpaks = {
    enable = lib.mkEnableOption "Flatpak declarative application and runtime management";
  };

  config =
    lib.mkIf (cfg.enable && config.my.desktop.environment != "none" && !config.my.packages.minimal)
      {
        services.flatpak = {
          enable = true;
          packages = [
            "com.usebottles.bottles"
            "com.github.tchx84.Flatseal"
            "org.freedesktop.Platform.VulkanLayer.MangoHud/x86_64/25.08"
          ];
          update.onActivation = true;
          uninstallUnmanaged = true;
        };
        systemd.services.flatpak-managed-install = {
          wants = [ "network-online.target" ];
          after = [
            "network-online.target"
          ];
          unitConfig = {
            # Disable the burst limit so RestartSec is used immediately
            StartLimitIntervalSec = 0;
          };
          serviceConfig = {
            Restart = "on-failure";
            RestartSec = lib.mkForce "10s";
          };
        };
      };
}
