; handoff.asm - component: hand the machine over to a real OS on another disk
; Included by stage2.asm. Entered with: [drv] = BIOS drive whose MBR is at 0x7C00.
;
; Most operating systems expect to live on the first hard disk (0x80). We boot
; from 0x80 ourselves, so a small resident INT 13h hook swaps 0x80 <-> [drv].

handoff:
    cmp byte [drv], 0x80        ; already the first disk (e.g. floppy boot)
    je .clean
    call install_swap
    mov byte [drv], 0x80
.clean:                         ; give the new OS a predictable CPU state
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    cli
    mov ss, ax
    mov sp, 0x7C00
    sti
    cld
    mov dl, [drv]               ; BIOS drive number for the boot sector
    jmp 0:0x7C00

; reserve 1 KB of conventional memory and move the hook there
install_swap:
    mov al, [drv]
    mov [hook_target], al
    mov eax, [0x13*4]           ; original INT 13h vector
    mov [hook_old], eax
    dec word [0x413]            ; BIOS data area: base memory size in KB
    mov ax, [0x413]
    shl ax, 6                   ; KB -> segment
    mov es, ax
    mov si, hook_start
    xor di, di
    mov cx, hook_end - hook_start
    cld
    rep movsb
    cli
    mov word [0x13*4], 0
    mov [0x13*4+2], es
    sti
    ret

; ---------- resident part: runs at offset 0 of its own segment ----------
%define R(label) (label - hook_start)

hook_start:
    mov [cs:R(hook_ah)], ah
    mov [cs:R(hook_dl)], dl
    cmp dl, 0x80
    jne .other
    mov dl, [cs:R(hook_target)]
    jmp .call
.other:
    cmp dl, [cs:R(hook_target)]
    jne .call
    mov dl, 0x80
.call:
    pushf                       ; emulate INT: the old handler ends with IRET
    call far [cs:R(hook_old)]
    pushf
    cmp byte [cs:R(hook_ah)], 0x08  ; these two return data in DL
    je .done
    cmp byte [cs:R(hook_ah)], 0x15
    je .done
    mov dl, [cs:R(hook_dl)]
.done:
    popf
    sti
    retf 2                      ; keep the flags (CF = error) from the BIOS
hook_old    dd 0
hook_target db 0
hook_ah     db 0
hook_dl     db 0
hook_end:
