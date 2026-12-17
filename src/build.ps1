nasm -f bin boot.asm -o boot.bin
if ($LASTEXITCODE) { throw "Помилка в boot.asm" }
nasm -f bin stage2.asm -o stage2.bin
if ($LASTEXITCODE) { throw "Помилка в stage2.asm" }

$bytes = [IO.File]::ReadAllBytes("$PWD\boot.bin") + [IO.File]::ReadAllBytes("$PWD\stage2.bin")
[Array]::Resize([ref]$bytes, 1MB)
[IO.File]::WriteAllBytes("$PWD\os.img", [byte[]]$bytes)
Write-Host "OK: os.img"

$b = New-Object byte[] 1MB
$code = [byte[]](0xB8,0x00,0xB8, 0x8E,0xC0, 0x26,0xC7,0x06,0x00,0x00,0x4F,0x2F, 0x26,0xC7,0x06,0x02,0x00,0x4B,0x2F, 0xEB,0xFE)
$code.CopyTo($b, 0)
$b[510] = 0x55; $b[511] = 0xAA
[IO.File]::WriteAllBytes("$PWD\hd.img", $b)