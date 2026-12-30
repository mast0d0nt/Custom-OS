$ErrorActionPreference = "Stop"

nasm -f bin boot.asm -o boot.bin
if ($LASTEXITCODE) { throw "Error in boot.asm" }
nasm -f bin stage2.asm -o stage2.bin
if ($LASTEXITCODE) { throw "Error in stage2.asm" }
nasm -f bin testos.asm -o hd.img
if ($LASTEXITCODE) { throw "Error in testos.asm" }

$bytes = [IO.File]::ReadAllBytes("$PWD\boot.bin") + [IO.File]::ReadAllBytes("$PWD\stage2.bin")
[Array]::Resize([ref]$bytes, 1MB)
[IO.File]::WriteAllBytes("$PWD\os.img", [byte[]]$bytes)
Write-Host "OK: os.img, hd.img"