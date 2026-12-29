# Custom OS

A tiny **legacy BIOS boot console** written in pure x86 assembly (NASM, 16-bit real mode).
It boots from a USB stick or a disk image, shows detailed information about the machine,
and then lets you power off the computer or hand control over to another operating system.

> Educational project. It is **not** an operating system yet: it is a boot-time
> hardware information screen with a menu. It never writes to any disk.

## Features

- Two-stage loader: `boot.asm` (512-byte stage 1) loads `stage2.asm` (16 KB) with LBA reads
- Text splash screen with a loading bar
- Hardware information screen:
  - CPU brand, vendor, family/model/stepping, thread count, feature flags, L2 cache
  - RAM size (BIOS E820 map) and video memory (VBE)
  - Machine, board, BIOS, serial number, CPU speed and RAM modules from SMBIOS
  - Attached disks, with the boot media marked
- PCI device list (vendor:device, device type, vendor name)
- Menu on the arrow keys: **Hardware (PCI)**, **Boot OS from disk**, **Change theme**, **Power off**
- Six colour themes: Default, Matrix, Synthwave, Amber, Ocean, Paper
- Live clock and an animated scanner bar
- *Boot OS from disk* starts the first other disk that has a valid MBR boot sector
- *Power off* uses ACPI (S5) and falls back to APM

## Files

| File | Purpose |
| --- | --- |
| `boot.asm` | Stage 1: loads stage 2 to `0x8000` |
| `stage2.asm` | Information screen, menu, PCI scan, power off, chainloading |
| `handoff.asm` | INT 13h disk swapping hook and control handoff |
| `testos.asm` | Tiny test "OS" for a second disk: prints a message, any key reboots |
| `build.ps1` | Builds `os.img` and `hd.img` (needs NASM) |
| `run.ps1` | Starts both images in QEMU |

## Build and run (Windows)

Requirements: [NASM](https://www.nasm.us/) and [QEMU](https://www.qemu.org/) on `PATH`
(or adjust the path in `run.ps1`).

```powershell
winget install NASM.NASM
winget install SoftwareFreedomConservancy.QEMU

cd src
powershell -ExecutionPolicy Bypass -File .\build.ps1
powershell -ExecutionPolicy Bypass -File .\run.ps1
```

Keys: `Left` / `Right` select, `Enter` confirms.

To test *Boot OS from disk*, run QEMU with both images (that is what `run.ps1` does).
The test OS prints a message, and any key reboots back into the console.

## Run on real hardware

Always try QEMU first.

1. Set the firmware to **Legacy / CSM** boot and turn **Secure Boot off**.
   Many recent laptops have no CSM, and this project cannot start on them.
2. Write `os.img` to a USB stick as a raw image
   (Rufus in **DD Image** mode, or `dd` on Linux).
   **This erases the whole stick. Double-check the target drive: writing the image
   to the wrong disk destroys its data.**
3. Boot from the stick.

## Limitations

- Legacy BIOS only (no UEFI); *Boot OS from disk* starts only systems installed in MBR mode.
- Power off depends on firmware support; on some machines it may fail.
- The interface is English only (the standard VGA font has no Cyrillic).
- Tested in QEMU; behaviour on real machines may differ.

## Roadmap

- Colour themes, PC-speaker sound, graphical splash screen
- UEFI version

## Disclaimer

Use at your own risk. The software is provided "as is", without warranty of any kind.