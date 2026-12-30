# Custom OS

A tiny **legacy BIOS boot console** written in pure x86 assembly (NASM, 16-bit real mode).
It boots from a USB stick or a disk image, shows detailed information about the machine,
and then lets you power off the computer or hand control over to another operating system.

> Educational project. It is **not** an operating system yet: it is a boot-time
> hardware information screen with a menu. It never writes to any disk.

---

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
| `testos.asm` | Minimal test OS used only in QEMU to verify INT 13h disk swapping and chainloading |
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

## Testing

### QEMU
- Successfully booted from `os.img`.
- Hardware information detection verified.
- PCI device enumeration verified.
- INT 13h disk swapping tested with `testos.asm` and `hd.img`.
- Chainloading to the test OS verified using INT 13h extensions (`AH=42h`).

### Real hardware
- Successfully booted on **Dell Inspiron 6400** (Legacy BIOS).
- CPU information detection verified.
- RAM detection verified.
- PCI device enumeration verified.

> The INT 13h disk swapping hook has been tested in QEMU. Its compatibility with different BIOS implementations and other INT 13h functions has not been fully verified.

## Limitations

- Legacy BIOS only (no UEFI); *Boot OS from disk* starts only systems installed in MBR mode.
- Power off depends on firmware support; on some machines it may fail.
- The interface is English only (the standard VGA font has no Cyrillic).
- Tested in QEMU and on a Dell Inspiron 6400; behaviour on other hardware may differ.

## Disclaimer

Use at your own risk. The software is provided "as is", without warranty of any kind.

---

## Security

There is a `_security` folder in the project structure. It contains an archive with a nested archive and an `.asc` file - digital signature. **To verify archive originality**, you can download archive **from `_security` folder**, extract a nested archive (`.7z`) and an `.asc` signature from it into a directory **selected by you** and run the following command in Bash/WSL console - first parameter is a digital signature (`.asc` file), second one is an archive (`.7z` file):
```bash
gpg --verify custom_os_archive.7z.asc custom_os_archive.7z
```

---

## License

This project is licensed under the MIT license. See the `LICENSE` file in the repository root for details.

---

*2026, author: mast0d0nt*