# Modules

NixOS subsystem definitions, hardware abstraction layers, and declarative option contracts.

## 1. Principles

1. **Shared Baseline (`modules/base.nix`)**: Imported by every host configuration. Enforces common invariants: locales, nix daemon settings, basic CLI packages, user definitions, and session variables.
2. **Domain Separation**: Configuration is split across 11 directories by role. Each subsystem exposes toggles under the `my.*` namespace.
3. **No Upstream Leaks**: Modules do not import from `hosts/` or hardcode hostnames. Hosts compose functionality by enabling or disabling `my.*` flags.
4. **No Global Overlays**: Package modifications are either passed as inputs or resolved locally to prevent rebuilding the entire world on every flake update.

```text
modules/
├── base.nix          # Global baseline imported across all systems
├── appearance/       # Fonts, GTK themes, and GDK Pixbuf loaders
├── boot/             # Lanzaboote Secure Boot UKIs, GRUB, and Plymouth
├── core/             # Nix daemon, binary compatibility, locale, and options
├── desktop/          # Niri, KDE Plasma 6, dux-shell, and SDDM
├── hardware/         # Intel Iris Xe and Ivy Bridge drivers, HDD tuning
├── installer/        # Automated installation ISO configuration
├── packages/         # CLI tools, development runtimes, browsers, media
├── services/         # spectraNET, NextDNS, virtualization, printing, Podman
├── shell/            # Fish shell with Starship and Nu shell
├── system-tuning/    # eBPF scheduler, memory, tmpfs, swap, cgroups
└── users/            # Primary user and secondary profile definitions
```

## 2. Subsystem Notes

### Desktop Environments & Theming (`desktop/`, `appearance/`)

- **Niri (`minimal` profile)**: Dynamic scrolling Wayland compositor configured with `dux-shell` and `wallust` dynamic color schemes.
  - PAM integration for `dankshell` authentication.
  - File management via Nautilus with `ffmpegthumbnailer` and GNOME Sushi previews.
  - Core utilities: `foot` terminal, `nomacs` image viewer, and `xwayland-satellite`.
- **KDE Plasma 6 (`fluid` profile)**: Full-featured Plasma 6 desktop running on Wayland.
- **Display Manager**: `silentSDDM` themed with Catppuccin Mocha.
- **GTK Configuration**: Shared `dconf` defaults, SVG (`librsvg`) and WebP loaders, and standard base icon sets.

### Boot & System Integrity (`boot/`)

- **Lanzaboote Secure Boot**: Active on physical workstations (`my.security.secureboot.enable = true`).
  - Assembles signed Unified Kernel Images (UKIs) for systemd-boot.
  - Monitored and enrolled through `sbctl`.
- **GRUB (Fallback)**: Catppuccin Mocha themed bootloader used when Secure Boot is disabled.
- **Plymouth**: Silent UEFI ACPI BGRT boot splash screen with flicker-free transition into SDDM.

### Performance & Storage Tuning (`system-tuning/`, `hardware/`)

- **Kernel & CPU Scheduling**:
  - Stable NixOS kernel (`pkgs.linuxPackages`) by default, Zen kernel (`pkgs.linuxPackages_zen`) on `laptop`, and CachyOS BORE LTO (`x86_64-v4`) in `specialisation.gaming` with `sched-ext` support.
  - Default CPU scheduling handled by `scx_loader` running `scx_bpfland`.
  - Kernel scheduler autogrouping enabled to protect interactive desktop sessions from compile starvation.
- **Memory & Swap**:
  - 7.5 GiB physical RAM backed by 7.5 GiB zRAM swap running `zstd` with `vm.swappiness = 180`.
  - Multi-Gen LRU (MGLRU) enabled with 1000ms minimum time-to-live to prevent page thrashing.
  - EarlyOOM configured to kill runaway background processes while protecting desktop compositors and audio streams.
- **Disk Endurance & Builds**:
  - `/tmp` is mounted on `tmpfs` with `boot.tmp.tmpfsSize = "100%"`. Intermediate compiler objects and unpack files stay in memory and compress into zRAM instead of writing to NVMe NAND cells.
  - `systemd.services.nix-daemon.environment.TMPDIR` points to `/tmp`, routing builds to RAM by default. For large builds needing disk backing, `--option build-dir /var/tmp` redirects builds back to SSD storage.
  - Kyber I/O scheduler configured for NVMe with a 2ms read latency target.
  - Systemd journal throttled to a 50MB runtime memory limit with burst rate limits to stop idle disk churn.

### Security Hardening (`system-tuning/`, `services/`)

- **Firewall**: Native `nftables` backend with default-drop incoming policy and bridge isolation for virtual networks (`virbr0`, `waydroid0`).
- **Network Privacy**: Full 48-bit MAC address randomization on every connection via `iwd`.
- **System Isolation**: Kernel Self Protection (KSPP memory sanitization), default `077` umask, `0700` home directories, and blacklisted legacy protocols.
- **Authentication**: Gaze on-device facial authentication daemon (`services.gaze`) integrated with PAM for `sudo`, Polkit, and login.
- **Secrets Management**: GNOME Keyring with PAM session unlocking on desktop logins and SDDM (`my.services.secrets.enable` defaults to `desktop != "none"`).

### Nix Daemon & Community Binary Caching (`core/nix.nix`)

- **Prioritized Substituters**: Explicitly ordered system substituters spanning:
  - `cache.nixos.org` (primary upstream Hydra via nixpkgs defaults)
  - `cache.lantian.pub/lantian` (CachyOS LTO `x86_64-v4` and BORE kernels)
  - `nixpkgs-unfree.cachix.org` (pre-built unfree software omitted by Hydra)
  - `nyx-cache.chaotic.cx` (declared in `flake.nix` and `chaotic` module for `niri_git`, `mesa_git`, `mangohud_git`, `yt-dlp_git`, `mpv-vapoursynth`)
  - Standalone `devshells/flake.nix` additionally enables `nix-community.cachix.org` and `cache.numtide.com` (`opencode`).
- **Fast-Failing Resilience**: Configured with a 5-second connection timeout (`connect-timeout = 5`) and 10-second stall limit to prevent build delays during external cache network jitter.

### Binary Compatibility (`core/compat.nix`)

- **Standard Linux Binaries (`programs.nix-ld`)**: Enabled on desktop environments (`my.desktop.environment != "none"`) with graphics, Wayland, and standard glibc libraries.
- **AppImages (`programs.appimage`)**: Desktop-gated `binfmt_misc` registration routes AppImages directly to `appimage-run`.
- **FHS Chroots**: `steam-run` available on non-minimal desktop targets for foreign applications with complex directory assumptions.

### Shell, Packages & Telemetry (`shell/`, `packages/`, `services/`)

- **Fish Shell**: Two-line `starship` prompt with terminal palette integration. Custom abbreviations (`shellAbbrs`): global (`ll`, `la`, `lt`, `edit`, `nconf`, `nclean`, `nlog`, `nfmt`, `ncheck`), laptop (`rfluid`, `rminimal`, `ufluid`, `uminimal`), and server (`rmachine`, `umachine`).
- **System Monitoring**: Rockbottom (`rb` anomaly analyzer), `btop`, `htop`, `fastfetch`, and `powertop`.
- **Network Telemetry**: spectraNET eBPF real-time monitor (`snetd`) tracking per-socket traffic and IP reputation, paired with `snet` CLI and GUI.
- **Desktop Applications**: ArtCraft suite (PdfCraft, WordCraft, DeckCraft, GridCraft, PhotoCraft), Zed, `antigravity-cli` (`agy`), Helium Browser, Mullvad Browser, Bitchord, OpenTubeX, `mpv-vapoursynth`, and Foliate.

## 3. Options Reference

Primary user switches declared in `modules/core/options.nix` and subsystem modules:

| Option                                      | Type      | Default                          | Description                                                        |
| :------------------------------------------ | :-------- | :------------------------------- | :----------------------------------------------------------------- |
| `my.user.name`                              | `string`  | _required_                       | Primary system username.                                           |
| `my.user.shell`                             | `package` | `pkgs.fish`                      | Default user shell.                                                |
| `my.user.authorizedKeys`                    | `listOf`  | `[ ]`                            | Verbatim SSH public keys for the primary user.                     |
| `my.user.authorizedKeyFiles`                | `listOf`  | `[ ]`                            | Paths to SSH authorized key files for the primary user.            |
| `my.user.hashedPasswordFile`                | `nullOr`  | `null`                           | Path to hashed password file (set explicitly on hosts).            |
| `my.user.extraGroups`                       | `listOf`  | `["networkmanager" "wheel"]`     | Base extra groups (`peripherals`/`printing`/`lab` append more).    |
| `my.configPath`                             | `string`  | `"~/.nixos-config"`              | Path to local NixOS config checkout for shell abbreviations.       |
| `my.desktop.environment`                    | `enum`    | `"none"`                         | Desktop session (`"niri"`, `"kde"`, `"gnome"`, or `"none"`).       |
| `my.packages.minimal`                       | `bool`    | `false`                          | Omits heavy IDEs, browsers, media, Nix LSPs, and Flatpaks.         |
| `my.packages.artcraft.enable`               | `bool`    | `desktop != "none" && !minimal`  | ArtCraft applications (`deckcraft`..`wordcraft`) from nixpkgs.     |
| `my.packages.gaming.enable`                 | `bool`    | `false`                          | Kryoto Desktop launcher, GameMode, and MangoHud.                   |
| `my.security.secureboot.enable`             | `bool`    | `false`                          | Lanzaboote UEFI Secure Boot UKIs (`sbctl`, `tpm2-tools`).          |
| `my.hardware.intelGpu.enable`               | `bool`    | `false`                          | Intel Gen 11/12 GPU drivers, `chaotic.mesa-git`, and early KMS.    |
| `my.hardware.intelGpu.driver`               | `enum`    | `"i915"`                         | Intel kernel driver (`"i915"` or `"xe"`).                          |
| `my.hardware.intelGpu.pciId`                | `string`  | `"9a78"`                         | PCI device ID for `xe`/`i915` `force_probe` parameters.            |
| `my.hardware.intelGpu.psrMode`              | `enum`    | `1`                              | i915 Panel Self-Refresh mode (`-1`, `0`, `1`, `2`).                |
| `my.hardware.ivyBridgeGpu.enable`           | `bool`    | `false`                          | Intel Ivy Bridge Gen7 HD 2500 VA-API drivers (`i965`).             |
| `my.hardware.peripherals.enable`            | `bool`    | `false`                          | DDC/CI `i2c` access, `i2c`/`input` groups, and USB mouse quirks.   |
| `my.hardware.rotationalHdd.enable`          | `bool`    | `false`                          | Mechanical HDD wear tuning: SATA ALPM `max_performance`, volatile journald. |
| `my.hardware.powerManagement.enable`        | `bool`    | `false`                          | Laptop power profiles, dynamic `thermald`, `tuned`, PCI/ASPM PM.   |
| `my.services.bluetooth.enable`              | `bool`    | `false`                          | Bluetooth stack and WirePlumber BT audio integration.              |
| `my.services.podman.enable`                 | `bool`    | `false`                          | Rootless Podman container engine, Docker compat, and Compose.      |
| `my.services.ssh.enable`                    | `bool`    | `false`                          | OpenSSH daemon (`sshd`) and host-aware SSH client defaults.        |
| `my.services.sunshine.enable`               | `bool`    | `false`                          | Sunshine game and desktop streaming server (`forceVirtualDisplay`).|
| `my.services.jellyfin.enable`               | `bool`    | `false`                          | Jellyfin media server (`mediaDir`, VA-API hardware transcoding).   |
| `my.services.avahi.enable`                  | `bool`    | `false`                          | Avahi mDNS daemon for local `.local` resolution and discovery.     |
| `my.services.secrets.enable`                | `bool`    | `desktop != "none"`              | GNOME Keyring Secret Service with PAM unlock and portal integration.|
| `my.services.nextdns.enable`                | `bool`    | `false`                          | Encrypted NextDNS resolver (`configFile`, `profile`, privacy flags).|
| `my.services.gaze.enable`                   | `bool`    | `false`                          | Gaze biometric facial authentication daemon and GUI.               |
| `my.services.spectranet.enable`             | `bool`    | `false`                          | spectraNET eBPF network monitor (`daemon`, `interval`, `metricsAddress`).|
| `my.services.printing.enable`               | `bool`    | `false`                          | CUPS print daemon, SANE scanning, Avahi discovery, and GUIs.       |
| `my.services.flatpaks.enable`               | `bool`    | `false`                          | Declarative Flatpak application and runtime management.            |
| `my.services.dedup.enable`                  | `bool`    | `false`                          | Scheduled Btrfs extent deduplication via `duperemove`.             |
| `my.services.android.enable`                | `bool`    | `false`                          | Waydroid container runtime (devshells in `devshells/flake.nix`).   |
| `my.services.virtualisation.enable`         | `bool`    | `false`                          | Libvirt/KVM virtualization stack with QEMU and SWTPM.              |
| `my.services.virtualisation.windows.enable` | `bool`    | `false`                          | Windows guest VM support (`virt-viewer`, nested KVM, raw disk udev).|
| `my.users.nini.enable`                      | `bool`    | `false`                          | Secondary user profile `nini` (`hashedPasswordFile`).              |

## 4. Code Quality & Testing

```bash
# Format codebase (nixfmt, statix, deadnix, shfmt)
nix fmt

# Evaluate and check all flake outputs
nix flake check
```
