# Hosts

Host definitions, hardware configurations, runtime specialisations, and deployment commands for the machines in this flake.

## 1. Machine Targets

| Target                                    | Role                  | Desktop            | Hardware Profile                                         |
| :---------------------------------------- | :-------------------- | :----------------- | :------------------------------------------------------- |
| **`nixosConfigurations.minimal`**         | Primary Workstation   | Niri + `dux-shell` | Intel Tiger Lake (Iris Xe), NVMe, Lanzaboote Secure Boot |
| **`nixosConfigurations.fluid`**           | Workstation Alternate | KDE Plasma 6       | Same machine as `minimal`, running Plasma 6 Wayland      |
| **`nixosConfigurations.machine`**         | Home Server           | Headless           | Intel Pentium G2030 (Ivy Bridge), ext4 on mechanical HDD |
| **`nixosConfigurations.machine-desktop`** | Auxiliary Desktop     | KDE Plasma 6       | Same server hardware with local display enabled          |
| **`nixosConfigurations.preview`**         | Fast VM Test          | Niri               | Minimal QEMU guest for checking config changes           |
| **`nixosConfigurations.preview-full`**    | Full VM Test          | Niri               | QEMU guest with the complete package suite               |
| **`nixosConfigurations.installer`**       | Installer Media       | Unattended ISO     | Generates an automated installer image (`installer-iso`) |

## 2. Layout

```text
hosts/
├── laptop/
│   ├── configuration.nix          # Laptop host baseline and specialisation overrides
│   └── hardware-configuration.nix  # Btrfs subvolumes, swap, and hardware scan
├── machine/
│   ├── configuration.nix          # Headless server services, HDD rules, and access
│   ├── desktop.nix                # Auxiliary local KDE desktop drivers & tools
│   └── hardware-configuration.nix  # Ext4 mounts, commit intervals, and legacy driver scan
└── preview/
    └── configuration.nix          # Portable QEMU test target with dummy hardware
```

## 3. Workstation Specialisations (`laptop`)

The laptop configuration defines four specialisations (`lab` and `windows` can be switched live without a reboot; `gaming` and `gaming-xe` should be selected at boot to switch kernels and DRM drivers):

### Lab (`specialisation.lab`)

For development, virtualization, and printing workflows that would clutter the base daily driver:

- **Podman**: Rootless container engine with Docker compatibility socket and Compose.
- **Waydroid**: Android container runtime with hardware rendering (IDE/SDK live in `devshells/`).
- **Libvirt / KVM**: Full hypervisor setup with QEMU, `virt-manager`, and software TPM 2.0 (`swtpm`).
- **Printing & Scanning**: CUPS with HP plugin, SANE (`hpaio` + `sane-airscan`), Avahi discovery, and desktop GUIs.

### Windows (`specialisation.windows`)

Runs a Windows 11 guest directly off an NVMe block partition:

- **Direct Partition Mapping**: Bypasses Btrfs CoW and file-backed virtual disks by passing the physical `/dev/disk/by-partlabel/win-vm-disk` partition into QEMU.
- **Firmware**: OVMF UEFI with emulated TPM 2.0.
- **Client & Setup**: Nested KVM, `virt-viewer`, `freerdp`, and user VM workspace setup.

### Gaming (`specialisation.gaming`)

Lowers latency and strips desktop background tasks:

- **Kernel**: Switches to `linux-cachyos-bore-lto` built for `x86_64-v4`.
- **Schedulers**: Disables `scx_loader` and `bpftune` to prevent BPF scheduler preemption against game threads. Autogrouping is set to 0.
- **Stack**: Kryoto Desktop, Feral GameMode, and MangoHud overlay.
- **Driver & Tuning**: Keeps the `i915` Intel GPU driver with `init_on_alloc=0` and switches NVMe scheduling to `none`.

### Gaming Xe (`specialisation.gaming-xe`)

Inherits the `specialisation.gaming` CachyOS stack and tuning, and overrides `my.hardware.intelGpu.driver = "xe"` to bind the Intel `xe` DRM kernel module (`i915.force_probe=!9a78`, `xe.force_probe=9a78`, `xe` initrd KMS) instead of `i915`. Requires booting its bootloader entry.

## 4. Hardware Details

### Intel Tiger Lake Workstation (`hosts/laptop/`)

- **Kernel**: Upstream Zen kernel (`pkgs.linuxPackages_zen`) with interactive desktop tuning and `sched-ext` support.
- **GPU**: Iris Xe (Gen 12) on `i915` with GuC/HuC firmware (`i915.enable_guc=3`), framebuffer compression, and PSR2 Selective Update (`i915.enable_psr=2`).
- **Video & Compute**: Intel Media Driver (`iHD`), Compute Runtime (OpenCL), and Intel VPL.
- **Storage**: Btrfs with `compress=zstd:1`, `noatime`, `discard=async`, and Kyber I/O scheduler targeting 2ms read latency.
- **RAM Builds**: `/tmp` and `nix-daemon` scratch space both live in `tmpfs` (100% RAM limit, backing into 7.5 GiB zRAM swap with `zstd`). This keeps intermediate compilation artifacts out of the NVMe drive's NAND flash.

### Intel Ivy Bridge Pentium Desktop (`hosts/machine/`)

- **GPU**: Intel HD Graphics 2500 (Gen 7) using `intel-vaapi-driver` (`i965`) and Mesa Gallium (64-bit VA-API on headless server; 32-bit drivers added on `machine-desktop`).
- **Mechanical HDD Lifespan Rules**:
  - **BFQ Scheduler**: Prevents random mechanical seeks from freezing interactive shells.
  - **No Head Parking**: Enforces `hdparm -B 254 -S 0` to stop aggressive drive spindown cycles.
  - **Memory Limits**: Caps background writeback dirty memory at 64MiB (`vm.dirty_background_bytes = 67108864`) to avoid periodic multi-second I/O stalls during large file writes.
  - **zRAM Swap**: All paging stays in RAM to avoid swap thrashing on slow magnetic disks.

## 5. Operations

### First-Time Installation

1. **Partition and mount storage**:

   ```bash
   mount /dev/disk/by-label/nixos /mnt
   mkdir -p /mnt/boot
   mount /dev/disk/by-label/BOOT /mnt/boot
   ```

2. **Clone repo**:

   ```bash
   git clone https://github.com/fizzflip/.nixos-config.git /mnt/etc/nixos/config
   cd /mnt/etc/nixos/config
   ```

3. **Generate hardware scan**:

   ```bash
   nixos-generate-config --show-hardware-config --root /mnt > hosts/laptop/hardware-configuration.nix
   ```

4. **Install**:
   ```bash
   git add .
   nixos-install --flake .#minimal --root /mnt
   ```

### Routine Maintenance

#### Switch desktop environments

```bash
sudo nixos-rebuild boot --flake .#minimal    # Niri (abbr: rminimal)
sudo nixos-rebuild boot --flake .#fluid      # KDE Plasma 6 (abbr: rfluid)
```

#### Development Shells (`devshells/`)

```bash
nix develop ./devshells#flutter           # Flutter, Android SDK, and OpenCode
nix develop ./devshells#android-studio    # Android Studio, Android SDK, and OpenCode
```

#### Switch specialisations live

```bash
# Activate runtime specialisations without rebooting
sudo /run/current-system/specialisation/lab/bin/switch
sudo /run/current-system/specialisation/windows/bin/switch

# For kernel/GPU specialisations (gaming, gaming-xe), reboot and pick the entry in systemd-boot

# Return to base system
sudo /nix/var/nix/profiles/system/bin/switch-to-configuration switch
```

#### Check Secure Boot

```bash
sudo sbctl status
sudo sbctl verify
```

#### Run test VMs

```bash
nix run .#preview         # Fast minimal VM
nix run .#preview-full    # Complete desktop VM
```

#### Deploy server or build installer

```bash
sudo nixos-rebuild switch --flake .#machine
nix build .#installer-iso
```
