; ---------------------------------------------------------------------------
; Music and effects, called once per 1/50 s from the HUD interrupt (A,X,Y 16 bit)
; Voice 1 bass, voice 2 arpeggio, voice 3 melody (title) or effects (in game)
; ---------------------------------------------------------------------------
sndinit
    a8
    ldx #24
-   stz $d400,x
    dex
    bpl -
    lda #15
    sta $d418
    lda #$09
    sta $d405
    lda #$00
    sta $d406
    lda #$0a
    sta $d40c
    lda #$40
    sta $d40d
    a16
    rts

; start effect X (offset into sfxtab)
sfx php
    sei
    lda sxt
    beq +
    lda sfxtab+10,x
    cmp sxpri
    bcc _x
+   lda sfxtab+10,x
    sta sxpri
    lda sfxtab,x
    sta sxw
    lda sfxtab+4,x
    sta sxf
    lda sfxtab+6,x
    sta sxd
    lda sfxtab+8,x
    sta sxt
    lda sfxtab+2,x
    sta $d413
    a8
    lda #0
    sta $d412
    a16
_x  plp
    rts
; waveform, AD/SR, pitch, slide, ticks, priority
sfxtab
SFX_SHOT  = * - sfxtab
    .word $81,$0008,$5000,(-$0700)&$ffff,8,1
SFX_BOOM  = * - sfxtab
    .word $81,$fb0a,$1c00,(-$0070)&$ffff,34,5
SFX_HIT   = * - sfxtab
    .word $41,$f806,$0a00,(-$0060)&$ffff,16,6
SFX_LIFT  = * - sfxtab
    .word $11,$f406,$1400,$0180,9,3
SFX_SAVE  = * - sfxtab
    .word $41,$f608,$1c00,$0240,12,4
SFX_LAVA  = * - sfxtab
    .word $81,$f80a,$0500,$0030,18,2
SFX_FIELD = * - sfxtab
    .word $21,$f80a,$0600,$0090,26,5
SFX_CRASH = * - sfxtab
    .word $81,$fc0c,$2800,(-$0050)&$ffff,80,9
SFX_FALL  = * - sfxtab
    .word $21,$f406,$2400,(-$0140)&$ffff,18,4

SFX_PLASMA = * - sfxtab
    .word $21,$0909,$7000,(-$0b00)&$ffff,9,1
SFX_DROP  = * - sfxtab
    .word $11,$f408,$3c00,(-$00d0)&$ffff,26,1

SFX_ROCKET = * - sfxtab
    .word $81,$f80a,$1800,$0140,24,5

sound
    lda mon
    bne +
    jmp _sfx
+   dec mtick
    bpl _arp
    lda #6
    sta mtick
    lda mbar                    ; new row
    asl a
    tax
    ldy mrow
    lda basspat,y
    and #$ff
    cmp #$ff
    beq _nb
    clc
    adc chordroot,x
    asl a
    tay
    lda freqs,y
    sta $d400
    a8
    lda #$40
    sta $d404
    lda #$41
    sta $d404
    a16
_nb lda mrow
    and #3
    bne _na
    a8
    lda #$40
    sta $d40b
    lda #$41
    sta $d40b
    a16
_na lda mon
    cmp #2
    bne _nl
    lda mbar
    asl a
    asl a
    asl a
    asl a
    ora mrow
    tay
    lda leadnotes,y
    and #$ff
    beq _nl
    asl a
    tay
    lda freqs,y
    sta $d40e
    lda #$8a09
    sta $d413
    a8
    lda #$20
    sta $d412
    lda #$21
    sta $d412
    a16
_nl inc mrow
    lda mrow
    cmp #16
    bne _arp
    stz mrow
    lda mbar
    inc a
    and #7
    sta mbar
_arp
    lda mpw                     ; slow pulse-width sweep on both pulse voices
    clc
    adc #11
    and #$07ff
    sta mpw
    clc
    adc #$0300
    sta $d402
    sta $d409
    inc marp
    lda marp
    cmp #3
    bcc +
    stz marp
    lda #0
+   asl a
    tay
    lda mbar
    asl a
    tax
    lda chordtype,x
    beq +
    tya
    clc
    adc #6
    tay
+   lda triad,y
    clc
    adc chordroot,x
    adc #24
    asl a
    tay
    lda freqs,y
    sta $d407
_sfx
    lda sxt
    beq _idle
    dec sxt
    beq _off
    lda sxf
    sta $d40e
    clc
    adc sxd
    sta sxf
    lda #$0800
    sta $d410
    a8
    lda sxw
    sta $d412
    a16
    rts
_off
    a8
    lda sxw
    and #$fe
    sta $d412
    a16
    rts
_idle
    lda mon
    cmp #2
    bne +
    rts
+                               ; engines: a steady roar while they burn
    lda engine
    beq _q
    sta $d40e
    lda #$5500
    sta $d413
    a8
    lda #$81
    sta $d412
    a16
    rts
_q  a8
    lda #$80
    sta $d412
    a16
    rts

; notes are semitones, 0 = C-0
basspat .byte 0,$ff,$ff,12,0,$ff,12,$ff,0,$ff,$ff,12,7,$ff,12,10
chordroot .word 26,22,29,24,26,31,21,21
chordtype .word 0,1,1,1,0,0,1,1
triad .word 0,3,7, 0,4,7
leadnotes
    .byte 62,0,0,57,0,0,60,0,62,0,0,0,65,0,64,0
    .byte 62,0,0,58,0,0,60,0,58,0,0,0,0,0,57,0
    .byte 57,0,0,60,0,0,65,0,64,0,62,0,60,0,0,0
    .byte 55,0,0,60,0,0,64,0,67,0,0,0,64,0,60,0
    .byte 62,0,65,0,69,0,0,0,67,0,65,0,64,0,62,0
    .byte 58,0,0,62,0,0,67,0,65,0,0,0,62,0,58,0
    .byte 61,0,0,64,0,0,69,0,67,0,0,0,64,0,61,0
    .byte 57,0,0,0,0,0,0,0,61,0,64,0,69,0,0,0
freqs
    .for n in range(95)
    .word int(16.3516 * 2.0**(n/12.0) * 16777216.0 / 985248.0)
    .endfor
