{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  sys = pkgs.stdenv.hostPlatform.system;
in
{
  programs.nh = {
    enable = true;
    flake = "${config.users.users.${config.my.user.name}.home}/.nixos-config";
  };

  # Prebuilt nix-index database + comma (`, <cmd>`) on full systems; keep lean targets on programs.sqlite
  programs.nix-index-database = {
    enable = !config.my.packages.minimal;
    comma.enable = !config.my.packages.minimal;
  };
  environment.systemPackages = [
    # Transfer
    pkgs.curl
    pkgs.aria2

    # File management
    pkgs.dust
    pkgs.ncdu
    pkgs.yazi
    pkgs.file

    # Searching
    pkgs.fd
    pkgs.jq
    pkgs.bat
    pkgs.skim
    pkgs.ripgrep

    # Monitoring & Power Diagnostics
    pkgs.btop
    pkgs.htop
    pkgs.fastfetch
    pkgs.powertop
    pkgs.hdparm
    pkgs.nvd
    inputs.packaging-nixos-apps.packages.${sys}.rockbottom

    # Archive Tools
    pkgs._7zz
  ]
  ++ lib.optionals (!config.my.packages.minimal) [
    # Nix & Linters
    pkgs.nixd
    pkgs.nixfmt
    pkgs.statix
    pkgs.deadnix
    pkgs.nix-tree

    # Clipboard utilities
    pkgs.wl-clipboard
    pkgs.xclip

    # Image manipulation
    pkgs.chafa
    pkgs.imagemagick
  ];
}
