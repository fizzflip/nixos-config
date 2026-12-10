{
  pkgs,
  config,
  lib,
  inputs,
  ...
}:
let
  env = config.my.desktop.environment;
  preferredSession = if env == "kde" then "plasma" else "niri";
  cursorTheme = "Bibata-Modern-Classic";
  cursorSize = 24;
  hasNini = config.my.users.nini.enable;
  bibataCursors = import ../components/bibata-cursors.nix pkgs;
in
{
  imports = [ inputs.silentSDDM.nixosModules.default ];
  config = lib.mkIf (env == "niri" || env == "kde") {
    programs.silentSDDM = {
      enable = true;
      theme = "catppuccin-mocha";
      settings = {
        "LoginScreen.LoginArea.Avatar" = {
          always-active = "true";
        };
        "User.${config.my.user.name}" = {
          preferred-session = preferredSession;
        };
      }
      // lib.optionalAttrs hasNini {
        "User.nini" = {
          preferred-session = preferredSession;
        };
      };
      profileIcons = {
        ${config.my.user.name} = ./avatars/mrbot.svg;
      }
      // lib.optionalAttrs hasNini {
        nini = ./avatars/nini.svg;
      };
    };

    systemd.services.display-manager = {
      environment = {
        XCURSOR_PATH = "/run/current-system/sw/share/icons";
        XCURSOR_THEME = cursorTheme;
        XCURSOR_SIZE = toString cursorSize;
        XDG_DATA_DIRS = "/run/current-system/sw/share";
      };
      serviceConfig = {
        SyslogLevel = "info";
        LogLevelMax = "notice";
      };
    };

    services.displayManager.sddm = {
      wayland.enable = lib.mkDefault true;
      wayland.compositor = "kwin";
      extraPackages = [ bibataCursors ];
      settings = {
        General = {
          GreeterEnvironment = lib.mkForce "QML2_IMPORT_PATH=${config.programs.silentSDDM.package'}/share/sddm/themes/silent/components/,QT_WAYLAND_SHELL_INTEGRATION=layer-shell,XCURSOR_PATH=/run/current-system/sw/share/icons,XCURSOR_THEME=${cursorTheme},XCURSOR_SIZE=${toString cursorSize}";
        };
        Theme = {
          CursorTheme = cursorTheme;
          CursorSize = cursorSize;
        };
      };
    };
  };
}
