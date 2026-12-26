# run.ps1 - start the images in QEMU (legacy BIOS mode)
# Usage: powershell -ExecutionPolicy Bypass -File .\run.ps1

# 1) QEMU from PATH, 2) default install folder, 3) a clear message
$cmd = Get-Command qemu-system-i386 -ErrorAction SilentlyContinue
if ($cmd) {
    $qemu = $cmd.Source
} else {
    $qemu = Join-Path $env:ProgramFiles "qemu\qemu-system-i386.exe"
    if (-not (Test-Path $qemu)) {
        Write-Host "QEMU not found: qemu-system-i386 is not in PATH and not in '$env:ProgramFiles\qemu'." -ForegroundColor Red
        Write-Host "Install it (winget install SoftwareFreedomConservancy.QEMU) or add its folder to PATH."
        exit 1
    }
}

if (-not (Test-Path "os.img") -or -not (Test-Path "hd.img")) {
    Write-Host "os.img / hd.img not found. Run build.ps1 first." -ForegroundColor Red
    exit 1
}

Write-Host "Using QEMU: $qemu"
# Disk 0 = Custom OS (boot media), disk 1 = test OS that "Boot OS from disk" starts
& $qemu -drive format=raw,file=os.img -drive format=raw,file=hd.img