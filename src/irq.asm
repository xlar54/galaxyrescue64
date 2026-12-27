; ---------------------------------------------------------------------------
; Raster interrupts. At 20 MHz one line is about 1200 cycles, so the sky can
; change colour on any line, and the display/HUD split needs no tricks.
; ---------------------------------------------------------------------------
irqinit
    lda #irqtop
    sta irqvec
    lda #irq
    sta $ffee
    lda #irqnmi
    sta $ffea
    lda #crash
    sta $ffe4
    sta $ffe6
    lda #1
    sta gline
    lda #210
    sta gline+1                 ; all black until a level is loaded
    a8
    stz gcol
    stz gcol+1
    lda #40
    sta $d012
    lda #$1b
    sta $d011
    lda #1
    sta $d019
    sta $d01a
    a16
    cli
    rts
irqnmi rti
crash
    a8
    inc $d020
    bra crash
    .al

irq rep #$30
    .al
    pha
    phx
    phy
    phb
    phk
    plb
    a8
    jmp (irqvec)
    .as
irqgrad
    ldx gi
    lda gcol,x
    sta $d021
    inx
    stx gi
    lda gline,x
    sta $d012
    cmp #210
    bne irqack
    ldx #irqhud
    stx irqvec
irqack
    lda #1
    sta $d019
    a16
    plb
    ply
    plx
    pla
    rti
    .as
irqtop
    lda showd18
    sta $d018
    lda #$3b
    sta $d011
    lda #$18
    sta $d016
    lda gcol
    sta $d021
    ldx #1
    stx gi
    lda gline+1
    sta $d012
    ldx #irqgrad
    cmp #210
    bne +
    ldx #irqhud
+   stx irqvec
    bra irqack

irqhud
-   lda $d012
    cmp #210
    beq -
    lda #$76
    sta $d018
    lda #$1b
    sta $d011
    lda #$08
    sta $d016
    stz $d021
    lda flipreq
    beq _nf
    lda nextd18
    sta showd18
    ldx #16
-   lda sprsh,x
    sta $d000,x
    dex
    bpl -
    ldx #7
-   lda sprcol,x
    sta $d027,x
    dex
    bpl -
    lda sprena
    sta $d015
    a16
    ldx shipptr                 ; new craft image: 256 bytes straight from bank 1
    cpx lastshp
    beq +
    stx lastshp
    ldy #0
-   lda @l $010000,x
    sta $7900,y
    inx
    inx
    iny
    iny
    cpy #256
    bne -
+   ldx #6
_d  lda droneptr,x
    beq +
    cmp lastdrn,x
    beq +
    sta lastdrn,x
    stx iq0
    ldy dronedst,x
    tax
    lda #32
    sta iq1
-   lda @l $010000,x
    sta $0000,y
    inx
    inx
    iny
    iny
    dec iq1
    bne -
    ldx iq0
+   dex
    dex
    bpl _d
    lda glnew                   ; sky moved with the view
    beq +
    stz glnew
    ldx #168
-   lda gl2,x
    sta gline,x
    lda gc2,x
    sta gcol,x
    dex
    dex
    bpl -
+   stz flipreq
    a8
_nf a16
    lda ntsc                    ; keep 50 ticks a second on 60 Hz machines
    beq _t
    inc ntscn
    lda ntscn
    cmp #6
    bcc _t
    stz ntscn
    bra +
_t  inc tcount
    jsr sound
+   a8
    lda #40
    sta $d012
    ldx #irqtop
    stx irqvec
    jmp irqack
    .al
dronedst .word $7a00,$7a40,$7a80,$7ac0
