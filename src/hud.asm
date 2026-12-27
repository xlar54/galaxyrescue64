; ---------------------------------------------------------------------------
; Status panel (text rows 20-24) and radar
; ---------------------------------------------------------------------------
hudinit
    ldx #0
-   lda #$2020
    sta HUD,x
    lda #$0101
    sta $d800+800,x
    inx
    inx
    cpx #200
    bne -
    ldx #38
-   lda #$0303
    sta $d800+840,x
    lda #$0505
    sta $d800+880,x
    lda #$0e0e
    sta $d800+920,x
    lda #$0707
    sta $d800+960,x
    dex
    dex
    bpl -
    ldx #0
    a8
-   txa
    clc
    adc #96
    sta HUD+84,x                ; radar strip, 32 characters
    lda #0
    sta $5b00,x
    inx
    cpx #32
    bne -
    a16
    ldx #<>txt0
    lda #0
    jsr puts
    ldx #<>txt1
    lda #40
    jsr puts
    ldx #<>txt3
    lda #120
    jmp puts
txt0 .null " SCORE 000000   HI 000000     WORLD 1"
txt1 .null " HULL %%%%%%%% CRAFT ###    ABOARD 0/8"
txt3 .null " SAVED 00  WAITING 00  LOST 00  QUOTA 00"

; the panel under the title picture
titlehud
    ldx #158
    lda #$2020
-   sta HUD,x
    dex
    dex
    bpl -
    ldx #<>txthi
    lda #11
    jsr puts
    ldx #<>txttag
    lda #83
    jsr puts
    ldx #hiscore
    ldy #22
    jmp putbcd
txthi .null "HIGH SCORE"
txttag .null "FIVE WORLDS - BRING EVERYONE HOME"

; string X at panel position A
puts
    tay
    a8
-   lda $0000,x
    beq +
    sta HUD,y
    inx
    iny
    bra -
+   a16
    rts

; message line: string X, centred
message
    stx t0
    ldy #0
    a8
-   lda $0000,x
    beq +
    inx
    iny
    bra -
+   a16
    sty t1
    lda #40
    sec
    sbc t1
    lsr a
    sta t1
    ldx #160
    a8
    lda #32
-   sta HUD,x
    inx
    cpx #200
    bne -
    a16
    lda t1
    clc
    adc #160
    ldx t0
    jsr puts
    lda #150
    sta msgt
    rts

; two digits of A at panel position Y
put2
    ldx #0
-   cmp #10
    bcc +
    sbc #10
    inx
    bra -
+   a8
    ora #$30
    sta HUD+1,y
    txa
    ora #$30
    sta HUD,y
    a16
    rts

; three BCD bytes at X, printed at panel position Y
putbcd
    lda #3
    sta t0
-   lda $0002,x
    pha
    a8
    lsr a
    lsr a
    lsr a
    lsr a
    ora #$30
    sta HUD,y
    lda 1,s
    and #$0f
    ora #$30
    sta HUD+1,y
    a16
    pla
    dex
    iny
    iny
    dec t0
    bne -
    rts

; add BCD A to the score
addscore
    sed
    clc
    adc score
    sta score
    a8
    lda score+2
    adc #0
    sta score+2
    a16
    cld
    lda score+1                 ; new record?
    cmp hiscore+1
    bcc _x
    bne _n
    lda score
    cmp hiscore
    bcc _x
_n  lda score
    sta hiscore
    lda score+1
    sta hiscore+1
_x  rts

; descent speed right of the radar: green = safe to touch down, red = too fast
descent
    lda pvy
    bpl +
    lda #0
+   lsr a
    lsr a
    lsr a
    lsr a
    ldy #118
    jsr put2
    a8
    lda #$56                    ; "V"
    sta HUD+117
    lda #5
    ldx pvy
    bmi +
    cpx #SOFT
    bcc +
    lda #10
+   sta $d800+917
    sta $d800+918
    sta $d800+919
    a16
; force field gauge left of the radar: S and three cells
    ldy #3                      ; cyan when ready or up, grey while charging
    lda shon
    bne +
    lda shch
    cmp #SHFULL
    bcs _g
    ldy #12
    lsr a                       ; charge -> same scale as the time left
+
_g  sty t2
    ldx #0
    cmp #1
    bcc +
    inx
    cmp #SHTIME/3
    bcc +
    inx
    cmp #SHTIME*2/3
    bcc +
    inx
+   stx t1
    ldx #0
    a8
    lda #$53                    ; "S"
    sta HUD+80
    lda t2
    sta $d800+880
-   lda #$26
    cpx t1
    bcs +
    dec a
+   sta HUD+81,x
    lda t2
    sta $d800+881,x
    inx
    cpx #3
    bne -
    a16
    rts

hudupdate
    ldx #score
    ldy #7
    jsr putbcd
    ldx #hiscore
    ldy #19
    jsr putbcd
    a8
    lda level
    clc
    adc #$31
    sta HUD+36
    lda cargo
    ora #$30
    sta HUD+75
    ldx #0
-   lda #$25                    ; full cell
    cpx hull
    bcc +
    inc a
+   sta HUD+46,x
    inx
    cpx #MAXHULL
    bne -
    ldx #0
-   lda #$23
    cpx lives
    bcc +
    lda #$20
+   sta HUD+61,x
    inx
    cpx #5
    bne -
    a16
    lda saved
    ldy #127
    jsr put2
    lda total
    sec
    sbc saved
    sbc lost
    bpl +
    lda #0
+   ldy #139
    jsr put2
    lda lost
    ldy #148
    jsr put2
    lda quota
    ldy #158
    jsr put2
    lda msgt
    beq +
    dec msgt
    bne +
    ldx #<>msgnone
    jsr message
    stz msgt
+   rts

; ---- radar: 32 x 1 characters, one pixel = 9 world pixels -----------------
radx                            ; world x (A) -> radar pixel
    lsr a
    lsr a
    lsr a
    sta t0
    lsr a
    lsr a
    lsr a
    neg
    clc
    adc t0
    rts

; fixed part (ground) -> RADARBG
radarbg
    ldx #254
    lda #0
-   sta @l RADARBG,x
    dex
    dex
    bpl -
    lda #1
    sta t3                      ; draw into RADARBG
    stz i0
-   ldx i0
    lda HN,x
    and #$ff
    sec
    sbc #96
    bpl +
    lda #0
+   lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc #4
    tay
    lda i0
    jsr radx
    jsr radplot
    lda i0
    clc
    adc #9
    sta i0
    cmp #WORLD
    bcc -
    rts

; radar pixel A, row Y -> buffer
radplot
    cpy #8
    bcs _x
    cmp #256
    bcs _x
    pha
    and #7
    tax
    lda radbit,x
    and #$ff
    sta t1
    pla
    and #$f8
    sty t2
    ora t2
    tax
    a8
    lda @l RADARBG,x
    ora t1
    ldy t3
    bne +
    lda @l RADARBG+256,x
    ora t1
    sta @l RADARBG+256,x
    bra ++
+   sta @l RADARBG,x
+   a16
_x  rts
radbit .byte $80,$40,$20,$10,8,4,2,1

radar
    ldx #254
-   lda @l RADARBG,x
    sta @l RADARBG+256,x
    dex
    dex
    bpl -
    stz t3
    lda #WORLD/2                ; home: a tall mark
    jsr radx
    sta t5
    ldy #6
-   phy
    lda t5
    jsr radplot
    ply
    dey
    bpl -
    ldx #0                      ; pods with people left in them
-   jsr campdot
    beq +
    lda frame
    and #16
    beq +
    phx
    lda lpodx,x
    jsr radx
    sta t5
    ldy #3
    jsr radplot
    lda t5
    ldy #4
    jsr radplot
    plx
+   inx
    inx
    cpx #NPOD*2
    bne -
    ldx #0                      ; people outside
-   lda pst,x
    cmp #1
    bne +
    phx
    lda psx,x
    lsr a
    lsr a
    lsr a
    lsr a
    jsr radx
    ldy #3
    jsr radplot
    plx
+   inx
    inx
    cpx #NP*2
    bne -
    ldx #0                      ; drones
-   lda dst,x
    beq +
    phx
    lda dx,x
    lsr a
    lsr a
    lsr a
    lsr a
    jsr radx
    ldy #1
    jsr radplot
    plx
+   inx
    inx
    cpx #ND*2
    bne -
    lda pxq                     ; us
    lsr a
    lsr a
    lsr a
    lsr a
    jsr radx
    sta t5
    ldy #0
    jsr radplot
    lda t5
    dec a
    ldy #1
    jsr radplot
    lda t5
    ldy #1
    jsr radplot
    lda t5
    inc a
    ldy #1
    jsr radplot
    ldx #254
-   lda @l RADARBG+256,x
    cmp $5b00,x
    beq +
    sta $5b00,x
+   dex
    dex
    bpl -
    rts

msgnone   .null ""
msgsurvey .null "SURVEYING TERRAIN..."
