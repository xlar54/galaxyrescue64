; ---------------------------------------------------------------------------
; Level builder: three parallax layers grown from a seed, then pre-shifted
; ---------------------------------------------------------------------------
; one octave of value noise added to TMPH: X = log2(step), A = amplitude-1 (2^n-1)
octave
    sta t0
    stx t1
    ldy #0                      ; step = 1 << X
    lda #1
-   asl a
    dex
    bne -
    sta t2
    jsr rnd
    and t0
    sta t3
    ldx #0
_l  jsr rnd
    and t0
    sta t4
    sec
    sbc t3                      ; slope = (b-a)*256/step
    sta t5
    lda #8
    sec
    sbc t1
    beq +
    tay
-   asl t5
    dey
    bne -
+   lda t3
    xba
    ldy t2
-   pha
    xba
    and #$ff
    clc
    adc @l TMPH,x
    sta @l TMPH,x
    pla
    clc
    adc t5
    inx
    inx
    dey
    bne -
    lda t4
    sta t3
    cpx #WORLD*2+16
    bcc _l
    rts

clrtmp
    lda #0
    ldx #WORLD*2+800
-   sta @l TMPH,x
    dex
    dex
    bpl -
    rts

; heights -> byte array at gh: base t0 + noise, gcnt entries
storeh
    ldx #0
    ldy #0
-   lda @l TMPH,x
    clc
    adc t0
    cmp #155
    bcc +
    lda #155
+   a8
    sta (gh),y
    a16
    inx
    inx
    iny
    cpy gcnt
    bne -
    rts

; paint a layer: heights gh, gcnt columns of pixels, bmode target, gbias, gshade
paint
    stz gx
_x  lda gx
    lsr a
    lsr a
    jsr coladr
    lda gx
    and #3
    sta gx3
    tax
    lda pixmask,x
    and #$ff
    sta t2
    lda gx3
    asl a
    asl a
    sta t3
    lda gx
    and #63
    sta gtx
    ldy gx
    lda (gh),y
    and #$ff
    tay
    stz gd
    ldx #biasN
    lda bmode
    cmp #1
    bne +
    ldx gx                      ; lava glows
    lda PF,x
    and #$ff
    beq +
    lda #biasL
    bra ++
+   lda gbias
+   sta t4
_y  tya
    and #3
    asl a
    asl a
    ora gx3
    tax
    lda bayer,x
    and #$ff
    sta t0
    tya
    and #63
    xba
    lsr a
    lsr a
    ora gtx
    tax
    lda @l rocktex,x
    and #$ff
    clc
    adc t0
    sta t0
    phy
    ldy gd
    lda (t4),y
    and #$ff
    clc
    adc t0
    tay
    lda (gshade),y
    and #3
    ora t3
    tax
    ply
    a8
    lda [pd],y
    and t2
    ora pixcol,x
    sta [pd],y
    a16
    inc gd
    iny
    cpy #160
    bne _y
    inc gx
    lda gx
    cmp gcnt
    bne _x
    rts
bayer .byte 0,4,1,5, 6,2,7,3, 1,5,0,4, 7,3,6,2
biasN
    .for d in range(160)
    .byte d==0 ? 48 : d==1 ? 34 : d<24 ? 26-d : 4
    .endfor
biasL
    .for d in range(160)
    .byte d<3 ? 48 : d<34 ? 38-d : 4
    .endfor
biasM
    .for d in range(160)
    .byte d==0 ? 40 : d<40 ? 20-d/2 : 0
    .endfor
biasF
    .for d in range(160)
    .byte d<2 ? 40 : d<72 ? 24-d/3 : 0
    .endfor
shadeN
    .for s in range(72)
    .byte s<10 ? 0 : s<24 ? 1 : s<38 ? 2 : 3
    .endfor
shadeM
    .for s in range(72)
    .byte s<5 ? 0 : s<25 ? 1 : 2
    .endfor
shadeF
    .for s in range(72)
    .byte s<13 ? 0 : 1
    .endfor

; clear pages: A = first bank, X = number of banks
clrbank
    sta t0
    stx t1
_b  lda t0
    sta pd+2
    a8
    sta _mv+1
    sta _mv+2
    a16
    stz pd
    lda #0
    sta [pd]
    ldx #0
    ldy #1
    lda #$fffe
_mv .byte $54,0,0
    phk
    plb
    inc t0
    dec t1
    bne _b
    rts

; TOP/OPQ tables: for each x, min and max over the 4 pixels a byte column covers
; ps = top heights, pq = solid heights, pd = TOP out, gh = OPQ out, gcnt entries
windows
    stz ps+2
    stz pq+2
    ldy #0
    a8
_l  lda (ps),y
    sta t0
    lda (pq),y
    sta t1
    phy
    ldx #3
-   iny
    lda (ps),y
    cmp t0
    bcs +
    sta t0
+   lda (pq),y
    cmp t1
    bcc +
    sta t1
+   dex
    bne -
    ply
    lda t0
    sta (pd),y
    lda t1
    sta (gh),y
    iny
    cpy gcnt
    bne _l
    a16
    rts

; pre-shift a layer: bmode, gcnt = columns, gd = first row that matters
shifts
    lda #1
    sta gx3                     ; phase
_p  stz gx
_c  lda gx
    jsr coladr
    lda pd
    sta ps
    lda pd+2
    sta ps+2
    lda gx
    inc a
    cmp gcnt
    bcc +
    lda gx
+   jsr coladr
    lda pd
    sta pq
    lda pd+2
    sta pq+2
    lda ps
    sta pd
    lda gx3
    ldx bmode
    cpx #1
    bne +
    asl a                       ; the near layer takes two banks per phase
+   clc
    adc ps+2
    sta pd+2
    ldy gd
    lda gx3
    dec a
    beq _s1
    dec a
    beq _s2
_s3 lda [ps],y
    xba
    a8
    lda [pq],y
    a16
    lsr a
    lsr a
    a8
    sta [pd],y
    a16
    iny
    cpy #160
    bne _s3
    bra _nc
_s1 lda [ps],y
    xba
    a8
    lda [pq],y
    a16
    asl a
    asl a
    xba
    a8
    sta [pd],y
    a16
    iny
    cpy #160
    bne _s1
    bra _nc
_s2 lda [ps],y
    xba
    a8
    lda [pq],y
    a16
    lsr a
    lsr a
    lsr a
    lsr a
    a8
    sta [pd],y
    a16
    iny
    cpy #160
    bne _s2
_nc inc gx
    lda gx
    cmp gcnt
    bne _c
    inc gx3
    lda gx3
    cmp #4
    bne _p
    rts

; stamp sprite X into the near layer at world blx,bly
stamp
    phx
    lda #WORLD/4
    sta bcmax
    lda #1
    sta bmode
    jsr blit
    plx
    lda sprw,x
    asl a
    asl a
    tay
    ldx blx
    a8
-   lda bly
    cmp HPT,x
    bcs +
    sta HPT,x
+   inx
    dey
    bne -
    a16
    stz bmode
    lda #40
    sta bcmax
    rts

; level the ground around A, t1 pixels each way
flatten
    tax
    lda HN,x
    and #$ff
    sta t0
    txa
    sec
    sbc t1
    tax
    lda t1
    asl a
    tay
    a8
    lda t0
-   sta HN,x
    inx
    dey
    bne -
    a16
    rts

; bank up the cliffs that levelling leaves: no drop steeper than 2 rows a pixel
grade
    ldx #0
    a8
-   lda HN,x
    inc a
    inc a
    cmp HN+1,x
    bcs +
    sta HN+1,x
+   inx
    cpx #WORLD+3
    bne -
-   lda HN,x
    inc a
    inc a
    cmp HN-1,x
    bcs +
    sta HN-1,x
+   dex
    bne -
    a16
    rts

; is world x (A) within 60 pixels of a pod, a pit or the pad? carry set = yes
nearsite
    sta t0
    sec
    sbc #WORLD/2+22
    absa
    cmp #112
    bcc _y
    ldx #0
-   lda lpodx,x                 ; pods then pits: consecutive tables
    beq +
    sec
    sbc t0
    absa
    cmp #76
    bcc _y
+   inx
    inx
    cpx #(NPOD+NPIT)*2
    bne -
    clc
    rts
_y  sec
    rts

; ---------------------------------------------------------------------------
buildlevel                      ; level -> SuperRAM
    lda level
    cmp built
    bne +
    jmp _look                   ; still there: only the colours
+   sta built                   ; (the galaxy map stays on show meanwhile)
    ldx #<>msgsurvey
    jsr message
; parameters
    lda level
    asl a
    tax
    lda leveltab,x
    tax
    ldy #lvp
    lda #lvpend-lvp-1
    .byte $54,0,0
    lda lseed
    sta seed
    stz cachen
    stz fillp
    ldx #CAMMAX+1
    lda #0
-   sta @l CVALID,x
    dex
    dex
    bpl -
    sta @l CVALID
    lda #FARB
    ldx #CACHEB-FARB
    jsr clrbank
; far layer ----------------------------------------------------------------
    jsr clrtmp
    lda #31
    ldx #7
    jsr octave
    lda #15
    ldx #5
    jsr octave
    lda #7
    ldx #3
    jsr octave
    lda #3
    ldx #1
    jsr octave
    lda #HF
    sta gh
    lda #FARW
    sta gcnt
    lda #84
    sta t0
    jsr storeh
    lda #2
    sta bmode
    lda #FARW/4
    sta bcmax
    lda #90                     ; stars
    sta i0
-   jsr rnd
    and #1023
    cmp #FARW
    bcs +
    sta blx
    jsr rnd
    and #63
    sta bly
    lda #3
    jsr plot
+   dec i0
    bne -
    lda #300                    ; the ringed giant
    sta blx
    lda #6
    sta bly
    ldx #S_PLANET
    jsr blit
    lda #160                    ; two volcanoes
    jsr cone
    lda #480
    jsr cone
    lda #biasF
    sta gbias
    lda #shadeF
    sta gshade
    jsr paint
    lda #160
    jsr rivers
    lda #480
    jsr rivers
    lda #FARW/4
    sta gcnt
    stz gd
    jsr shifts
; middle layer -------------------------------------------------------------
    jsr clrtmp
    lda #31
    ldx #6
    jsr octave
    lda #15
    ldx #4
    jsr octave
    lda #3
    ldx #2
    jsr octave
    lda #1
    ldx #1
    jsr octave
    lda #HM
    sta gh
    lda #MIDW
    sta gcnt
    lda lbase
    sec
    sbc #20
    sta t0
    jsr storeh
    lda #3
    sta bmode
    lda #biasM
    sta gbias
    lda #shadeM
    sta gshade
    jsr paint
    lda #HM
    sta ps
    sta pq
    lda #TOPM
    sta pd
    lda #OPQM
    sta gh
    lda #MIDW-4
    sta gcnt
    jsr windows
    lda #MIDW/4
    sta gcnt
    lda #40
    sta gd
    jsr shifts
; near layer ---------------------------------------------------------------
    jsr clrtmp
    lda #31
    ldx #7
    jsr octave
    lda #15
    ldx #5
    jsr octave
    lda #3
    ldx #3
    jsr octave
    lda #1
    ldx #1
    jsr octave
    lda #HN
    sta gh
    lda #WORLD+4
    sta gcnt
    lda lbase
    sta t0
    jsr storeh
    ldx #WORLD+8
    lda #0
-   sta PF,x
    dex
    dex
    bpl -
    sta PF
    lda #92                     ; the station: tower, pad, rocket, hangar
    sta t1
    ldx #WORLD/2+22
    lda HN,x
    and #$ff
    cmp #128                    ; low enough to leave room for the rocket
    bcs +
    a8
    lda #128
    sta HN,x
    a16
+   txa
    jsr flatten
    ldx #0
-   cpx lpods
    bcs +
    phx
    lda #46                     ; room for the habitat and its deck
    sta t1
    lda lpodx,x
    clc
    adc #20
    jsr flatten
    pla
    pha
    tax
    lda lpodx,x                 ; the deck stands 8 rows up
    clc
    adc #DECKX-18
    tax
    ldy #36
    a8
_dk lda HN,x
    sec
    sbc #8
    sta HN,x
    inx
    dey
    bne _dk
    a16
    plx
    inx
    inx
    bra -
+   jsr grade
    ldx #0
-   cpx lpits
    bcs +
    phx
    lda lpitx,x
    jsr digpit
    plx
    inx
    inx
    bra -
+   ldx #WORLD+2
-   lda HN,x
    sta HPT,x
    dex
    dex
    bpl -
    lda #HN
    sta gh
    lda #WORLD
    sta gcnt
    lda #1
    sta bmode
    lda #biasN
    sta gbias
    lda #shadeN
    sta gshade
    jsr paint
; buildings and scenery
    lda #70
    sta i0
_d  jsr rnd
    and #2047
    clc
    adc #100
    sta i1
    adc #8
    jsr nearsite
    bcs +
    jsr rnd
    and #6
    tay
    ldx decor,y
    lda i1
    sta blx
    clc
    adc #6
    tay
    lda HN,y
    and #$ff
    clc
    adc #3
    sec
    sbc sprh,x
    sta bly
    jsr stamp
+   dec i0
    bne _d
    ldx #0
-   cpx lpods
    bcs +
    phx
    lda lpodx,x
    tay
    sec
    sbc #16
    sta blx
    lda HN,y
    and #$ff
    sec
    sbc #21
    sta bly
    ldx #S_POD
    jsr stamp
    pla
    pha
    tax
    lda lpodx,x
    clc
    adc #DECKX-18
    sta blx
    tax
    lda HN+18,x
    and #$ff
    dec a
    sta bly
    ldx #S_DECK
    jsr stamp
    plx
    inx
    inx
    bra -
+   lda HN+WORLD/2
    and #$ff
    sta i0
    dec a
    sta bly
    lda #WORLD/2-28
    sta blx
    ldx #S_PAD
    jsr stamp
    lda i0
    sec
    sbc #45
    sta bly
    lda #WORLD/2-60
    sta blx
    ldx #S_TOWER
    jsr stamp
    lda i0
    sec
    sbc #21
    sta bly
    lda #WORLD/2+82
    sta blx
    ldx #S_CRADLE
    jsr stamp
    lda #HPT
    sta ps
    lda #HN
    sta pq
    lda #TOPN
    sta pd
    lda #OPQN
    sta gh
    lda #WORLD
    sta gcnt
    jsr windows
    lda #1
    sta bmode
    lda #WORLD/4
    sta gcnt
    lda #30
    sta gd
    jsr shifts
    stz bmode
    lda #40
    sta bcmax
_look
-   lda flipreq
    bne -
    a8
    stz $d015
    stz sprena
    a16
    ldx #0                      ; blank both bitmaps before the colours change
    lda #0
-   sta VICA,x
    sta VICB,x
    inx
    inx
    cpx #6400
    bne -
    lda level
    jsr palette
    jsr radarbg
    ldx #<>msgnone
    jmp message
decor .word S_MAST,S_CRYSTAL,S_SNAG,S_CRYSTAL

; volcano centred on A: heights fall to a point (with a crater)
cone
    sta t0
    ldx #0
-   txa
    sec
    sbc t0
    absa
    cmp #6
    bcs +
    lda #6
+   sta t1
    lsr a
    clc
    adc t1                      ; slope 1.5
    lsr a
    clc
    adc t1
    adc #48
    cmp #150
    bcs _n
    sta t1
    a8
    lda HF,x
    and #3                      ; ragged edge
    clc
    adc t1
    cmp HF,x
    bcs +
    sta HF,x
+   a16
_n  inx
    cpx #FARW
    bne -
    rts

; lava running down the volcano at A
rivers
    sta i1
    lda #4
    sta i0
_r  jsr rnd
    and #7
    clc
    adc i1
    sec
    sbc #4
    sta blx
    tax
    lda HF,x
    and #$ff
    sta bly
    jsr rnd
    and #31
    clc
    adc #14
    sta i2
-   lda bly
    and #2
    lsr a
    clc
    adc #2
    jsr plot
    inc bly
    jsr rnd
    and #7
    beq _l
    cmp #1
    bne +
    inc blx
    bra +
_l  dec blx
+   dec i2
    bne -
    dec i0
    bne _r
    rts

; lava pit centred on A
digpit
    sec
    sbc #18
    tax
    lda HN+18,x
    and #$ff
    clc
    adc #9
    cmp #152
    bcc +
    lda #152
+   sta t0
    ldy #0
    a8
-   lda t0
    cpy #4                      ; steep banks
    bcc _bk
    cpy #32
    bcs _bk
    sta HN,x
    lda #1
    sta PF,x
    bra _nx
_bk sec
    sbc #5
    sta HN,x
_nx inx
    iny
    cpy #36
    bne -
    a16
    rts

; sky gradient and row colours for the level
palette                         ; A = world, 5 title, 6 galaxy map
    asl a                       ; *200
    asl a
    asl a
    sta t0
    asl a
    asl a
    asl a
    sta t1
    asl a
    clc
    adc t1
    adc t0
    sta t0
    tax
    lda @l palettes,x
    sei
    a8
    sta gcol
    sta t2
    ldy #1                      ; list only the lines where the colour changes
    lda #51
    sta t3
_l  lda @l palettes,x
    cmp t2
    beq +
    sta t2
    sta gcol,y
    lda t3
    sta gline,y
    iny
+   inx
    inc t3
    lda t3
    cmp #210
    bne _l
    sta gline,y
    a16
    cli
    lda t0
    tax
    ldy #0
    a8
-   lda @l palettes+160,x
    sta rowscr,y
    lda @l palettes+180,x
    sta rowcol,y
    inx
    iny
    cpy #20
    bne -
    a16
    ldx #0                      ; colour RAM, and the clean copy of the cell colours
    stz t0
_r  ldy t0
    lda rowcol,y
    sta t1
    lda rowscr,y
    sta t2
    ldy #40
    a8
-   lda t1
    sta $d800,x
    lda t2
    sta @l $010000+ATTR+800,x
    inx
    dey
    bne -
    a16
    inc t0
    lda t0
    cmp #20
    bne _r
    rts

; (every stretch of ground between two pits needs a deck or the station, for people on foot)
; seed, ground base row, pods*2, pits*2, crawlers*2, drones*2, drone gap, darts (0-7 of 8),
; vent gap, quota, gravity, pod x5, pit x4, crawler x6, turret x3, name
leveltab .word lv1,lv2,lv3,lv4,lv5
lv1 .word $a53d,100,6,4,4,2,600,0,200,8,3, 420,1560,2060,0,0, 760,1840,0,0, 620,1400,0,0,0,0, 0,0,0, name1
lv2 .word $3c71,96,8,4,6,2,520,1,180,12,2, 300,700,1600,2100,0, 500,1850,0,0, 900,1420,1980,0,0,0, 0,0,0, name2
lv3 .word $77e9,98,8,6,8,4,450,2,150,14,4, 240,820,1480,2040,0, 540,1300,1720,0, 400,700,1580,2150,0,0, 660,1880,0, name3
lv4 .word $1b2f,92,10,6,10,4,400,3,120,18,5, 220,560,900,1540,2080, 400,1360,1820,0, 320,700,1440,1660,1960,0, 730,1680,1960, name4
lv5 .word $e6c5,96,10,8,12,6,340,4,100,22,7, 200,600,860,1500,2100, 380,740,1300,1680, 300,500,960,1400,1580,2000, 480,1000,1900, name5
name1 .null "VESPER"
name2 .null "RIME"
name3 .null "MIREFALL"
name4 .null "PALL"
name5 .null "KILN"
