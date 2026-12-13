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

    # Propagate Bibata cursor settings to kwin_wayland (GreeterEnvironment only applies to sddm-greeter-qt6)
    systemd.services.display-manager = {
      environment = {
        XCURSOR_PATH = "/run/current-system/sw/share/icons";
        XCURSOR_THEME = cursorTheme;
        XCURSOR_SIZE = toString cursorSize;
        XDG_DATA_DIRS = "/run/current-system/sw/share";
      };
    };

    services.displayManager.sddm = {
      # SilentSDDM v1.5.1+ defaults wayland.enable = !config.services.xserver.enable and compositor = "kwin"
      extraPackages = [ bibataCursors ];
      settings = {
        General = {
          # Override SilentSDDM's GreeterEnvironment so QT_WAYLAND_SHELL_INTEGRATION=layer-shell is preserved
          # and deprecated client-side QT_IM_MODULE=qtvirtualkeyboard stays omitted for KWin Wayland.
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
