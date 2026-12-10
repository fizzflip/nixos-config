{
  config,
  lib,
  ...
}:
let
  cfg = config.my.hardware.peripherals;
in
{
  options.my.hardware.peripherals = {
    enable = lib.mkEnableOption "Workstation I2C display DDC/CI access and USB HID mouse autosuspend exemptions";
  };

  config = lib.mkIf cfg.enable {
    # Enable i2c for ddcutil (display brightness/colour via DDC/CI)
    hardware.i2c.enable = true;

    users.users.${config.my.user.name}.extraGroups = [
      "i2c"
      "input"
    ];

    # Safeguard USB Optical Mice & HID pointing devices: exempt from autosuspend to eliminate cursor lag
    services.udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="046d", ATTR{idProduct}=="c077", ATTR{power/control}="on"
      ACTION=="add", SUBSYSTEM=="usb", ENV{ID_USB_INTERFACES}=="*:030102:*", ATTR{power/control}="on"
    '';
  };
}
