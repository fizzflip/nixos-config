{
  config,
  inputs,
  lib,
  ...
}:
{
  nix = {
    # Distributed builds disabled by default on clients; enabled on hosts desiring offloading
    distributedBuilds = lib.mkDefault false;

    # Isolate compilation threads to background scheduling to prevent GUI starvation
    daemonCPUSchedPolicy = "batch";
    daemonIOSchedClass = "best-effort";
    daemonIOSchedPriority = 7;

    # Background weekly batch deduplication to avoid inline build/rebuild latency
    optimise = {
      automatic = true;
      dates = [ "weekly" ];
    };

    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
        "auto-allocate-uids"
        "cgroups"
      ];
      trusted-users = [
        "root"
        config.my.user.name
      ];
      substituters = [
        # Queried after upstream cache.nixos.org (default priority 40)
        "https://cache.lantian.pub/lantian?priority=50"
        "https://nixpkgs-unfree.cachix.org?priority=60"
      ];
      trusted-public-keys = [
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
        "nixpkgs-unfree.cachix.org-1:hqvoInulhbV4nJ9yJOEr+4wxhDV4xq2d1DK7S6Nj6rs="
      ];

      # Store optimization & pure flake registry policy
      auto-optimise-store = false;
      flake-registry = ""; # Prevents fetching global flake-registry.json over the network
      keep-outputs = false;
      keep-derivations = false;

      # Concurrency tuning for 2 physical cores / 4 threads and 8GB RAM
      # Serializes package derivations to prevent RAM explosion while compiling with all 4 threads
      max-jobs = lib.mkDefault 1;
      cores = lib.mkDefault 4;

      # Optimize binary cache network downloads safely for memory-constrained hardware
      download-buffer-size = 33554432; # 32 MiB buffer for high-bandwidth chunk downloads
      tarball-ttl = 604800; # 7 days
      warn-dirty = false;
      use-xdg-base-directories = true;
      log-lines = 50;
      max-build-log-size = 104857600; # 100 MiB cap against runaway build logs
      min-free = 5 * 1024 * 1024 * 1024; # Trigger GC if free space drops below 5 GiB during builds
      max-free = 15 * 1024 * 1024 * 1024; # Free up to 15 GiB when triggered
      keep-going = true; # Continue building independent derivations after a failure
      http3 = true; # Enable HTTP/3 QUIC transport for binary cache downloads
      auto-allocate-uids = true;
      use-cgroups = true;
      sandbox = true;
      http-connections = 25; # Balanced parallel HTTP connection pool
      connect-timeout = 5; # Fast failure on unreachable mirrors
      stalled-download-timeout = 10;
      builders-use-substitutes = lib.mkDefault true;

      # Machine capabilities for package selection
      system-features = [
        "nixos-test"
        "benchmark"
        "big-parallel"
        "kvm"
      ];
    };

    # Pin nixpkgs registry and NIX_PATH to active flake input to make `nix run/shell nixpkgs#...` instant
    registry.nixpkgs.flake = inputs.nixpkgs;
    nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];

    # Pure flake setup without legacy channel state drift
    channel.enable = false;
  };

  # Cage nix-daemon into background slice with memory ceilings to protect desktop responsiveness.
  # Builds execute in /tmp (tmpfs) to eliminate NVMe wear; hosts may lower limits if RAM-constrained.
  systemd.services.nix-daemon = {
    environment.TMPDIR = "/tmp";
    serviceConfig = {
      Slice = "background.slice";
      Nice = 19;
      MemoryHigh = lib.mkDefault "5500M";
      MemoryMax = lib.mkDefault "7000M";
    };
  };
}
