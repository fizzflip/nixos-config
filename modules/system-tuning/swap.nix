_: {
  zramSwap = {
    enable = true;
    algorithm = "zstd"; # Uses zstd for optimal compression/speed
    memoryPercent = 100; # Maps zram 1:1 with physical RAM (8GB virtual swap) backed by zstd compression
    priority = 100; # Ensure ZRAM always takes highest priority over any disk swap
  };
  boot = {
    kernelParams = [
      "zswap.enabled=0"
      "lru_gen.enabled=7"
    ];
    kernel.sysctl = {
      "vm.swappiness" = 180; # Aggressively push cold anonymous pages to zram before evicting cache
      "vm.watermark_boost_factor" = 0; # Prevents latency spikes during memory fragmentation
      "vm.watermark_scale_factor" = 125; # Keeps the kernel from stressing out when RAM gets low
      "vm.min_free_kbytes" = 65536; # Reserve 64 MiB for atomic/order-0 kernel allocations under zram pressure
      "vm.page-cluster" = 0; # Crucial: Disables swap read-ahead
      "vm.vfs_cache_pressure" = 50; # Retain directory/inode metadata in RAM longer
      "vm.dirty_bytes" = 268435456; # 256 MiB maximum unwritten pages
      "vm.dirty_background_bytes" = 67108864; # 64 MiB background writeback trigger
      "vm.stat_interval" = 10; # Reduce VM stat timer interrupts (10s interval)
    };
  };

  # Declaratively configure Multi-Gen LRU: 1000ms minimum time-to-live prevents UI thrash lockups
  systemd.tmpfiles.rules = [
    "w /sys/kernel/mm/lru_gen/min_ttl_ms - - - - 1000"
    "w /sys/kernel/mm/lru_gen/enabled - - - - 7"
  ];
}
