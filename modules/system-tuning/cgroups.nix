{
  config,
  lib,
  ...
}:
let
  env = config.my.desktop.environment;
  isDesktop = env != "none";
  hasAudio = isDesktop || config.my.services.sunshine.enable;
  hasSsh = config.my.services.ssh.enable;

  avoidDesktop =
    {
      niri = "niri|dux-shell|foot|Xwayland|";
      kde = "kwin_wayland|plasmashell|konsole|Xwayland|";
      gnome = "gnome-shell|kgx|Xwayland|";
    }
    .${env} or "";

  avoidPatterns =
    avoidDesktop
    + lib.optionalString hasSsh "sshd|"
    + lib.optionalString hasAudio "pipewire|wireplumber|"
    + "systemd|dbus-daemon|dbus-broker|dbus-broker-launch";

  preferPatterns =
    if isDesktop then
      "(^|/)(cc1plus|rustc|clang|ld\\.lld|ghc|cargo|nix-daemon|nix-build)$"
    else
      "(^|/)(nix-daemon|nix-build|cc1plus|rustc)$";
in
{
  systemd = {
    # Disable systemd-oomd on user slices to protect desktop sessions from abrupt terminations
    oomd.enable = false;

    # Prevent shutdown hangs and service startup lag via structured Manager settings
    settings.Manager = {
      DefaultTimeoutStopSec = "10s";
      DefaultTimeoutStartSec = "15s";
    };

    # Prioritize interactive user slices over background tasks
    slices = {
      user.sliceConfig = {
        CPUWeight = lib.mkDefault 1000;
        IOWeight = lib.mkDefault 1000;
      };
      system.sliceConfig = {
        CPUWeight = lib.mkDefault 100;
        IOWeight = lib.mkDefault 100;
      };
      background.sliceConfig = {
        CPUWeight = lib.mkDefault 20;
        IOWeight = lib.mkDefault 20;
        CPUQuota = lib.mkDefault "350%";
      };
    };
  };

  # EarlyOOM: Instant userspace OOM intervention targeting runaway compilers while shielding desktop & audio
  services.earlyoom = {
    enable = true;
    enableNotifications = lib.mkDefault isDesktop;
    freeMemThreshold = 5;
    freeSwapThreshold = 10;
    extraArgs = lib.mkDefault [
      "-r"
      "60"
      "--prefer"
      preferPatterns
      "--avoid"
      "(^|/)(${avoidPatterns})$"
    ];
  };
}
