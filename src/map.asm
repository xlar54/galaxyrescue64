; ---------------------------------------------------------------------------
; Title picture and galaxy map; what a bomb does
; ---------------------------------------------------------------------------
setscr                          ; show picture A
    sta scr
    stz vscr
    stz lph
    stz shsc
    stz skymv
    stz glnew
    stz inv
    stz dead
    stz cam
-   lda flipreq
    bne -
    ldx #0                      ; blank while the colours change
    lda #0
-   sta VICA,x
    sta VICB,x
    inx
    inx
    cpx #6400
    bne -
    lda scr
    clc
    adc #4
    jsr palette
    lda scr
    dec a
    beq +
    lda #7200
+   sta mapt                    ; (just a scratch place here)
    clc
    adc #<>SCREENS+6400
    tax
    ldy #ATTR+800
    lda #799
    .byte $54,1,`SCREENS
    phk
    plb
    lda mapt
    sta scrofs
    stz mapt
    lda #70                     ; gently drifting stars
    sta rkv
    lda #16*16
    sta pxq
    lda #10
    sta panv
    jmp initspace
scrofs .word 0

drawscr
    lda scrofs
    clc
    adc #<>SCREENS
    tax
    ldy #WORK
    lda #6399
    .byte $54,1,`SCREENS
    phk
    plb
    jsr attrbase
    ldx #NST*2-2                ; stars, only where the picture is empty
_s  lda stx0,x
    lsr a
    lsr a
    asl a
    tay
    lda sty0,x
    lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc COL160,y
    sta t0
    lda stx0,x
    and #3
    ora #12
    tay
    phx
    ldx t0
    a8
    lda @l $010000+WORK,x
    bne +
    lda pixcol,y
    sta @l $010000+WORK,x
+   a16
    plx
    dex
    dex
    bpl _s
    stz bmode
    lda #40
    sta bcmax
    lda scr
    cmp #2
    beq +
    jsr overlay
    bra _hw
+   jsr drawmap
_hw jsr hwsprites
    jmp flush

scrtick
    jsr stars
    lda scr
    cmp #2
    beq _map
    lda pxq                     ; our ship patrols the title
    clc
    adc panv
    sta pxq
    cmp #144*16
    bcs +
    cmp #16*16
    bcs ++
+   lda panv
    neg
    sta panv
+   ldx #2
    lda panv
    bpl +
    dex
+   stx sidej
    lda #1
    sta burn
    lda tcount
    and #127
    cmp #64
    bcc +
    eor #127
+   asl a
    asl a
    clc
    adc #112*16
    sta pyq
    rts
; the map: wait a moment, fly the leg in 48 steps of 4 ticks, wait again
_map
    lda mapt
    cmp #40+47*4+60
    bcs _there
    inc mapt
    bra +
_there
    lda mapleg
    cmp #5
    beq +
    sta mapdone                 ; (any non-zero value; leg 0 is set below)
    inc mapdone
+   jsr mapstep
    asl a
    asl a                       ; 8.8-style: point * 4 parts
    sta t2
    lda mapt
    sec
    sbc #40
    bcs +
    lda #0
+   and #3
    ldx t1
    cpx #47
    bcc +
    lda #0
+   sta t2                      ; part of the way to the next point
    jsr mappoint
    lda t3
    ldy t5
    jsr _mix
    sta pxq
    lda t4
    ldy t0
    jsr _mix
    sta pyq
    rts
_mix                            ; A*16 + (Y-A)*4*part
    sta gx
    tya
    sec
    sbc gx
    asl a
    asl a
    sta gd
    lda gx
    asl a
    asl a
    asl a
    asl a
    ldy t2
    beq +
-   clc
    adc gd
    dey
    bne -
+   rts

mapstep                         ; -> A, t1: point of the leg reached, 0-47
    lda mapt
    sec
    sbc #40
    bcs +
    lda #0
+   lsr a
    lsr a
    cmp #47
    bcc +
    lda #47
+   sta t1
    rts

mappoint                        ; point t1 of leg mapleg -> t3,t4; the one after -> t5,t0
    lda mapleg
    asl a                       ; 96 bytes a leg
    clc
    adc mapleg
    asl a
    asl a
    asl a
    asl a
    asl a
    clc
    adc t1
    adc t1
    tax
    lda @l mappath,x
    pha
    and #$ff
    sta t3
    pla
    xba
    and #$ff
    sta t4
    lda @l mappath+2,x
    pha
    and #$ff
    sta t5
    pla
    xba
    and #$ff
    sta t0
    rts

drawmap
    ldx #0                      ; the way travelled so far, in white
    lda mapleg
    asl a
    clc
    adc mapleg
    asl a
    asl a
    asl a
    asl a
    asl a
    sta i0
    jsr mapstep
    asl a
    clc
    adc i0
    sta i0
_t  cpx i0
    bcs _c
    phx
    lda @l mappath,x
    pha
    and #$ff
    sta blx
    pla
    xba
    and #$ff
    sta bly
    lda #3
    jsr plot
    plx
    inx
    inx
    inx
    inx
    bra _t
_c  ldx #0                      ; a tick beside every world that has been emptied
-   cpx mapleg
    bcs +
    phx
    lda mapx,x
    and #$ff
    clc
    adc #7
    sta blx
    lda mapy,x
    and #$ff
    sec
    sbc #22
    sta bly
    ldx #S_CHECK
    jsr blit
    plx
    inx
    bra -
+   cpx #5
    bcs _home
    lda tcount                  ; brackets round the next one
    and #16
    beq _x
    lda mapx,x
    and #$ff
    sec
    sbc #12
    sta blx
    lda mapy,x
    and #$ff
    sec
    sbc #20
    sta bly
    ldx #S_TARGET
    jmp blit
_home
    lda mapt
    cmp #40+47*4
    bcc _x
    ldx #<>tsaved
    lda #7
    ldy #72
    jmp bigat
_x  rts

; fly leg A (0-4 to a world, 5 home) and return when there, or on fire
galmap
    sta mapleg
    lda #M_MAP
    sta mode
    lda #2
    sta mon
    jsr setscr
    stz mapdone
    stz engine
    stz sxt
    jsr hudupdate
    lda mapleg
    asl a
    tax
    lda mapmsg,x
    tax
    jsr message
-   jsr runframe
    lda mapdone
    bne +
    lda joyhit
    and #$30
    beq -
+   rts
mapmsg .word <>mm0,<>mm1,<>mm2,<>mm3,<>mm4,<>mm5
mm0 .null "NEXT: VESPER - 24 PEOPLE TO RESCUE"
mm1 .null "NEXT: RIME - 32 PEOPLE TO RESCUE"
mm2 .null "NEXT: MIREFALL - 32 PEOPLE TO RESCUE"
mm3 .null "NEXT: PALL - 40 PEOPLE TO RESCUE"
mm4 .null "NEXT: KILN - 40 PEOPLE TO RESCUE"
mm5 .null "FIVE WORLDS EVACUATED - HEADING HOME"
tsaved .null "GALAXY RESCUED"

; ---- a bomb goes off at sx, on the ground: anything within 18 pixels gets it
bombhit
    lda #<>msgbomb
    sta hitmsg
    lda sx
    sta bombx
    jsr groundy
    clc
    adc #4*16
    sta sy
    jsr blast
    lda #18
    jsr sparks
    ldx #0
_c  lda cst,x
    beq +
    lda cx,x
    jsr nearbomb
    bcs +
    stz cst,x
    phx
    jsr blast
    lda #$0150
    jsr addscore
    plx
+   inx
    inx
    cpx #NC*2
    bne _c
    ldx #0
_t  lda tst,x
    beq +
    lda lturx,x
    asl a
    asl a
    asl a
    asl a
    jsr nearbomb
    bcs +
    dec tst,x                   ; two hits' worth
    beq _k
    dec tst,x
    bne +
_k  phx
    jsr blast
    lda #$0250
    jsr addscore
    plx
+   inx
    inx
    cpx #NT*2
    bne _t
blasthit                        ; people and camps near bombx
    ldx #0
_p  lda pst,x
    cmp #1
    beq +
    cmp #6
    bne _pn
+   lda psx,x
    jsr nearbomb
    bcs _pn
    lda hitmsg
    jsr killman
_pn inx
    inx
    cpx #NP*2
    bne _p
    ldx #0                      ; and their camps
_h  cpx lpods
    bcs _x
    lda podfire,x
    bne +
    lda lpodx,x
    asl a
    asl a
    asl a
    asl a
    jsr nearbomb
    bcs +
    jsr camphit
+   inx
    inx
    bra _h
_x  rts
nearbomb                           ; carry clear if A is near; sx = A
    sta sx
    sec
    sbc bombx
    clc
    adc #18*16
    cmp #36*16
    rts

drawruins
    lda vscr
    bne _x
    ldx #0
_l  cpx lpods
    bcs _x
    lda podfire,x
    beq _n
    phx
    lda lpodx,x
    tay
    sec
    sbc #18
    sec
    sbc cam
    sta blx
    lda HN,y
    and #$ff
    sec
    sbc #16
    sta bly
    ldx #S_RUIN
    jsr blit
    plx
_n  inx
    inx
    bra _l
_x  rts
