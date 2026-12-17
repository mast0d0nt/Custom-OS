; boot.asm - stage 1 (512 bytes): load stage 2 to 0x8000
bits 16
org 0x7C00
STAGE2_SECTORS equ 32

    jmp 0:start
start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    sti
    cld
    mov [0x500], dl             ; remember boot drive

    mov ah, 0x42                ; extended (LBA) read
    mov si, dap
    int 0x13
    jc fail
    jmp 0:0x8000
fail:
    mov si, msg
.p: lodsb
    test al, al
    jz .h
    mov ah, 0x0E
    int 0x10
    jmp .p
.h: hlt
    jmp .h

msg db "Disk read error", 0
align 4
dap: db 16, 0
     dw STAGE2_SECTORS
     dw 0x8000, 0
     dq 1

times 446-($-$$) db 0
; dummy partition entry: some BIOSes refuse to boot USB without it
db 0x80, 0, 2, 0, 0x7F, 0, 33, 0
dd 1, STAGE2_SECTORS
times 510-($-$$) db 0
dw 0xAA55
