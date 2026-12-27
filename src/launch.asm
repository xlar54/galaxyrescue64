; ---------------------------------------------------------------------------
; The evacuation rocket: brings our ship at the start, waits at the station, and
; takes everyone away at the end
; ---------------------------------------------------------------------------
parkrocket
    lda #40
    sta limbrow
    stz lph
    stz lt
    stz lflame
    stz vscr
    stz rkv
    stz rkrem
    stz lbay
    stz shsc
    stz lsw
    stz lstage
    ldx #ROCKX
    lda HN,x
    and #$ff
    sec
    sbc #ROCKH-1
    asl a
    asl a
    asl a
    asl a
    sta rky
    sta rkrest
    rts

startlift                       ; everyone is accounted for
    lda #M_LIFT
    sta mode
    inc lph
    stz shon
    lda dead
    beq +
    jsr placecraft
+   stz inv
    stz cargo
    stz engine
    stz sidej
    stz burn
    ldx #0                      ; the drones are done for
-   lda dst,x
    beq +
    stz dst,x
    phx
    lda dx,x
    sta sx
    lda dy,x
    sta sy
    jsr blast
    plx
+   inx
    inx
    cpx #ND*2
    bne -
    ldx #NE*2-2
-   stz est,x
    dex
    dex
    bpl -
    ldx #NB*2-2
-   stz bst,x
    dex
    dex
    bpl -
    jsr initspace
    ldx #SFX_SAVE
    jsr sfx
    ldx #<>msgboard
    jmp message

initspace                       ; stars, and a copy of this world's sky
    ldx #NST*2-2
-   phx
    jsr rnd
    plx
    pha
    and #127
    sta stx0,x
    pla
    xba
    and #31
    clc
    adc stx0,x
    sta stx0,x
    phx
    jsr rnd
    plx
    and #2047
    sta sty0,x
    dex
    dex
    bpl -
    ldx #168                    ; keep this world's sky
-   lda gline,x
    sta gl0,x
    lda gcol,x
    sta gc0,x
    dex
    dex
    bpl -
    rts

; ---- one tick of the launch, and of the view from space after it
lifttick
    jsr blasts
    jsr particles
    jsr smoke
    jsr stars
    lda camq                    ; camera to the rocket
    lsr a
    lsr a
    lsr a
    lsr a
    sta t0
    lda #ROCKX-80
    sec
    sbc t0
    beq _there
    php
    absa
    lsr a
    lsr a
    lsr a
    inc a
    cmp #8
    bcc +
    lda #8
+   plp
    bpl +
    neg
+   clc
    adc t0
    sta cam
    asl a
    asl a
    asl a
    asl a
    sta camq
    rts
_there
    lda t0
    sta cam
    lda mode
    cmp #M_LIFT
    beq +
    lda rkv                     ; afterwards: drifting among the stars
    cmp #200
    bcc _x
    sbc #6
    sta rkv
_x  rts
+   lda shsc                    ; first our own ship goes in
    cmp #6
    bcs _count
    lda #1
    sta lbay
    jsr tobay
    jsr flyto
    bcs +
    lda shsc
    beq _x
+   lda shsc
    bne +
    ldx #SFX_LIFT
    jsr sfx
    inc shsc
+   inc lsw
    lda lsw
    cmp #7
    bcc _x
    stz lsw
    inc shsc
    lda shsc
    cmp #6
    bcc _x
    stz lbay                    ; doors shut
    ldx #SFX_HIT
    jmp sfx
_count
    inc lt
    lda lt
    cmp #30                     ; three, two, one
    beq _tick
    cmp #75
    beq _tick
    cmp #120
    bne +
_tick
    ldx #SFX_SAVE
    jsr sfx
+   lda lt
    cmp #IGNITE
    beq _ign
    bcs _lit
    and #15                     ; steam before the engines start
    bne _x
    jmp puff1
_ign
    inc lflame
    ldx #SFX_CRASH
    jsr sfx
_lit
    lda rkv                     ; roar, rising with speed
    asl a
    asl a
    clc
    adc #$0480
    sta engine
    lda lt
    cmp #LIFTOFF+110
    bcs _nsm
    lsr a                       ; the ground shakes
    and #1
    clc
    adc cam
    sta cam
    lda lt
-   cmp #5
    bcc +
    sbc #5
    bra -
+   cmp #0
    bne _nsm
    jsr puff1
_nsm
    lda lt
    cmp #LIFTOFF
    bcc _x
    bne +
    ldx #<>msgup
    jsr message
+   lda rkv
    cmp #960
    bcs +
    adc #5
    sta rkv
+   lda rkv                     ; climb
    clc
    adc rkrem
    pha
    and #15
    sta rkrem
    pla
    lsr a
    lsr a
    lsr a
    lsr a
    sta t0
    lda rky
    sec
    sbc t0
    sta rky
    jsr view
    lda #ROCKX*16               ; sparks in its wake
    sta sx
    lda rky
    clc
    adc #(ROCKH+30)*16
    sta sy
    lda #2
    jsr sparks
    lda rky
    cmp #$8000
    bcc _x2
    cmp #(-690*16)&$ffff
    bcs _x2
; gone: the world is finished
    stz lflame
    lda #M_CLEAR
    ldx level
    cpx #4
    bne +
    lda #M_WON
+   sta mode
    ldx #SFX_SAVE
    jsr sfx
    lda saved
-   pha                         ; 100 a head
    lda #$0100
    jsr addscore
    pla
    dec a
    bne -
    ldx #<>msgclear
    jmp message
_x2 rts

view                            ; the view climbs with the rocket, then lets it go
    lda rky
    asr
    asr
    asr
    asr
    sta t1
    lda #14
    sec
    sbc t1
    bpl +
    lda #0
+   cmp #500
    bcc +
    lda #500
+   sta vscr
    rts

tobay                           ; the hangar's place -> sx,sy
    lda #ROCKX*16
    sta sx
    lda rky
    clc
    adc #52*16
    sta sy
    rts

; our ship flies itself towards sx,sy; carry set when there
flyto
    stz docked
    lda #1
    sta burn
    lda #28
    sta t2                      ; top speed; faster from far away
    stz sidej
    lda sx
    sec
    sbc pxq
    sta t0
    bmi _left
    cmp #6*16
    bcc _go
    ldy #2
    sty sidej
    bra _far
_left
    neg
    cmp #6*16
    bcc _go
    ldy #1
    sty sidej
_far
    cmp #150*16
    bcc _go
    lda #128
    sta t2
_go lda t0
    asr
    asr
    asr
    jsr _cl
    clc
    adc pxq
    sta pxq
    lda sy
    sec
    sbc pyq
    sta t1
    asr
    asr
    asr
    jsr _cl
    clc
    adc pyq
    sta pyq
    lda t0
    clc
    adc #24
    cmp #48
    bcs _no
    lda t1
    clc
    adc #24
    cmp #48
    bcs _no
    sec
    rts
_no clc
    rts
_cl bmi +
    cmp t2
    bcc _x
    lda t2
_x  rts
+   neg
    cmp t2
    bcc +
    lda t2
+   neg
    rts

; ---- arrival: the rocket comes down out of space and lets our ship out
startland
    lda #M_LAND
    sta mode
    lda #2
    sta lph
    lda #6
    sta shsc
    lda #1
    sta lflame
    stz inv
    stz dead
    stz burn
    stz sidej
    jsr initspace
    lda rkrest
    sec
    sbc #400*16
    sta rky
    lda #(ROCKX-80)*16
    sta camq
    lda #ROCKX-80
    sta cam
    jsr view
    ldx #<>msgland
    jmp message

endland                         ; the game begins
    jsr parkrocket
    lda #ROCKX-80
    sta cam
    stz engine
    lda #M_PLAY
    sta mode
    jmp placecraft

landtick
    jsr blasts
    jsr particles
    jsr smoke
    jsr stars
    lda #ROCKX-80
    sta cam
    lda lt
    bne _down
    lda rkrest
    sec
    sbc rky
    lsr a
    lsr a
    lsr a
    lsr a
    sta t3                      ; height: the lower, the slower
    asl a
    sta t0
    asl a
    clc
    adc t0
    adc #26
    cmp #960
    bcc +
    lda #960
+   sta rkv
    asl a
    asl a
    clc
    adc #$0480
    sta engine
    lda rkv
    clc
    adc rkrem
    pha
    and #15
    sta rkrem
    pla
    lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc rky
    sta rky
    sec
    sbc rkrest
    bpl _touch
    lda t3
    cmp #50
    bcs +
    lda tcount                  ; blowing dust, shaking the ground
    lsr a
    and #1
    clc
    adc cam
    sta cam
    lda tcount
    and #3
    bne +
    jsr puff1
+   jmp view
_touch
    lda rkrest
    sta rky
    stz vscr
    stz rkv
    stz lflame
    stz engine
    inc lt
    ldx #SFX_BOOM
    jmp sfx
_down
    inc lt
    lda lt
    cmp #35
    bcc _x
    bne +
    inc lbay                    ; doors open
    dec shsc
    jsr tobay
    lda sx
    sta pxq
    lda sy
    sta pyq
    lda #1
    sta burn
    ldx #SFX_LIFT
    jmp sfx
+   lda shsc
    beq _out
    inc lsw
    lda lsw
    cmp #7
    bcc _x
    stz lsw
    dec shsc
_x  rts
_out
    lda #PADX*16                ; over to the pad, then down on it
    sta sx
    ldx #PADX
    lda HN,x
    and #$ff
    sec
    sbc #SHIPH
    ldy lstage
    bne +
    sbc #22
+   asl a
    asl a
    asl a
    asl a
    sta sy
    jsr flyto
    bcc _x
    stz lbay
    inc lstage
    lda lstage
    cmp #2
    bcc _x
    jmp endland

; ---- the rocket, its fire, and what is behind them in space
drawrocket
    lda mode                    ; not here yet during the briefing
    cmp #M_BRIEF
    bne +
    rts
+   lda vscr
    beq _nolimb
    jsr drawstars
    lda vscr
    sec
    sbc #170
    bmi _nolimb
    lsr a
    lsr a
    lsr a
    cmp #30
    bcc +
    lda #30
+   neg
    clc
    adc #160
    sta bly
    stz blx
    lsr a                       ; in the colours of its hills
    lsr a
    lsr a
    cmp #20
    bcs _nolimb
    sta limbrow
    asl a
    tax
    lda row40,x
    tax
    lda @l $010000+ATTR+800+480
-   sta @l $010000+ATTR,x
    inx
    inx
    cpx #800
    bcc -
    ldx #S_LIMB
    jsr blit
_nolimb
    lda #ROCKX-20
    sec
    sbc cam
    sta rksx
    clc
    adc #44
    cmp #204
    bcc +
    rts
+   lda rky
    asr
    asr
    asr
    asr
    clc
    adc vscr
    sta rksy
    lda lflame
    beq _nofire
    lda rksx
    sta blx
    lda rksy
    clc
    adc #ROCKH-3
    sta bly
    lda #11
    sta t0
    lda #8
    sta t1
    lda #$28
    jsr attrbox
    jsr firelight
    ldx #ROCKX                  ; it stops at the ground
    lda HN,x
    and #$ff
    clc
    adc #10                     ; (splashing over its edge)
    adc vscr
    cmp #160
    bcc +
    lda #160
+   sta blim
    lda tcount
    lsr a
-   cmp #3
    bcc +
    sbc #3
    bra -
+   asl a
    clc
    adc #S_FLAME0
    tax
    jsr blit
    lda #160
    sta blim
_nofire
; its own colours, wherever a cell is all rocket or all sky
    lda rksy
    asr
    asr
    asr
    sta t3
    lda #13
    sta i1
_r  lda t3
    cmp #20
    bcs _nr
    asl a
    tax
    lda row40,x
    sta t5
    lda t3
    asl a
    asl a
    asl a
    sec
    sbc rksy
    sta t1                      ; row of the rocket at the top of this cell
    ldx #$2a                    ; red nose
    clc
    adc #4
    bmi +
    cmp #30
    bcc +
    ldx #$bf                    ; pale hull
+   stx t4
    lda #99
    sta t0
    ldx t1
    cpx #ROCKH
    bcs +
    lda rocklo,x
    and #$ff
    sta t0
    lda rockhi,x
    and #$ff
    sta t2
+   lda rksx
    asr
    asr
    sta i0
    lda #11
    sta bcnt
_c  lda i0
    cmp #40
    bcs _nc
    asl a
    asl a
    sec
    sbc rksx
    bmi _sky
    cmp t0
    bcc _sky
    cmp t2
    bcs _sky
_put
    lda i0
    clc
    adc t5
    tax
    a8
    lda t4
    sta @l $010000+ATTR,x
    a16
_nc inc i0
    dec bcnt
    bne _c
_nr inc t3
    dec i1
    bne _r
    lda rksx
    sta blx
    lda rksy
    sta bly
    ldx #S_ROCKET
    jsr blit
    lda lbay
    beq +
    lda rksx
    clc
    adc #13
    sta blx
    lda rksy
    clc
    adc #39
    sta bly
    ldx #S_BAY
    jmp blit
+   rts
_sky
    lda i0
    jsr opensky
    bcc _put
    bra _nc

; the plumes keep their own colours in front of hills, too
firelight
    lda bly
    lsr a
    lsr a
    lsr a
    sta t3
    lda #5
    sta t1
_r  lda t3
    cmp #20
    bcs _x
    asl a
    tax
    lda row40,x
    sta t5
    lda rksx
    asr
    asr
    sta i0
    lda #11
    sta bcnt
_c  lda i0
    cmp #40
    bcs _n
    asl a
    asl a
    sec
    sbc rksx
    cmp #12                     ; middle plume
    bcc _side
    cmp #25
    bcc _put
_side
    ldy t1                      ; the short ones
    cpy #3
    bcc _n
    cmp #1
    bcc _n
    cmp #7
    bcc _put
    cmp #31
    bcc _n
    cmp #37
    bcs _n
_put
    lda i0
    clc
    adc t5
    tax
    a8
    lda #$28
    sta @l $010000+ATTR,x
    a16
_n  inc i0
    dec bcnt
    bne _c
    inc t3
    dec t1
    bne _r
_x  rts

ov_lift
    lda lt                      ; the countdown
    sec
    sbc #30
    bcc _x
    ldy #$33
-   cmp #45
    bcc +
    sbc #45
    dey
    bra -
+   cpy #$31
    bcc _x
    tya
    a8
    sta tcount3
    a16
    ldx #<>tcount3
    lda #19
    ldy #10
    jmp bigat
_x  rts

; ---- a bomb hit camp X (at sx): it is blown to rubble, and everyone inside runs out
camphit
    inc podfire,x
    lda podt,x
    beq +
    lda #1
    sta podst,x
+   ldy #0                      ; those outside move away
-   lda psy,y
    sec
    sbc sx
    clc
    adc #18*16
    cmp #36*16
    bcs +
    lda pst,y
    cmp #1
    bne +
    lda psy,y
    sbc #20*16
    sta psy,y
+   iny
    iny
    cpy #NP*2
    bne -
    phx
    lda sx
    jsr groundy
    sec
    sbc #8*16
    sta sy
    jsr blast
    lda #40
    jsr sparks
    lda sx
    clc
    adc #12*16
    sta sx
    jsr blast
    plx
    phx
    jsr raze
    jsr campmsg
    plx
    rts

; take the dome of camp X out of the four copies of the near layer
raze
    lda #$ffff                  ; so a new game rebuilds this world
    sta built
    lda lpodx,x
    sec
    sbc #16
    sta gx
    lda #3
    sta t0
_p  ldx #31
_c  phx
    txa
    clc
    adc gx
    tax
    lda HN,x
    and #$ff
    tay                         ; clear from just above the ground up
    txa
    sec
    sbc t0
    pha
    and #3
    tax
    lda pixmask,x
    sta t1
    pla
    lsr a
    lsr a
    ldx #NEARB
    cmp #400
    bcc +
    sbc #400
    inx
+   stx pd+2
    asl a
    tax
    lda COL160,x
    sta pd
    lda t0
    asl a
    adc pd+2
    sta pd+2
    ldx #22
    a8
-   dey
    lda [pd],y
    and t1
    sta [pd],y
    dex
    bne -
    a16
    plx
    dex
    bpl _c
    dec t0
    bpl _p
    lda gx                      ; backgrounds that show it are out of date
    sec
    sbc #160
    bcs +
    lda #0
+   tax
    ldy #196
-   lda @l CVALID,x
    and #$ff
    beq +
    a8
    lda #0
    sta @l CVALID,x
    a16
    dec cachen
+   inx
    cpx #CAMMAX+1
    bcs +
    dey
    bne -
+   rts

; ---- meteorites: on the last world only, in pairs, slanting down near the camera
meteors
    lda level
    cmp #4
    bne _x
    lda mett
    beq +
    dec mett
_x  rts
+   inc metn
    jsr rnd
    and #127
    clc
    adc #200                    ; a while until the next pair
    sta mett
    lda metn
    lsr a
    bcc +
    lda #35                     ; the second follows the first
    sta mett
+   jsr rnd
    pha
    and #127
    clc
    adc #16                     ; where on screen it is halfway down
    adc cam
    asl a
    asl a
    asl a
    asl a
    sta sx
    lda #14
    sta t0
    lda #-52*16
    sta t2
    pla
    bpl +
    lda #-14
    sta t0
    lda #52*16
    sta t2
+   lda sx
    clc
    adc t2
    cmp #(WORLD-1)*16
    bcs _x                      ; off either end of the world
    sta sx
    lda #-12*16
    sta sy
    lda #21
    sta t1
    lda #5
    jsr newhostile
    ldx #SFX_FALL
    jmp sfx

metland                         ; one lands at sx,sy
    lda sx
    sta bombx
    lda #<>msgmet
    sta hitmsg
    jsr blast
    lda #24
    jsr sparks
    jmp blasthit
