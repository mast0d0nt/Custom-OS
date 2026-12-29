; testos.asm - INT 13h drive swap test
bits 16
org 0x7C00

start:
    xor ax, ax
    mov ds, ax
    mov es, ax
    cld

    mov si, msg
    call print

    ; Read LBA 0 from BIOS drive 0x80
    mov ah, 0x42
    mov dl, 0x80
    mov si, dap
    int 0x13
    jc read_error

    ; Compare the disk's message with our own MBR message.
    ; Our MBR is still present at 0x7C00.
    mov si, 0x0600 + msg - 0x7C00
    mov di, msg
    mov cx, 8
    repe cmpsb
    jne wrong_disk

    mov si, success
    call print
    jmp wait_key

wrong_disk:
    mov si, failed
    call print
    jmp wait_key

read_error:
    mov si, error
    call print

wait_key:
    xor ah, ah
    int 0x16
    jmp 0xFFFF:0

print:
    lodsb
    test al, al
    jz .done
    mov ah, 0x0E
    int 0x10
    jmp print
.done:
    ret

msg     db "Test OS is running.", 0
success db 13, 10, "INT 13h SWAP: OK!", 0
failed  db 13, 10, "INT 13h SWAP: WRONG DISK!", 0
error   db 13, 10, "INT 13h READ: ERROR!", 0

align 4
dap:
    db 16, 0
    dw 1
    dw 0x0600, 0
    dq 0

times 510-($-$$) db 0
dw 0xAA55
times 1048576-($-$$) db 0
