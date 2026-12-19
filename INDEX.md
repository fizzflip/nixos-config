<table>
<tr>
<td width="50%" valign="top">

<div align="center">

#### [`hosts/`](hosts/README.md)

Machine profiles and deployment targets.

</div>

- **`laptop`**: Tiger Lake i5 with Iris Xe. Runs `minimal` (Niri + `dux-shell`) or `fluid` (KDE Plasma 6).
- **`machine`**: Ivy Bridge Pentium G2030 server with ext4 and rotational HDD wear protections.
- **`preview`**: Local QEMU VM targets (`preview`, `preview-full`) for testing changes before hardware rebuilds.
- **`installer`**: Generates a bootable unattended installation ISO (`installer-iso`).
- **Specialisations**: `lab` (VMs/Waydroid), `windows` (direct NVMe passthrough), `gaming` (CachyOS BORE kernel on `i915`), and `gaming-xe` (CachyOS BORE kernel on `xe`).

</td>

<td width="50%" valign="top">

<div align="center">

#### [`modules/`](modules/README.md)

Subsystem implementation and options.

</div>

- **Subsystem Domains**: 11 domain folders tied together by `base.nix`.
- **System Tuning**: Stable NixOS / Zen / CachyOS kernels, `scx_bpfland` eBPF scheduling, Kyber NVMe I/O, and tmpfs RAM builds with zRAM.
- **Security & Secrets**: Lanzaboote UKI Secure Boot, strict `nftables` rules, and PAM-unlocked secrets on desktop targets.
- **Desktop Binary Compatibility**: `programs.nix-ld`, AppImage `binfmt_misc`, and `steam-run` gated to desktop environments.
- **Declarative Options**: Reference table for every toggle in the `my.*` namespace.

</td>
</tr>
</table>
