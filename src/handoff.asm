handoff:
    cmp byte [drv], 0x80
    je .clean
    call install_swap
    mov byte [drv], 0x80
.clean:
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
    mov dl, [drv]
    jmp 0:0x7C00

install_swap:
    mov al, [drv]
    mov [hook_target], al
    mov eax, [0x13*4]
    mov [hook_old], eax
    dec word [0x413]
    mov ax, [0x413]
    shl ax, 6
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
    pushf
    call far [cs:R(hook_old)]
    pushf
    cmp byte [cs:R(hook_ah)], 0x08
    je .done
    cmp byte [cs:R(hook_ah)], 0x15
    je .done
    mov dl, [cs:R(hook_dl)]
.done:
    popf
    sti
    retf 2
hook_old    dd 0
hook_target db 0
hook_ah     db 0
hook_dl     db 0
hook_end:
