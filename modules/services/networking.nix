{
  config,
  lib,
  ...
}:
let
  hasGuestBridges = config.my.services.virtualisation.enable || config.my.services.android.enable;
  activeBridges =
    lib.optional config.my.services.virtualisation.enable "virbr0"
    ++ lib.optional config.my.services.android.enable "waydroid0";
  bridgeIfs = lib.concatMapStringsSep ", " (iface: ''"${iface}"'') activeBridges;
  bridgeInterfaceRules = lib.genAttrs activeBridges (_: {
    allowedTCPPorts = [ 53 ];
    allowedUDPPorts = [
      53
      67
    ];
  });
  hasLocalSend = config.my.desktop.environment != "none" && !config.my.packages.minimal;
in
{
  # Network configuration
  systemd.services.NetworkManager-wait-online.enable = false;
  networking.modemmanager.enable = false; # Disable cellular modem daemon to save boot time and memory

  # Switch to native nftables backend
  networking.nftables.enable = true;

  networking.networkmanager = {
    enable = true;
    wifi = {
      backend = "iwd";
      powersave = false; # Prevent latency spikes and packet drops on Intel Wi-Fi
      scanRandMacAddress = true; # Randomize MAC during background Wi-Fi scanning
    };
  };

  # iwd MAC address randomization and wireless hardening
  networking.wireless.iwd = {
    enable = true;
    settings = {
      General = {
        AddressRandomization = "network"; # Stable per-SSID randomized MAC
        AddressRandomizationRange = "full"; # Full 48-bit randomization (no Intel OUI leak)
      };
      Settings = {
        AutoConnect = true;
      };
      Network = {
        EnableIPv6 = true;
      };
    };
  };

  # Enable IPv4 forwarding only when Waydroid or libvirt bridges are active
  boot.kernel.sysctl = lib.mkIf hasGuestBridges {
    "net.ipv4.ip_forward" = 1;
    "net.ipv4.conf.all.forwarding" = 1;
  };

  # Hardened NixOS Firewall Configuration
  networking.firewall = {
    enable = true;
    filterForward = hasGuestBridges;

    # Guests are never granted unrestricted access to host ports; loopback remains trusted
    trustedInterfaces = [ "lo" ];

    # LocalSend file transfer and discovery (restricted to host physical LAN)
    allowedTCPPorts = lib.mkIf hasLocalSend [ 53317 ];
    allowedUDPPorts = lib.mkIf hasLocalSend [ 53317 ];
  }
  // lib.optionalAttrs hasGuestBridges {
    # Granular Ingress Control: Only allow DHCP (67) and DNS (53) from active guest bridges
    interfaces = bridgeInterfaceRules;

    extraInputRules = ''
      # Drop all other ingress attempts from guest bridges to host ports (LocalSend 53317, dev servers, etc.)
      iifname { ${bridgeIfs} } drop
    '';

    extraForwardRules = ''
      # Prevent guest VMs and Waydroid from probing host physical LAN (RFC1918) or cross-subnets
      iifname { ${bridgeIfs} } ip daddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 } drop
      iifname { ${bridgeIfs} } ip6 daddr { fc00::/7, fe80::/10 } drop

      # Allow guest VMs and containers to forward out to public Internet (WAN)
      iifname { ${bridgeIfs} } accept
    '';
  };
}
