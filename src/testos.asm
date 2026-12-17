; testos.asm - tiny test "OS" for the second disk: any key reboots
bits 16
org 0x7C00
    xor ax, ax
    mov ds, ax
    mov si, msg
    cld
.p: lodsb
    test al, al
    jz .k
    mov ah, 0x0E
    int 0x10
    jmp .p
.k: xor ax, ax
    int 0x16                    ; wait for a key
    jmp 0xFFFF:0                ; reboot
msg db "Test OS is running. Press any key to reboot.", 0
times 510-($-$$) db 0
dw 0xAA55
times 1048576-($-$$) db 0