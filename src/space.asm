; ---------------------------------------------------------------------------
; Smoke and stars for the big rocket's arrival and launch
; ---------------------------------------------------------------------------
; ---- smoke
puff1                           ; one more cloud from under the rocket
    ldx #0
-   lda smt,x
    beq +
    inx
    inx
    cpx #NSM*2
    bne -
    rts
+   lda #70
    sta smt,x
    phx
    jsr rnd
    plx
    pha
    and #31
    clc
    adc #30
    ldy lflame
    bne +
    lsr a                       ; only steam
    lsr a
+   sta smvx,x
    pla
    pha
    xba
    and #7
    neg
    sta smvy,x
    pla
    bpl +                       ; left and right
    lda smvx,x
    neg
    sta smvx,x
+   lda smvx,x
    asl a
    clc
    adc #ROCKX*16
    sta smx,x
    ldy #ROCKX
    lda HN,y
    and #$ff
    sec
    sbc #6
    asl a
    asl a
    asl a
    asl a
    sta smy,x
    rts

smoke
    ldx #NSM*2-2
_l  lda smt,x
    beq _n
    dec smt,x
    lda smvx,x
    clc
    adc smx,x
    sta smx,x
    lda smvy,x
    clc
    adc smy,x
    sta smy,x
    lda smt,x
    and #3
    bne _n
    lda smvx,x
    asr
    asr
    asr
    neg
    clc
    adc smvx,x
    sta smvx,x
_n  dex
    dex
    bpl _l
    rts

drawsmoke
    lda lph
    bne +
    rts
+   ldx #NSM*2-2
_l  lda smt,x
    beq _n
    phx
    ldy #0
    ldx #$8f                    ; lit by the fire at first
    cmp #60
    bcs +
    ldx #$cf
    iny
    iny
    cmp #46
    bcs +
    iny
    iny
    cmp #18
    bcs +
    iny
    iny
+   sty t5
    phx
    lda 3,s
    tax
    lda smx,x
    sta sx
    lda smy,x
    sta sy
    jsr toscr
    ldy t5
    lda blx
    sec
    sbc smhw,y
    sta blx
    lda bly
    sec
    sbc smhh,y
    sta bly
    lda smcw,y
    sta t0
    lda smch,y
    sta t1
    tya
    clc
    adc #S_SMOKE0
    plx
    pha
    txa
    jsr attrbox
    plx
    jsr blit
    plx
_n  dex
    dex
    bpl _l
    rts
smhw .word 6,10,14,14
smhh .word 8,16,24,24
smcw .word 4,6,8,8
smch .word 3,4,5,5

; ---- stars rushing by, once above the sky
stars
    ldx #NST*2-2
_l  lda rkv
    lsr a
    lsr a
    lsr a
    lsr a
    sta t0
    txa
    and #2                      ; every other one is further away
    beq +
    lsr t0
+   lda lph
    cmp #2                      ; coming down they rise
    beq _up
    lda sty0,x
    clc
    adc t0
    cmp #160*16
    bcc +
    sbc #160*16
    bra +
_up lda sty0,x
    sec
    sbc t0
    bcs +
    adc #160*16
+   sta sty0,x
    dex
    dex
    bpl _l
    rts

drawstars
    ldx #NST*2-2
_l  lda sty0,x
    lsr a
    lsr a
    lsr a
    lsr a
    cmp vscr
    bcs _n
    sta bly
    phx
    lda stx0,x
    sta blx
    lda 1,s
    and #2
    beq _near
    lda #2
    jsr plot
    bra _p
_near
    lda #3
    jsr plot
    lda rkv
    cmp #400
    bcc _p
    dec bly                     ; a streak
    lda #2
    jsr plot
    dec bly
    lda #1
    jsr plot
_p  plx
_n  dex
    dex
    bpl _l
    rts

