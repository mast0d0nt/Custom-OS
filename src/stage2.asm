; stage2.asm - system info screen + menu (16-bit real mode)
bits 16
cpu 586
org 0x8000

BOOT_DRV equ 0x500
BUF      equ 0x0600             ; scratch buffer (1 KB)

start:
    mov ax, 0x0003              ; 80x25 text
    int 0x10
    mov ah, 0x01                ; hide cursor
    mov cx, 0x2607
    int 0x10
    mov ax, 0xB800
    mov es, ax
    call enable_a20
    call apply_theme

    call splash
draw_info:
    mov si, s_title
    call frame
    ; ---- CPU ----
    mov dx, 0x0202
    mov si, s_cpu
    call label
    mov eax, 0x80000000
    cpuid
    cmp eax, 0x80000004
    jb .nobrand
    mov di, BUF
    mov ebp, 0x80000002
.brand:
    mov eax, ebp
    cpuid
    call store4
    inc ebp
    cmp ebp, 0x80000004
    jbe .brand
    mov byte [BUF+48], 0
    mov si, BUF
    call print
.nobrand:
    mov dx, 0x0302
    mov si, s_vendor
    call label
    xor eax, eax
    cpuid
    mov [BUF], ebx
    mov [BUF+4], edx
    mov [BUF+8], ecx
    mov byte [BUF+12], 0
    mov si, BUF
    call print
    mov eax, 1
    cpuid
    mov [sig], eax
    mov [feat_c], ecx
    mov [feat_d], edx
    shr ebx, 16
    movzx eax, bl
    test eax, eax
    jnz .th
    inc eax
.th: mov [threads], eax
    mov si, s_family
    call print
    mov eax, [sig]
    shr eax, 8
    and eax, 15
    cmp al, 15
    jne .fam
    mov ebx, [sig]
    shr ebx, 20
    and ebx, 0xFF
    add eax, ebx
.fam:
    call print_dec
    mov si, s_model
    call print
    mov eax, [sig]
    shr eax, 4
    and eax, 15
    mov ebx, [sig]
    shr ebx, 12
    and ebx, 0xF0
    or eax, ebx
    call print_dec
    mov si, s_step
    call print
    mov eax, [sig]
    and eax, 15
    call print_dec
    mov si, s_threads
    call print
    mov eax, [threads]
    call print_dec

    mov dx, 0x0402
    mov si, s_feat
    call label
    mov di, features
.f: mov si, [di]
    test si, si
    jz .fd
    mov ebp, [feat_d]
    cmp byte [di+2], 0
    je .f1
    mov ebp, [feat_c]
    cmp byte [di+2], 1
    je .f1
    push di
    mov eax, 0x80000001
    cpuid
    mov ebp, edx
    pop di
.f1:
    movzx eax, byte [di+3]
    bt ebp, eax
    jnc .f2
    call print
.f2:
    add di, 4
    jmp .f
.fd:
    mov dx, 0x0502
    mov si, s_cache
    call label
    mov eax, 0x80000000
    cpuid
    cmp eax, 0x80000006
    jb .nc
    mov eax, 0x80000006
    cpuid
    shr ecx, 16
    movzx eax, cx
    call print_dec
    mov si, s_kb
    call print
.nc:

    ; ---- RAM (E820) ----
    mov dx, 0x0602
    mov si, s_ram
    call label
    xor ebx, ebx
    xor ebp, ebp                ; usable KB
    push es
    xor ax, ax
    mov es, ax
.e: mov eax, 0xE820
    mov edx, 0x534D4150
    mov ecx, 20
    mov di, BUF
    int 0x15
    jc .ed
    cmp dword [BUF+16], 1
    jne .en
    mov eax, [BUF+8]
    mov edx, [BUF+12]
    shrd eax, edx, 10
    add ebp, eax
.en:
    test ebx, ebx
    jnz .e
.ed:
    pop es
    mov eax, ebp
    shr eax, 10
    call print_dec
    mov si, s_mb
    call print

    ; ---- video memory (VBE) ----
    mov dx, 0x0702
    mov si, s_video
    call label
    push es
    xor ax, ax
    mov es, ax
    mov di, BUF
    mov dword [BUF], 'VBE2'
    mov ax, 0x4F00
    int 0x10
    pop es
    cmp ax, 0x004F
    jne .novbe
    movzx eax, word [BUF+18]    ; in 64 KB blocks
    shr eax, 4
    call print_dec
    mov si, s_mbv
    call print
.novbe:

    ; ---- SMBIOS: machine and BIOS ----
    call smbios

    ; ---- disks ----
    mov dx, 0x0E02
    mov si, s_disks
    call label
    mov byte [drv], 0x80
    mov byte [row], 15
.d: mov word [BUF], 30
    mov ah, 0x48
    mov dl, [drv]
    mov si, BUF
    int 0x13
    jc .dn
    mov dh, [row]
    mov dl, 4
    call gotoxy
    mov si, s_disk
    call print
    movzx eax, byte [drv]
    sub al, 0x80
    call print_dec
    mov si, s_colon
    call print
    mov eax, [BUF+16]           ; total sectors
    mov edx, [BUF+20]
    movzx ecx, word [BUF+24]    ; bytes per sector
    mul ecx
    mov ecx, 1000000
    cmp edx, ecx
    jae .dn
    div ecx                     ; -> MB
    call print_dec
    mov si, s_mb
    call print
    mov al, [drv]
    cmp al, [BOOT_DRV]
    jne .nb
    mov si, s_bootd
    call print
.nb:
    inc byte [row]
.dn:
    inc byte [drv]
    cmp byte [drv], 0x83
    jb .d

menu_start:
    mov word [pos], 0
    mov word [step], 1
    call draw_menu
main:
    call clock
    ; scanner bar, row 20
    mov di, 20*160 + 20*2
    mov cx, 40
    mov ax, 0x08C4
    rep stosw
    mov bx, [pos]
    add bx, bx
    mov word [es:20*160+20*2+bx], 0x0BDB
    mov ax, [pos]
    add ax, [step]
    mov [pos], ax
    cmp ax, 39
    je .rev
    test ax, ax
    jnz .w
.rev:
    neg word [step]
.w: hlt                         ; sleep until next timer tick
    mov ah, 0x01
    int 0x16
    jz main
    xor ax, ax
    int 0x16
    cmp ah, 0x4B                ; left arrow
    je .left
    cmp ah, 0x4D                ; right arrow
    je .right
    cmp al, 13                  ; Enter
    jne main
    mov al, [sel]
    cmp al, 0
    je toggle
    cmp al, 1
    je chainload
    cmp al, 2
    je change_theme
    jmp poweroff
.left:
    cmp byte [sel], 0
    je main
    dec byte [sel]
    call draw_menu
    jmp main
.right:
    cmp byte [sel], 3
    je main
    inc byte [sel]
    call draw_menu
    jmp main

toggle:
    xor byte [page], 1
    jz draw_info
    mov si, s_title2
    call frame
    call pci_list
    jmp menu_start

draw_menu:
    mov byte [n], 0
.l: movzx bx, byte [n]
    mov al, bl
    mov bl, 0x07
    cmp al, [sel]
    jne .c
    mov bl, 0x70                ; highlighted
.c: movzx di, al
    add di, di
    mov si, [items+di]
    test al, al
    jnz .t
    cmp byte [page], 0
    je .t
    mov si, s_back
.t: shr di, 1
    mov dl, [cols+di]
    mov dh, 22
    call puts_at
    inc byte [n]
    cmp byte [n], 4
    jb .l
    mov dx, 0x0002              ; theme name in the title bar
    mov bl, 0x1F
    mov si, s_tlabel
    call puts_at
    movzx bx, byte [theme]
    add bx, bx
    mov si, [theme_names+bx]
    mov dx, 0x0009
    mov bl, 0x1F
    jmp puts_at

change_theme:
    inc byte [theme]
    cmp byte [theme], THEME_COUNT
    jb .a
    mov byte [theme], 0
.a: call apply_theme
    call draw_menu              ; refresh the theme name
    jmp main

apply_theme:                    ; recolour the screen through the VGA DAC
    pusha
    push es
    xor ax, ax
    mov es, ax
    mov dx, pal_ident
    mov ax, 0x1002              ; attribute n -> DAC register n
    int 0x10
    movzx ax, byte [theme]
    imul ax, THEME_SIZE
    mov si, themes
    add si, ax
    mov di, theme_idx
.c: movzx bx, byte [di]         ; DAC register to set
    mov dh, [si]                ; red
    mov ch, [si+1]              ; green
    mov cl, [si+2]              ; blue
    mov ax, 0x1010
    int 0x10
    add si, 3
    inc di
    cmp di, theme_idx + 9
    jb .c
    pop es
    popa
    ret

splash:
    mov si, logo
    mov dh, 8
.l: mov dl, 15
    mov bl, 0x0B
    call puts_at                ; si is preserved
.e: inc si
    cmp byte [si-1], 0
    jne .e
    inc dh
    cmp byte [si], 0
    jne .l
    mov dx, 0x101A
    call gotoxy
    mov cx, 28
.bar:
    mov al, 0xDB
    mov byte [attr], 0x03
    call putc
    hlt
    loop .bar
    mov byte [attr], 0x07
    ret

frame:                          ; si = title
    push si
    xor di, di
    mov ax, 0x0720
    mov cx, 2000
    rep stosw
    mov ax, 0x1F20
    xor di, di
    mov cx, 80
    rep stosw
    pop si
    mov dx, 0x001C
    mov bl, 0x1F
    call puts_at
    ; box: rows 1..19
    mov ax, 0x03CD
    mov di, 160+2
    mov cx, 78
    rep stosw
    mov di, 19*160+2
    mov cx, 78
    rep stosw
    mov ax, 0x03BA
    mov di, 2*160
    mov cx, 17
.v: mov [es:di], ax
    mov [es:di+158], ax
    add di, 160
    loop .v
    mov word [es:160], 0x03C9
    mov word [es:160+158], 0x03BB
    mov word [es:19*160], 0x03C8
    mov word [es:19*160+158], 0x03BC
    ret

; PCI scan, configuration space is only read
pci_list:
    mov dx, 0x0202
    mov si, s_pcih
    call label
    mov byte [row], 3
    xor ebp, ebp                ; bus:dev:func
.n: mov eax, ebp
    shl eax, 8
    or eax, 0x80000000
    mov ebx, eax
    call pci_read
    cmp ax, 0xFFFF
    je .skip
    mov [sig], eax              ; vendor/device
    mov eax, ebx
    or al, 8
    call pci_read
    shr eax, 24
    mov [threads], eax          ; class
    mov dh, [row]
    mov dl, 3
    call gotoxy
    mov ax, [sig]
    call hex4
    mov al, ':'
    call putc
    mov ax, [sig+2]
    call hex4
    mov al, ' '
    call putc
    mov al, ' '
    call putc
    mov bx, [threads]
    cmp bx, 13
    jbe .k
    xor bx, bx
.k: add bx, bx
    mov si, [classes+bx]
    call print
    mov dh, [row]               ; vendor name column
    mov dl, 40
    call gotoxy
    mov di, vendors
.vn: mov ax, [di]
    test ax, ax
    jz .vd
    cmp ax, [sig]
    je .vf
    add di, 4
    jmp .vn
.vf: mov si, [di+2]
    call print
.vd:
    inc byte [row]
    cmp byte [row], 19
    jae .done
.skip:
    inc ebp
    cmp ebp, 0x10000
    jb .n
.done:
    ret

pci_read:                       ; eax = address -> eax = value
    mov dx, 0xCF8
    out dx, eax
    mov dx, 0xCFC
    in eax, dx
    ret

hex4:
    mov cx, 4
.l: rol ax, 4
    push ax
    and al, 15
    add al, '0'
    cmp al, '9'
    jbe .p
    add al, 7
.p: call putc
    pop ax
    loop .l
    ret

; ================= actions =================
chainload:
    mov byte [drv], 0x80
.n: mov al, [drv]
    cmp al, [BOOT_DRV]
    je .skip
    mov ah, 0x42
    mov dl, al
    mov si, dap
    int 0x13
    jc .skip
    cmp word [0x7DFE], 0xAA55
    jne .skip
    mov ax, 0x0003
    int 0x10
    xor ax, ax
    mov es, ax
    mov dl, [drv]
    jmp 0:0x7C00
.skip:
    inc byte [drv]
    cmp byte [drv], 0x84
    jb .n
    ; our stage 1 at 0x7C00 may be overwritten now; that is fine
    mov dx, 0x1802
    mov bl, 0x0C
    mov si, s_noos
    call puts_at
    jmp main

poweroff:
    call acpi_off               ; 1) ACPI S5
    mov ax, 0x5301              ; 2) APM
    xor bx, bx
    int 0x15
    mov ax, 0x530E
    xor bx, bx
    mov cx, 0x0102
    int 0x15
    mov ax, 0x5307
    mov bx, 1
    mov cx, 3
    int 0x15
    mov dx, 0x1802
    mov bl, 0x0C
    mov si, s_nooff
    call puts_at
    jmp main

; ACPI: RSDP -> RSDT -> FADT -> DSDT -> \_S5
acpi_off:
    call unreal
    mov esi, 0xE0000
.r: cmp dword [fs:esi], 'RSD '
    jne .rn
    cmp dword [fs:esi+4], 'PTR '
    je .found
.rn:
    add esi, 16
    cmp esi, 0x100000
    jb .r
    ret
.found:
    mov esi, [fs:esi+16]        ; RSDT
    mov ecx, [fs:esi+4]
    sub ecx, 36
    shr ecx, 2
    jz .x
    add esi, 36
.t: mov edi, [fs:esi]
    cmp dword [fs:edi], 'FACP'
    je .fadt
    add esi, 4
    dec ecx
    jnz .t
.x: ret
.fadt:
    mov esi, [fs:edi+40]        ; DSDT
    mov ecx, [fs:esi+4]
    add ecx, esi
    add esi, 36
.s: cmp esi, ecx
    jae .x
    cmp dword [fs:esi], '_S5_'
    je .s5
    inc esi
    jmp .s
.s5:
    cmp byte [fs:esi+4], 0x12   ; PackageOp
    jne .x
    mov al, [fs:esi+5]          ; PkgLength
    shr al, 6
    movzx eax, al
    lea esi, [esi+eax+7]        ; first element
    call aml_byte
    mov bl, al                  ; SLP_TYPa
    call aml_byte
    mov bh, al                  ; SLP_TYPb
    ; enable ACPI mode if needed
    mov edx, [fs:edi+64]        ; PM1a_CNT
    in ax, dx
    test ax, 1
    jnz .go
    mov al, [fs:edi+52]         ; ACPI_ENABLE
    mov edx, [fs:edi+48]        ; SMI_CMD
    test edx, edx
    jz .go
    out dx, al
    mov cx, 40
.wt: hlt
    loop .wt
.go:
    movzx ax, bl
    shl ax, 10
    or ax, 0x2000               ; SLP_EN
    mov edx, [fs:edi+64]
    out dx, ax
    mov edx, [fs:edi+68]        ; PM1b_CNT
    test edx, edx
    jz .wd
    movzx ax, bh
    shl ax, 10
    or ax, 0x2000
    out dx, ax
.wd: hlt
    hlt
    ret

aml_byte:                       ; read AML integer at fs:esi -> al
    mov al, [fs:esi]
    inc esi
    cmp al, 0x0A                ; BytePrefix
    jne .r
    mov al, [fs:esi]
    inc esi
.r: ret

; ================= SMBIOS =================
smbios:
    mov byte [mods], 0
    call unreal
    mov esi, 0xF0000
.f: cmp dword [fs:esi], '_SM_'
    je .ok
    cmp dword [fs:esi], '_SM3'
    je .ok3
    add esi, 16
    cmp esi, 0x100000
    jb .f
    ret
.ok3:                           ; SMBIOS 3.x entry point
    mov ebp, [fs:esi+0x10]
    mov cx, 512
    jmp .st
.ok:
    mov ebp, [fs:esi+0x18]      ; table address
    movzx ecx, word [fs:esi+0x1C]
.st: test cx, cx
    jz .x
    mov al, [fs:ebp]
    cmp al, 127
    je .x
    push cx
    cmp al, 0
    jne .n0
    mov dx, 0x0B02
    mov si, s_bios
    call label
    mov al, [fs:ebp+4]
    call smstr
    mov al, ' '
    call putc
    mov al, [fs:ebp+5]
    call smstr
.n0:
    cmp byte [fs:ebp], 1
    jne .n1
    mov dx, 0x0902
    mov si, s_pc
    call label
    mov al, [fs:ebp+4]
    call smstr
    mov al, ' '
    call putc
    mov al, [fs:ebp+5]
    call smstr
    mov dx, 0x0A02
    mov si, s_serial
    call label
    mov al, [fs:ebp+7]
    call smstr
.n1:
    cmp byte [fs:ebp], 2        ; baseboard
    jne .n2
    mov dx, 0x0C02
    mov si, s_board
    call label
    mov al, [fs:ebp+4]
    call smstr
    mov al, ' '
    call putc
    mov al, [fs:ebp+5]
    call smstr
.n2:
    cmp byte [fs:ebp], 4        ; processor
    jne .n3
    mov dx, 0x0802
    mov si, s_mhz
    call label
    movzx eax, word [fs:ebp+0x16]
    call print_dec
    mov si, s_unit
    call print
.n3:
    cmp byte [fs:ebp], 17       ; memory device
    jne .n4
    cmp word [fs:ebp+12], 0     ; empty slot
    je .n4
    cmp byte [mods], 3
    jae .n4
    mov dh, [mods]
    add dh, 15
    mov dl, 42
    call gotoxy
    mov si, s_mod
    call print
    movzx eax, word [fs:ebp+12]
    cmp ax, 0x7FFF
    jae .n4
    call print_dec
    mov si, s_mb
    call print
    inc byte [mods]
.n4:
    pop cx
    movzx eax, byte [fs:ebp+1]
    add ebp, eax
.skip:                          ; strings end with double zero
    cmp word [fs:ebp], 0
    je .sd
    inc ebp
    jmp .skip
.sd:
    add ebp, 2
    dec cx
    jmp .st
.x: ret

smstr:                          ; print string #al of structure at ebp
    test al, al
    jz .r
    mov bh, al
    movzx esi, byte [fs:ebp+1]
    add esi, ebp
.n: dec bh
    jz .p
.s: cmp byte [fs:esi], 0
    je .e
    inc esi
    jmp .s
.e: inc esi
    jmp .n
.p: mov al, [fs:esi]
    test al, al
    jz .r
    call putc
    inc esi
    jmp .p
.r: ret

; ================= helpers =================
enable_a20:
    mov ax, 0x2401
    int 0x15
    in al, 0x92
    or al, 2
    and al, 0xFE
    out 0x92, al
    ret

unreal:                         ; give FS a 4 GB limit
    cli
    lgdt [gdtr]
    mov eax, cr0
    or al, 1
    mov cr0, eax
    jmp $+2
    mov bx, 8
    mov fs, bx
    and al, 0xFE
    mov cr0, eax
    jmp $+2
    xor bx, bx
    mov fs, bx
    sti
    ret

clock:                          ; CMOS time, top right
    mov ah, 0x02
    int 0x1A
    jc .r
    push dx
    mov dx, 0x0046
    call gotoxy
    mov byte [attr], 0x1F
    mov al, ch
    call bcd
    mov al, ':'
    call putc
    mov al, cl
    call bcd
    mov al, ':'
    call putc
    pop dx
    mov al, dh
    call bcd
    mov byte [attr], 0x07
.r: ret

bcd:
    push ax
    shr al, 4
    add al, '0'
    call putc
    pop ax
    and al, 15
    add al, '0'
    jmp putc

gotoxy:                         ; dh=row, dl=column
    push ax
    push bx
    movzx ax, dh
    imul ax, 80
    movzx bx, dl
    add ax, bx
    add ax, ax
    mov [cur], ax
    pop bx
    pop ax
    ret

putc:
    push di
    push ax
    mov di, [cur]
    mov ah, [attr]
    stosw
    mov [cur], di
    pop ax
    pop di
    ret

print:                          ; ds:si, zero terminated
    push si
    push ax
.l: mov al, [si]
    test al, al
    jz .d
    call putc
    inc si
    jmp .l
.d: pop ax
    pop si
    ret

puts_at:                        ; dx=pos, bl=color
    call gotoxy
    mov [attr], bl
    call print
    mov byte [attr], 0x07
    ret

label:
    mov bl, 0x0E
    jmp puts_at

print_dec:                      ; eax
    pushad
    mov ebx, 10
    xor cx, cx
.d: xor edx, edx
    div ebx
    push dx
    inc cx
    test eax, eax
    jnz .d
.p: pop ax
    add al, '0'
    call putc
    loop .p
    popad
    ret

store4:
    mov [di], eax
    mov [di+4], ebx
    mov [di+8], ecx
    mov [di+12], edx
    add di, 16
    ret

; ================= data =================
s_title   db "===    CUSTOM OS    ===", 0
s_cpu     db "CPU      : ", 0
s_vendor  db "Vendor   : ", 0
s_family  db "  Family ", 0
s_model   db "  Model ", 0
s_step    db "  Step ", 0
s_threads db "  Threads ", 0
s_feat    db "Features : ", 0
s_ram     db "RAM      : ", 0
s_video   db "Video RAM: ", 0
s_pc      db "Computer : ", 0
s_serial  db "Serial   : ", 0
s_bios    db "BIOS     : ", 0
s_disks   db "Disks    :", 0
s_disk    db "Disk ", 0
s_colon   db ": ", 0
s_mb      db " MB", 0
s_mbv     db " MB", 0
s_bootd   db "  (boot media)", 0
s_hw      db " Hardware (PCI) ", 0
s_back    db "   Back to info ", 0
s_boot    db " Boot OS from disk ", 0
s_off     db " Power off ", 0
items     dw s_hw, s_boot, s_theme, s_off
cols      db 4, 24, 47, 65
s_theme   db " Change theme ", 0
s_tlabel  db "Theme: ", 0

THEME_COUNT equ 6
THEME_SIZE  equ 27
theme     db 0
theme_idx db 0, 1, 3, 7, 8, 11, 12, 14, 15
pal_ident db 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,0
; RGB (0..63): background, title bar, frame, text, dim, accent, error, label, bright
themes:
    db 0,0,0,   0,0,42,   0,42,42,  42,42,42, 21,21,21, 21,63,63, 63,21,21, 63,63,21, 63,63,63 ; Default
    db 0,2,0,   0,14,0,   0,34,8,   20,56,20, 0,18,0,   40,63,40, 63,30,10, 8,63,16,  50,63,50 ; Matrix
    db 5,0,12,  28,0,32,  63,14,46, 44,46,63, 22,10,34, 0,60,63,  63,16,16, 63,40,10, 63,63,63 ; Synthwave
    db 5,2,0,   20,10,0,  40,22,0,  60,42,8,  22,13,0,  63,54,20, 63,16,8,  63,50,0,  63,58,36 ; Amber
    db 0,6,14,  0,18,32,  0,40,46,  44,56,60, 8,22,32,  20,63,54, 63,30,30, 63,50,30, 63,63,63 ; Ocean
    db 58,55,47, 14,20,36, 30,22,14, 10,9,8,  40,37,30, 44,10,8,  50,0,0,   8,20,44,  63,62,56 ; Paper
theme_names dw t0, t1, t2, t3, t4, t5
t0 db "Default  ", 0
t1 db "Matrix   ", 0
t2 db "Synthwave", 0
t3 db "Amber    ", 0
t4 db "Ocean    ", 0
t5 db "Paper    ", 0
s_title2  db "=== PCI DEVICES ===", 0
s_pcih    db "Vendor:Device  Type", 0
s_cache   db "L2 cache : ", 0
s_kb      db " KB", 0
s_mhz     db "CPU speed: ", 0
s_unit    db " MHz", 0
s_board   db "Board    : ", 0
s_mod     db "RAM module: ", 0
logo      db "  ____ _   _ ____ _____ ___  __  __    ___  ____  ",0
          db " / ___| | | / ___|_   _/ _ \|  \/  |  / _ \/ ___| ",0
          db "| |   | | | \___ \ | || | | | |\/| | | | | \___ \ ",0
          db "| |___| |_| |___) || || |_| | |  | | | |_| |___) |",0
          db " \____|\___/|____/ |_| \___/|_|  |_|  \___/|____/ ",0, 0
classes   dw c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,c10,c11,c12,c13
c0 db "Other",0
c1 db "Storage controller",0
c2 db "Network adapter",0
c3 db "Video card",0
c4 db "Multimedia / audio",0
c5 db "Memory controller",0
c6 db "Bridge",0
c7 db "Communication",0
c8 db "System peripheral",0
c9 db "Input device",0
c10 db "Docking station",0
c11 db "Processor",0
c12 db "USB / serial bus",0
c13 db "Wireless",0
vendors:
    dw 0x8086, v0
    dw 0x10DE, v1
    dw 0x1002, v2
    dw 0x1022, v3
    dw 0x10EC, v4
    dw 0x14E4, v5
    dw 0x168C, v6
    dw 0x17CB, v7
    dw 0x14C3, v8
    dw 0x144D, v9
    dw 0x15B7, v10
    dw 0x1C5C, v11
    dw 0x1234, v12
    dw 0
v0 db "Intel",0
v1 db "NVIDIA",0
v2 db "AMD / ATI",0
v3 db "AMD",0
v4 db "Realtek",0
v5 db "Broadcom",0
v6 db "Qualcomm Atheros",0
v7 db "Qualcomm",0
v8 db "MediaTek",0
v9 db "Samsung",0
v10 db "Sandisk / WD",0
v11 db "SK hynix",0
v12 db "QEMU",0
page db 0
sel  db 1
n    db 0
mods db 0
s_noos    db "No bootable disk found (legacy MBR).", 0
s_nooff   db "Power off failed: hold the power button.", 0

n_fpu db "FPU ",0
n_mmx db "MMX ",0
n_sse db "SSE ",0
n_sse2 db "SSE2 ",0
n_sse3 db "SSE3 ",0
n_sse42 db "SSE4.2 ",0
n_aes db "AES ",0
n_avx db "AVX ",0
n_vmx db "VT-x ",0
n_hv db "Hypervisor ",0
n_lm db "x86-64 ",0
%macro F 3
    dw %1
    db %2, %3                   ; 0=EDX, 1=ECX, 2=extended EDX
%endmacro
features:
    F n_fpu,0,0
    F n_mmx,0,23
    F n_sse,0,25
    F n_sse2,0,26
    F n_sse3,1,0
    F n_sse42,1,20
    F n_aes,1,25
    F n_avx,1,28
    F n_vmx,1,5
    F n_hv,1,31
    F n_lm,2,29
    dw 0

align 4
dap:  db 16, 0
      dw 1, 0x7C00, 0
      dq 0
gdt:  dq 0
      dq 0x00CF92000000FFFF
gdtr: dw 15
      dd gdt
attr    db 0x07
cur     dw 0
drv     db 0
row     db 0
pos     dw 0
step    dw 1
sig     dd 0
feat_c  dd 0
feat_d  dd 0
threads dd 0

times 32*512-($-$$) db 0