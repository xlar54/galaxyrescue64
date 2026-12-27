; ---------------------------------------------------------------------------
; Game: title, briefing, play
; Positions are 1/16 pixel (unsigned x, signed y); velocities 1/16 pixel per tick
; except the ship's, which are 1/256.
; ---------------------------------------------------------------------------
M_TITLE = 0
M_BRIEF = 1
M_PLAY  = 2
M_OVER  = 3
M_CLEAR = 4
M_WON   = 5
M_MAP   = 8
M_LAND  = 7                     ; the rocket arrives, our ship comes out
M_LIFT  = 6                     ; everyone is off the ground: the rocket leaves
SHIPH   = 10                    ; ship centre to landing pads
DECKX   = 38                    ; habitat to the middle of its deck
MAXHULL = 8
SHIPS   = 4
THRUST  = 17                    ; main engine, against gravity of 2-7
SIDE    = 9                     ; side jets
MAXVX   = 600
MAXVY   = 540
SHTIME  = 150                   ; force field: ticks it lasts
SHFULL  = 180                   ; ticks to recharge
SOFT    = 240                   ; fastest safe touchdown on a deck
PADX    = WORLD/2
ROCKX   = PADX+56               ; the evacuation rocket
ROCKH   = 96
IGNITE  = 130                   ; launch clock: engines lit
LIFTOFF = 185

game
title
    jsr parkrocket
    lda #M_TITLE
    sta mode
    lda #2
    sta mon
    stz engine
    lda #1
    jsr setscr
    jsr titlehud
    ldx #<>msgtitle
    jsr message
-   jsr runframe
    lda joyhit
    and #$30
    beq -
    jsr hudinit                 ; the instruments
    lda #SHIPS
    sta lives
    stz round
    stz score
    stz score+2
    stz level
nextsector
    lda level
    jsr galmap                  ; fly there
    lda #M_BRIEF
    sta mode
    jsr buildlevel
    stz scr
    lda #1
    sta mon
    stz sxt
    jsr newsector
    jsr hudupdate
    ldx #<>msgbrief
    jsr message
    lda #300*16
    sta camq
    lda #20
    sta panv
-   jsr runframe
    lda joyhit
    and #$30
    beq -
    jsr startland
-   jsr runframe
    lda mode
    cmp #M_PLAY
    beq +
    lda joyhit                  ; fire skips it
    and #$30
    beq -
    jsr endland
+   stz engine
    ldx #<>msggo
    jsr message
play
    jsr runframe
    lda mode
    cmp #M_PLAY
    beq play
    cmp #M_LIFT
    beq play
    stz engine
    stz joyhit
    lda #100                    ; let the ending be seen before fire counts
    sta endt
-   jsr runframe
    lda endt
    bne -
    lda joyhit
    and #$30
    beq -
    lda mode
    cmp #M_OVER
    bne +
    jmp title
+   lda level
    inc a
    cmp #5
    bcc +
    lda #5                      ; everyone is safe: home
    jsr galmap
    inc round
    lda #0
+   sta level
    lda lives
    cmp #5
    bcs +
    inc lives
+   jmp nextsector

; ---------------------------------------------------------------------------
; One displayed frame: as many 1/50 s ticks as have passed, then draw
; ---------------------------------------------------------------------------
runframe
-   lda flipreq
    beq +
    jsr idlefill
    bra -
+   lda tcount
    sec
    sbc ltick
    beq -
    cmp #4
    bcc +
    lda #3
+   sta i2
    lda tcount
    sta ltick
    jsr readjoy
    lda joy                     ; new presses, for the menus
    eor joyold
    and joy
    sta joyhit
    lda joy
    sta joyold
-   lda i2
    pha
    jsr tick
    pla
    sta i2
    dec i2
    bne -
    inc frame
    jsr render
    lda frame
    and #3
    bne +
    lda mode
    beq +
    jsr hudupdate
+   lda mode
    cmp #M_PLAY
    bne +
    lda frame
    lsr a
    bcc _ra
    jsr descent
    bra +
_ra lsr a
    bcc +
    jsr radar
+   rts

readjoy
    a8
    stz $dc02
    lda #$ff
    sta $dc00
    lda $dc00                   ; joystick in port 2
    eor #$ff
    and #$1f
    sta joy
    lda #$ff
    sta $dc02
    lda #$fd                    ; W A S
    sta $dc00
    lda $dc01
    bit #$02
    bne +
    pha
    lda #1
    tsb joy
    pla
+   bit #$20
    bne +
    pha
    lda #2
    tsb joy
    pla
+   bit #$04
    bne +
    lda #4
    tsb joy
+   lda #$fb                    ; D
    sta $dc00
    lda $dc01
    bit #$04
    bne +
    lda #8
    tsb joy
+   lda #$7f                    ; space: force field
    sta $dc00
    lda $dc01
    bit #$10
    bne +
    lda #$20
    tsb joy
+   lda #$fe                    ; return: cannon
    sta $dc00
    lda $dc01
    bit #$02
    bne +
    lda #$10
    tsb joy
+   lda #$ff
    sta $dc00
    lda dbgjoy
    tsb joy
    stz joy+1
    a16
    rts

tick
    lda scr
    beq +
    jmp scrtick
+   lda endt
    beq +
    dec endt
+   lda mode
    cmp #M_PLAY
    bcs gametick
; briefing: a slow flight along the sector
    lda camq
    clc
    adc panv
    sta camq
    cmp #CAMMAX*16
    bcs _turn
    cmp #16
    bcs +
_turn
    sec
    sbc panv
    sta camq
    lda panv
    neg
    sta panv
+   lda camq
    clc
    adc #80*16
    sta pxq
    lda tcount
    and #127
    asl a
    tax
    cpx #128
    bcc +
    txa
    eor #$ff
    tax
+   txa
    clc
    adc #74*16
    sta pyq
    lda #1                      ; engine lit, side jet to match the drift
    sta burn
    lda #2
    ldy panv
    bpl +
    dec a
+   sta sidej
    stz dead
    stz inv
    lda camq
    lsr a
    lsr a
    lsr a
    lsr a
    sta cam
    rts

gametick
    lda lph
    beq +
    cmp #2
    beq _land
    jmp lifttick
_land
    jmp landtick
+   jsr craft
    jsr camera
    jsr pods
    jsr people
    jsr shots
    jsr hostiles
    jsr crawlers
    jsr turrets
    jsr drones
    jsr vents
    jsr meteors
    jsr blasts
    jsr particles
    lda mode
    cmp #M_PLAY
    bne _x
    lda total                   ; finished?
    sec
    sbc lost
    cmp quota
    bcc _fail
    lda saved
    clc
    adc lost
    cmp total
    bcc _x
    jmp endgame
_fail
    lda dead
    bne _x
    lda #M_OVER
    sta mode
    ldx #<>msgfail
    jmp message
_x  rts

; ---------------------------------------------------------------------------
newsector
    stz raid
    stz raidt
    stz metn
    lda #350
    sta mett
    stz skymv
    stz glnew
    jsr parkrocket
    ldx #0                      ; clear every object
-   stz $c000,x
    inx
    inx
    cpx #objend-$c000
    bcc -
    stz saved
    stz lost
    stz cargo
    stz total
    stz ptn
    stz endt
    stz dead
    lda #MAXHULL
    sta hull
    lda lquota
    sta quota
    lda #500
    sta drnt
    ldx #0
_p  stz podst,x
    stz podt,x
    cpx lpods
    bcs +
    lda #8
    sta podt,x                  ; people still inside
    clc
    adc total
    sta total
+   inx
    inx
    cpx #NPOD*2
    bne _p
    ldx #0
_c  cpx lcrawl
    bcs _tu
    lda lcrx,x
    asl a
    asl a
    asl a
    asl a
    sta cx,x
    lda #2
    sta cst,x
    sta cdir,x
    lda #90
    sta ccool,x
    inx
    inx
    bra _c
_tu ldx #0
-   lda lturx,x
    beq +
    lda #3
    sta tst,x
    lda #100
    sta tcool,x
+   inx
    inx
    cpx #NT*2
    bne -
_x  rts

placecraft
    stz shsc
    lda #1                      ; already down: nobody gets crushed
    sta docked
    lda #PADX*16
    sta pxq
    ldx #PADX
    lda HN,x
    and #$ff
    sec
    sbc #SHIPH
    asl a
    asl a
    asl a
    asl a
    sta pyq
    stz pvx
    stz pvy
    stz face
    stz burn
    stz sidej
    stz prx
    stz pry
    stz dead
    lda #MAXHULL
    sta hull
    lda #100
    sta inv
    stz shon
    lda #SHFULL
    sta shch
    rts

; ---------------------------------------------------------------------------
; The craft
; ---------------------------------------------------------------------------
craft
    lda dead
    beq _alive
    dec dead
    bne _x
    lda lives
    bne +
    lda #M_OVER
    sta mode
    ldx #<>msgover
    jmp message
+   jmp placecraft
_x  rts
_alive
    lda mode
    cmp #M_PLAY
    beq +
    stz joy
+   lda inv
    beq +
    dec inv
; force field
+   lda shon
    beq +
    dec shon
    bra _eng
+   lda shch
    cmp #SHFULL
    bcs _rdy
    inc shch
    bra _eng
_rdy
    lda joy
    and #$20
    beq _eng
    lda #SHTIME
    sta shon
    stz shch
    ldx #SFX_FIELD
    jsr sfx
_eng
; engines: up = main, left/right = side jets. Nothing else slows us: no hover, no brakes.
    stz burn
    stz sidej
    stz engine
    lda pvy                     ; gravity of this world
    clc
    adc lgrav
    sta pvy
    lda joy
    and #4
    beq +
    lda pvx
    sec
    sbc #SIDE
    sta pvx
    lda #1
    sta sidej
    sta face
+   lda joy
    and #8
    beq +
    lda pvx
    clc
    adc #SIDE
    sta pvx
    lda #2
    sta sidej
    stz face
+   lda sidej
    beq _dmp
    lda #$1800
    sta engine
    bra +
_dmp                            ; jets off: sideways drift slowly dies away
    lda pvx
    absa
    cmp #64
    bcc +
    lda pvx
    asr
    asr
    asr
    asr
    asr
    asr
    neg
    clc
    adc pvx
    sta pvx
+   lda joy
    and #1
    beq +
    lda pvy
    sec
    sbc #THRUST
    sta pvy
    inc burn
    lda #$0700
    sta engine
+   lda #MAXVX
    sta t2
    lda pvx
    jsr clampv
    sta pvx
    lda #MAXVY
    sta t2
    lda pvy
    jsr clampv
    sta pvy
    jsr exhaust
    lda pvx                     ; move, carrying the fraction
    clc
    adc prx
    pha
    and #15
    sta prx
    pla
    asr
    asr
    asr
    asr
    clc
    adc pxq
    cmp #40*16
    bcs +
    stz pvx
    lda #40*16
+   cmp #(WORLD-40)*16
    bcc +
    stz pvx
    lda #(WORLD-40)*16
+   sta pxq
    lda pvy
    clc
    adc pry
    pha
    and #15
    sta pry
    pla
    asr
    asr
    asr
    asr
    clc
    adc pyq
    cmp #14*16
    bpl +
    stz pvy
    lda #14*16
+   sta pyq
; ground
    lda pxq
    lsr a
    lsr a
    lsr a
    lsr a
    sta sx
    tax
    lda HN-6,x
    and #$ff
    sta t0
    lda HN,x
    and #$ff
    cmp t0
    bcs +
    sta t0
+   lda HN+6,x
    and #$ff
    cmp t0
    bcs +
    sta t0
+   lda docked
    sta wasdock
    stz docked
    lda pyq
    lsr a
    lsr a
    lsr a
    lsr a
    clc
    adc #SHIPH
    sec
    sbc t0
    bmi _air
    sta t3                      ; touching, this deep
    lda t0
    sec
    sbc #SHIPH
    asl a
    asl a
    asl a
    asl a
    sta pyq
    jsr deck
    sta t5
    bne _deck
    lda shon                    ; open ground: the field bounces us off...
    beq _crash
    lda #-220
    sta pvy
    lda t3
    cmp #6
    bcc _air
    lda pvx
    neg
    asr
    sta pvx
    bra _air
_crash                          ; ...without it that is the end of the ship
    stz inv
    lda #1
    sta hull
    jsr hurt
    bra _air
_deck
    lda t3
    cmp #6
    bcc +
    lda pvx                     ; hit the side of the deck
    neg
    asr
    sta pvx
    jsr hurt
    bra _air
+   lda pvy
    bmi _air
    ldx wasdock
    bne +
    jsr crush                   ; coming down on top of people
    jsr deck                    ; (that used t5)
    sta t5
    lda pvy
+   cmp #SOFT
    bcc +
    lsr a                       ; too hard: the field bounces us off,
    neg
    sta pvy
    lda shon
    bne _air
    stz inv                     ; otherwise ship and passengers are lost
    lda #1
    sta hull
    sta hard
    jsr hurt
    stz hard
    bra _air
+   stz pvy
    lda t5
    sta docked
    lda pvx                     ; the pads grip
    asr
    asr
    neg
    clc
    adc pvx
    sta pvx
    clc
    adc #16
    cmp #32
    bcs _air
    lda sidej
    bne _air
    stz pvx
_air
; cannon
    lda cool
    beq +
    dec cool
    bra _gx
+   lda joy
    and #$10
    beq _gx
    ldx #0
-   lda bst,x
    beq _fire
    inx
    inx
    cpx #NB*2
    bne -
_gx jmp station
; Moving or pushing left or right: plasma, the way we are travelling. Otherwise fire
; lets go a bomb.
_fire
    lda sidej
    bne _plas
    lda pvx
    absa
    cmp #64                     ; a quarter pixel a tick: as good as still
    bcs _plas
    jmp _bomb
_plas
    lda #8
    sta cool
    lda #27
    sta bst,x
    lda pvx
    absa
    sta t0                      ; |vx|
    lda pvy
    neg
    bpl +
    lda #0
+   sta t1                      ; speed upwards, 0 if falling
    cmp #48
    bcc _side
    ldy #A_UP                   ; mostly up?
    lsr a
    cmp t0
    bcs _go
    lda t0                      ; mostly sideways?
    lsr a
    cmp t1
    bcs _side
    ldy #A_DIAG
    bra _lr
_side
    ldy #A_SIDE
_lr lda t0                      ; hardly moving: the way we last pushed
    cmp #32
    bcs +
    lda face
    bne _left
    bra _go
+   lda pvx
    bpl _go
_left
    iny
    iny
_go lda pvx                     ; the ship's own speed is added
    asr
    asr
    asr
    asr
    clc
    adc aimx,y
    sta bvx,x
    lda pvy
    asr
    asr
    asr
    asr
    clc
    adc aimy,y
    sta bvy,x
    lda aimx,y                  ; start clear of the hull
    asl a
    clc
    adc pxq
    sta bx,x
    lda aimy,y
    asl a
    clc
    adc pyq
    sta by,x
    tya
    lsr a
    tay
    lda bolts,y
    and #$ff
    sta btp,x
    ldx #SFX_PLASMA
    jsr sfx
    jmp station
_bomb                           ; keeps the ship's sideways speed, and falls
    lda #18
    sta cool
    lda #120
    sta bst,x
    lda #4
    sta btp,x
    lda pvx
    asr
    asr
    asr
    asr
    sta bvx,x
    lda #12
    sta bvy,x
    lda pxq
    sta bx,x
    lda pyq
    clc
    adc #12*16
    sta by,x
    ldx #SFX_DROP
    jsr sfx
    jmp station
bolts .byte 0,0,2,3,1
A_SIDE = 0
A_DIAG = 4
A_UP   = 8
aimx .sint 100,-100,72,-72,0
aimy .sint 0,0,-72,-72,-100

; exhaust: short-lived particles thrown out of whichever engines are lit
exhaust
    lda burn
    beq _s
    ldy #2
-   phy
    jsr puff
    jsr rnd
    and #15
    sec
    sbc #8
    clc
    adc ptvx,x
    sta ptvx,x
    jsr rnd
    and #15
    clc
    adc #26
    sta ptvy,x
    lda pyq
    clc
    adc #10*16
    sta pty,x
    ply
    dey
    bne -
_s  lda sidej
    beq _x
    jsr puff
    lda sidej
    cmp #1
    beq +
    lda #-34
    sta ptvx,x
    lda pxq
    sec
    sbc #12*16
    bra ++
+   lda #34
    sta ptvx,x
    lda pxq
    clc
    adc #12*16
+   sta ptx,x
    jsr rnd
    and #7
    sec
    sbc #4
    sta ptvy,x
    lda pyq
    sta pty,x
_x  rts
puff                            ; next particle -> X, at the ship, moving with it
    ldx ptn
    inx
    inx
    cpx #NPT*2
    bcc +
    ldx #0
+   stx ptn
    jsr rnd
    and #7
    clc
    adc #5
    sta ptl,x
    and #1
    ora #2
    sta ptc,x
    lda pxq
    sta ptx,x
    lda pvx
    asr
    asr
    asr
    asr
    sta ptvx,x
    rts

; lose a hull point (ignored while the shield is up)
hurt
    lda inv
    ora dead
    ora shon                    ; the field stops everything
    bne _x
    lda mode
    cmp #M_PLAY
    bne _x
    lda #80
    sta inv
    lda #6
    sta shake
    ldx #SFX_HIT
    jsr sfx
    dec hull
    bne _x
    lda #130
    sta dead
    dec lives
    ldy cargo
    stz cargo                   ; everyone aboard bails out and waits below
    phy
    ldx #0
-   lda pst,x
    cmp #4
    bne +
    lda hard
    beq _bail
    lda #7                      ; or not
    sta pst,x
    inc lost
    bra +
_bail
    jsr bailout
+   inx
    inx
    cpx #NP*2
    bne -
    lda pxq
    sta sx
    lda pyq
    sta sy
    jsr blast
    lda #30
    jsr sparks
    ldx #SFX_CRASH
    jsr sfx
    ply
    ldx #<>msgdown
    lda hard
    beq +
    ldx #<>msghard
    cpy #0
    beq +
    ldx #<>msghard2
+   jsr message
_x  rts

; what the ship is over: A = 0 open ground, 1 station pad, 2+ habitat deck
deck
    lda sx
    sec
    sbc #PADX
    absa
    cmp #31
    bcs +
    lda #1
    rts
+   ldx #0
-   cpx lpods
    bcs +
    lda lpodx,x
    clc
    adc #DECKX
    sec
    sbc sx
    absa
    cmp #21
    bcc _y
    inx
    inx
    bra -
+   lda #0
    rts
_y  txa
    inc a
    inc a
    rts

; ---------------------------------------------------------------------------
; Down at the station: people out, hull patched. Doors stay shut inside the field.
; ---------------------------------------------------------------------------
station
    lda boardt
    beq +
    dec boardt
+   lda dead
    bne _x
    lda docked
    cmp #1
    bne _x
    lda hull
    cmp #MAXHULL
    bcs +
    lda tcount
    and #15
    bne +
    inc hull
+   lda shon
    ora boardt
    bne _x
    lda cargo
    beq _x
    ldx #0
-   lda pst,x
    cmp #4
    beq +
    inx
    inx
    cpx #NP*2
    bne -
_x  rts
+   lda #6
    sta pst,x
    lda pxq
    sta psx,x
    dec cargo
    lda #12
    sta boardt
    ldx #SFX_LIFT
    jmp sfx

camera
    lda pvx                     ; look ahead
    asr
    clc
    adc pxq
    sec
    sbc #80*16
    bpl +                       ; world is wider than 2048 pixels: only a wrap below 0 is huge
    cmp #$f000
    bcc +
    lda #0
+   sec
    sbc camq
    asr
    asr
    asr
    asr
    clc
    adc camq
    bpl +
    cmp #$f000
    bcc +
    lda #0
+   cmp #CAMMAX*16
    bcc +
    lda #CAMMAX*16
+   sta camq
    lsr a
    lsr a
    lsr a
    lsr a
    sta cam
    rts

; ---------------------------------------------------------------------------
; Pods open when they hear us; people come out one at a time
; ---------------------------------------------------------------------------
pods
    ldx #0
_l  lda podt,x
    beq _n
    lda podst,x
    bne _open
    lda lpodx,x
    sec
    sbc sx
    absa
    cmp #100
    bcs _n
    lda dead
    bne _n
    lda #24
    sta podst,x
    phx
    ldx #<>msgpod
    jsr message
    plx
    bra _n
_open
    dec podst,x
    bne _n
    lda #24
    ldy podfire,x
    beq +
    lda #6                      ; bombed: out, quickly
+   sta podst,x
    ldy #0
-   lda pst,y
    beq +
    iny
    iny
    cpy #NP*2
    bne -
    bra _n
+   lda #1
    sta pst,y
    dec podt,x
    lda lpodx,x
    asl a
    asl a
    asl a
    asl a
    sta psx,y
    phx
    phy
    jsr rnd                     ; where to stand, by the building
    and #511
    sec
    sbc #256
    ply
    clc
    adc psx,y
    pha
    lda 3,s                     ; (the camp) in ruins: well clear of it
    tax
    lda podfire,x
    beq +
    pla
    sbc #20*16-1
    pha
+   pla
    sta psy,y                   ; (state 1 keeps its spot here; feet follow the ground)
    plx
_n  inx
    inx
    cpx #NPOD*2
    bne _l
    rts

; ground under world position A (1/16) -> A = person's y (1/16)
groundy
    lsr a
    lsr a
    lsr a
    lsr a
    phx
    tax
    lda HN,x
    and #$ff
    sec
    sbc #9
    asl a
    asl a
    asl a
    asl a
    plx
    rts

people
    ldx #0
_l  lda pst,x
    beq _n
    asl a
    tay
    lda ptab,y
    sta t5
    jmp (t5)
_n  inx
    inx
    cpx #NP*2
    bne _l
    rts
ptab .word _n,_wait,_n,_n,_n,_n,_run,_n,_drop
_wait
    lda docked                  ; only once a ship is down on the deck, open, with room
    cmp #2
    bcc _home
    lda shon
    bne _home
    lda cargo
    cmp #8
    bcs _home
    lda psx,x
    sec
    sbc pxq
    sta t0
    absa
    cmp #96*16
    bcs _home
    cmp #4*16
    bcc _grab
    lda t0                      ; run for it
    bmi _right
    lda #-11
    bra _step
_right
    lda #11
_step
    clc
    adc psx,x
    sta t1
    lsr a
    lsr a
    lsr a
    lsr a
    tay
    lda PF,y                    ; never into the lava
    and #$ff
    bne _n
    lda t1
    sta psx,x
    bra _n
_home
    lda psy,x                   ; otherwise back to the building, off the deck
    sec
    sbc psx,x
    sta t0
    clc
    adc #16
    cmp #32
    bcc _n
    lda t0
    bmi +
    lda #11
    bra _step
+   lda #-11
    bra _step
_grab
    lda boardt
    bne _n
    lda #9
    sta boardt
    lda #4
    sta pst,x
    inc cargo
    lda #$0010
    jsr addscore
    phx
    ldx #SFX_LIFT
    jsr sfx
    plx
    lda cargo
    cmp #8
    bne _n2
    phx
    ldx #<>msgfull
    jsr message
    plx
_n2 jmp _n

_drop
    lda psx,x
    jsr groundy
    sta t0
    lda psy,x
    clc
    adc #40
    sta psy,x
    cmp t0
    bmi _n3
    lda psx,x                   ; down: solid ground, or lava?
    sta sx
    lsr a
    lsr a
    lsr a
    lsr a
    tay
    lda PF,y
    and #$ff
    bne _burn
    jsr walkto
_n3 jmp _n
_burn
    lda #7
    sta pst,x
    inc lost
    lda t0
    sta sy
    phx
    lda #14
    jsr sparks
    ldx #SFX_LAVA
    jsr sfx
    ldx #<>msglava
    jsr message
    plx
    jmp _n
_run                            ; to the rocket's hatch, from either side
    lda psx,x
    cmp #(ROCKX+1)*16
    bcs +
    adc #13
    bra ++
+   sec
    sbc #13
+   sta psx,x
    jsr groundy
    sta psy,x
    lda psx,x
    sec
    sbc #ROCKX*16
    cmp #2*16
    bcs _n2
    lda #7
    sta pst,x
    inc saved
    lda #$0050
    jsr addscore
    phx
    ldx #SFX_SAVE
    jsr sfx
    plx
    jmp _n

; person X jumps clear of the wreck, landing within 16 pixels
bailout
    lda #8
    sta pst,x
    jsr rnd
    and #511
    sec
    sbc #256
    clc
    adc pxq
    sta psx,x
    lda pyq
    sta psy,x
    rts

; person X, on open ground: walk to the nearest deck, or the station, that has no
; lava in the way
walkto
    lda psx,x
    lsr a
    lsr a
    lsr a
    lsr a
    sta t0                      ; where they are
    lda #$7fff
    sta t1                      ; nearest so far
    lda #PADX
    sta t2                      ; and where that is
    jsr _try
    ldy #0
-   cpy lpods
    bcs +
    lda lpodx,y
    sta t3
    phy
    jsr _try2
    ply
    iny
    iny
    bra -
+   lda t2
    cmp #PADX
    bne +
    lda #6
    sta pst,x
    rts
+   lda #1
    sta pst,x
    lda t4
    asl a
    asl a
    asl a
    asl a
    sta psy,x
    rts
_try
    lda #PADX
    sta t3
_try2
    lda t3
    sec
    sbc t0
    absa
    cmp t1
    bcs _no
    pha
    ldy #0
-   cpy lpits
    bcs _ok
    lda lpitx,y                 ; pit between the two?
    cmp t0
    lda #0
    rol a
    sta t5
    lda lpitx,y
    cmp t3
    lda #0
    rol a
    cmp t5
    bne _blk
    iny
    iny
    bra -
_ok pla
    sta t1
    lda t3
    sta t2
    sta t4
    rts
_blk
    pla
_no rts

; people within 5 pixels of ground impact at sx (1/16) are lost
; the ship touches down: anyone right under it is killed
crush
    ldx #0
_l  lda pst,x
    cmp #1
    beq +
    cmp #6
    bne _n
+   lda psx,x
    sec
    sbc pxq
    clc
    adc #10*16
    cmp #20*16
    bcs _n
    lda #<>msgcrush
    jsr killman
_n  inx
    inx
    cpx #NP*2
    bne _l
    rts

killman                         ; person X, message A
    sta t2
    lda #7
    sta pst,x
    inc lost
    lda psx,x
    sta sx
    jsr groundy
    clc
    adc #6*16
    sta sy
    phx
    lda #8
    jsr sparks
    ldx #SFX_FALL
    jsr sfx
    ldx t2
    jsr message
    plx
    rts

squash
    ldx #0
-   lda pst,x
    cmp #1
    bne +
    lda psx,x
    sec
    sbc sx
    clc
    adc #5*16
    cmp #10*16
    bcs +
    lda #7
    sta pst,x
    inc lost
    phx
    ldx #SFX_FALL
    jsr sfx
    ldx #<>msglost
    jsr message
    plx
+   inx
    inx
    cpx #NP*2
    bne -
    rts

; ---------------------------------------------------------------------------
; Our shots
; ---------------------------------------------------------------------------
shots
    ldx #0
_l  lda bst,x
    bne +
_n  inx
    inx
    cpx #NB*2
    bne _l
    rts
+   dec bst,x
    lda btp,x
    cmp #4
    bne +
    inc bvy,x                   ; bombs fall faster and faster
    inc bvy,x
+   lda bx,x
    clc
    adc bvx,x
    sta bx,x
    sta sx
    lsr a
    lsr a
    lsr a
    lsr a
    cmp #WORLD
    bcs _gone
    tay
    lda by,x
    clc
    adc bvy,x
    sta by,x
    sta sy
    bmi _gone
    lsr a
    lsr a
    lsr a
    lsr a
    sta t0
    lda HN,y
    and #$ff
    cmp t0
    bcs _air
    phx                         ; hit the ground
    lda btp,x
    cmp #4
    bne +
    jsr bombhit
+   lda #4
    jsr sparks
    plx
_gone
    stz bst,x
    bra _n
_air
    ldy #0                      ; drones
-   lda dst,y
    beq +
    cmp #3
    beq +
    lda dx,y
    sec
    sbc sx
    clc
    adc #12*16
    cmp #24*16
    bcs +
    lda dy,y
    sec
    sbc sy
    clc
    adc #13*16
    cmp #26*16
    bcs +
    stz bst,x
    phx
    phy
    lda #5
    jsr sparks
    ply
    plx
    lda dhp,y
    dec a
    sta dhp,y
    bne _n1
    phx
    jsr killdrone
    plx
_n1 jmp _n
+   iny
    iny
    cpy #ND*2
    bne -
    lda btp,x                   ; bombs go off on the ground, not on the way
    cmp #4
    beq _mi
    ldy #0                      ; crawlers
-   lda cst,y
    beq _nc
    lda cx,y
    sec
    sbc sx
    clc
    adc #11*16
    cmp #22*16
    bcs _nc
    lda cx,y
    jsr groundy
    sec
    sbc sy
    clc
    adc #5*16                   ; from 5 above to the ground
    cmp #16*16
    bcs _nc
    stz bst,x
    phx
    phy
    lda #5
    jsr sparks
    ply
    lda cst,y
    dec a
    sta cst,y
    bne _hc
    lda cx,y
    sta sx
    jsr groundy
    sta sy
    jsr blast
    lda #20
    jsr sparks
    lda #$0150
    jsr addscore
_hc plx
    jmp _n
_nc iny
    iny
    cpy #NC*2
    bne -
    ldy #0                      ; turrets
-   lda tst,y
    beq _nt
    lda lturx,y
    asl a
    asl a
    asl a
    asl a
    sta t1
    sec
    sbc sx
    clc
    adc #9*16
    cmp #18*16
    bcs _nt
    lda t1
    jsr groundy
    sec
    sbc sy
    clc
    adc #9*16
    cmp #20*16
    bcs _nt
    stz bst,x
    phx
    phy
    lda #5
    jsr sparks
    ply
    lda tst,y
    dec a
    sta tst,y
    bne _ht
    lda t1
    sta sx
    jsr groundy
    sta sy
    jsr blast
    lda #24
    jsr sparks
    lda #$0250
    jsr addscore
_ht plx
    jmp _n
_nt iny
    iny
    cpy #NT*2
    bne -
_mi ldy #0                      ; rockets and meteorites can be shot down
-   lda est,y
    cmp #4
    bcc _nm
    lda ex,y
    sec
    sbc sx
    clc
    adc #7*16
    cmp #14*16
    bcs _nm
    lda ey,y
    sec
    sbc sy
    clc
    adc #10*16
    cmp #20*16
    bcs _nm
    stz bst,x
    lda #0
    sta est,y
    phx
    jsr blast
    lda #$0050
    jsr addscore
    plx
    jmp _n
_nm iny
    iny
    cpy #NE*2
    bne -
    jmp _n

killdrone                       ; drone Y
    lda #3
    sta dst,y
    lda #0
    sta dtm,y
    lda dx,y
    sta sx
    lda dy,y
    sta sy
    lda #20
    jsr sparks
    lda #$0100
    jsr addscore
    ldx #SFX_BOOM
    jmp sfx

; ---------------------------------------------------------------------------
; Hostile shots, shells, lava bombs
; ---------------------------------------------------------------------------
; new one of type A at sx,sy with velocity t0,t1. carry set if none free
newhostile
    ldy #0
    pha
-   lda est,y
    beq +
    iny
    iny
    cpy #NE*2
    bne -
    pla
    sec
    rts
+   pla
    sta est,y
    lda sx
    sta ex,y
    lda sy
    sta ey,y
    lda t0
    sta evx,y
    lda t1
    sta evy,y
    lda #160
    sta el,y
    clc
    rts

hostiles
    ldx #0
_l  lda est,x
    bne +
_n  inx
    inx
    cpx #NE*2
    bne _l
    rts
+   dec el,x
    beq _gone
    cmp #1
    beq +
    cmp #4
    bcc _fall
    jsr steer                   ; (meteorites only trail smoke)
    bra +
_fall
    lda tcount                  ; these two fall
    lsr a
    bcc +
    inc evy,x
+   lda ex,x
    clc
    adc evx,x
    sta ex,x
    sta sx
    lsr a
    lsr a
    lsr a
    lsr a
    cmp #WORLD
    bcs _gone
    tay
    lda ey,x
    clc
    adc evy,x
    sta ey,x
    sta sy
    bmi _n                      ; above the screen: still flying
    lsr a
    lsr a
    lsr a
    lsr a
    sta t0
    lda HN,y
    and #$ff
    cmp t0
    bcs _air
    lda evy,x                   ; rising out of the ground does not count
    bmi _air
    phx
    lda est,x
    cmp #5
    bne +
    jsr metland
+   lda #7
    jsr sparks
    jsr squash
    plx
_gone
    stz est,x
    bra _n
_air
    lda sx
    sec
    sbc pxq
    clc
    adc #10*16
    cmp #20*16
    bcs _n
    lda sy
    sec
    sbc pyq
    clc
    adc #8*16
    cmp #16*16
    bcs _n
    lda dead
    bne _n
    lda est,x
    stz est,x
    phx
    cmp #4
    bcc +
    sta bombx
    jsr blast                   ; a rocket does twice the damage, a meteorite three times
    lda inv
    ora shon
    bne +
    lda hull
    cmp #2
    bcc +
    dec hull
    lda bombx
    cmp #5
    bne +
    lda hull
    cmp #2
    bcc +
    dec hull
+   lda #8
    jsr sparks
    jsr hurt
    plx
    jmp _n

; ---------------------------------------------------------------------------
; Crawlers: patrol the ground and lob shells
; ---------------------------------------------------------------------------
crawlers
    ldx #0
_l  lda cst,x
    beq _n
    lda tcount
    and #3
    beq _aim
    lda cx,x                    ; look ahead
    clc
    adc cdir,x
    sta t0
    lsr a
    lsr a
    lsr a
    lsr a
    sta t1
    sec
    sbc lcrx,x
    absa
    cmp #110
    bcs _back
    ldy t1
    lda PF-12,y
    ora PF+12,y
    and #$ff
    bne _back
    lda t0
    sta cx,x
    bra _aim
_back
    lda cdir,x
    neg
    sta cdir,x
    lda cx,x                    ; one step the other way, so it cannot stick
    clc
    adc cdir,x
    sta cx,x
_aim
    lda ccool,x
    beq +
    dec ccool,x
    bra _n
+   lda dead
    bne _n
    lda pxq
    sec
    sbc cx,x
    sta t0
    absa
    cmp #80*16
    bcs _n
    lda t0                      ; about a second of flight
    asr
    asr
    asr
    asr
    asr
    asr
    sta t0
    lda #-42
    sta t1
    lda cx,x
    sta sx
    jsr groundy
    sec
    sbc #5*16
    sta sy
    lda #3
    jsr newhostile
    lda ldrate
    lsr a
    sta ccool,x
_n  inx
    inx
    cpx #NC*2
    bne _l
    rts

; rocket X turns towards us for its first two seconds, slower than we can fly
steer
    lda tcount
    and #1
    bne +
    phx                         ; smoke behind it
    lda ex,x
    sta sx
    lda ey,x
    sta sy
    lda #1
    jsr sparks
    plx
+   lda est,x
    cmp #5
    beq _x
    lda tcount
    and #1
    beq _x
    lda el,x
    cmp #60
    bcc _x
    lda dead
    bne _x
    lda evx,x
    sta t1
    lda pxq
    sec
    sbc ex,x
    jsr _turn
    sta evx,x
    lda evy,x
    sta t1
    lda pyq
    sec
    sbc ey,x
    jsr _turn
    sta evy,x
_x  rts
_turn                           ; distance A, speed t1 -> new speed
    asr
    asr
    asr
    asr
    bmi +
    cmp #24                     ; the speed it would like: slower when close
    bcc _w
    lda #24
    bra _w
+   cmp #-24
    bcs _w
    lda #-24
_w  sec
    sbc t1
    beq _k
    bmi +
    lda t1
    inc a
    inc a
    rts
+   lda t1
    dec a
    dec a
    rts
_k  lda t1
    rts

; ---------------------------------------------------------------------------
; Turrets: stand still, and send up a rocket when we pass within half a screen
; ---------------------------------------------------------------------------
turrets
    ldx #0
_l  lda tst,x
    beq _n
    lda tcool,x
    beq +
    dec tcool,x
    bra _n
+   lda dead
    bne _n
    lda lturx,x
    asl a
    asl a
    asl a
    asl a
    sta sx
    sec
    sbc pxq
    absa
    cmp #76*16
    bcs _n
    lda sx
    jsr groundy
    sec
    sbc #6*16
    sta sy
    stz t0
    lda #-20
    sta t1
    lda #4
    jsr newhostile
    bcs _n
    lda #240
    sta tcool,x
    phx
    lda #10
    jsr sparks
    ldx #SFX_ROCKET
    jsr sfx
    plx
_n  inx
    inx
    cpx #NT*2
    bne _l
    rts

; ---------------------------------------------------------------------------
; Drones: wasps cross the screen in a wavy line and take a shot now and then;
; darts home in, but slowly, and overshoot
; ---------------------------------------------------------------------------
drones
    lda dead
    bne _move
    lda drnt
    beq +
    dec drnt
    bra _move
+   lda round
    asl a
    adc ldrn
    jsr moredrones
    cmp #ND*2+1
    bcc +
    lda #ND*2
+   sta t0
    ldx #0
-   cpx t0
    bcs _move
    lda dst,x
    beq _spawn
    inx
    inx
    bra -
_spawn
    jsr dronegap
    sta drnt
    jsr rnd
    and #7
    cmp ldart
    lda #1
    bcs +
    inc a
+   sta dst,x
    lda #1
    sta dhp,x
    stz dtm,x
    stz dvy,x
    lda pyq                     ; level with us, within the open air
    cmp #30*16
    bcs +
    lda #30*16
+   cmp #90*16
    bcc +
    lda #90*16
+   sta dhy,x
    sta dy,x
    lda #11                     ; flying right, or left if it comes from there
    sta dvx,x
    jsr rnd
    bmi +
    lda camq                    ; in from the left
    sec
    sbc #20*16
    bcs ++
+   lda #-11
    sta dvx,x
    lda camq
    clc
    adc #180*16
+   sta dx,x
_move
    ldx #0
_l  lda dst,x
    beq _n
    inc dtm,x
    cmp #3
    bne _fly
    lda dtm,x
    cmp #20
    bcc _n
    stz dst,x
_n  inx
    inx
    cpx #ND*2
    bne _l
    rts
_fly
    cmp #2
    beq _chase
    lda dx,x                    ; wasp: straight on, bobbing 8 pixels
    clc
    adc dvx,x
    sta dx,x
    lda dtm,x
    and #127
    cmp #64
    bcc +
    eor #127
+   asl a
    asl a
    sec
    sbc #126
    clc
    adc dhy,x
    sta dy,x
    bra _gnd
_chase                          ; dart: steers only every fourth tick
    lda #15
    sta t2                      ; top speed
    lda dtm,x
    and #3
    bne _mv
    lda dead
    beq +
    dec dvy,x                   ; nothing to chase: climb away
    bra _mv
+   lda pxq
    cmp dx,x
    bcc +
    inc dvx,x
    bra ++
+   dec dvx,x
+   lda pyq
    sec
    sbc dy,x
    bmi +
    inc dvy,x
    bra _mv
+   dec dvy,x
_mv lda dvx,x
    jsr clampv
    sta dvx,x
    clc
    adc dx,x
    sta dx,x
    lda dvy,x
    jsr clampv
    sta dvy,x
    clc
    adc dy,x
    sta dy,x
_gnd
    lda dx,x                    ; keep off the ground
    lsr a
    lsr a
    lsr a
    lsr a
    cmp #WORLD
    bcs _away
    tay
    lda HN,y
    and #$ff
    sec
    sbc #12
    asl a
    asl a
    asl a
    asl a
    cmp dy,x
    bpl +
    sta dy,x
    lda #-14
    sta dvy,x
+   lda dx,x
    sec
    sbc pxq
    absa
    cmp #340*16
    bcc +
_away
    stz dst,x
    jmp _n
+   cmp #14*16                  ; touching us?
    bcs _shoot
    lda dy,x
    sec
    sbc pyq
    absa
    cmp #13*16
    bcs _shoot
    lda dead
    bne _shoot
    phx
    txy
    jsr killdrone
    jsr hurt
    plx
    jmp _n
_shoot
    lda dst,x
    cmp #1
    bne _n3
    lda dead
    bne _n3
    lda dtm,x
    and #255
    cmp #120
    bne _n3
    lda dx,x                    ; only from the screen
    sec
    sbc camq
    cmp #160*16
    bcs _n3
    lda dx,x
    sta sx
    lda pxq
    sec
    sbc sx
    sta t0
    lda dy,x
    sta sy
    lda pyq
    sec
    sbc sy
    sta t1
-   lda t0                      ; scale the vector down to a shot speed
    clc
    adc #15
    cmp #31
    bcs +
    lda t1
    clc
    adc #15
    cmp #31
    bcc _ok
+   lda t0
    asr
    sta t0
    lda t1
    asr
    sta t1
    bra -
_ok lda #1
    jsr newhostile
_n3 jmp _n

clampv                          ; A -> -t2..t2
    bmi +
    cmp t2
    bcc _x
    lda t2
_x  rts
+   clc
    adc t2
    bpl +
    lda #0
+   sec
    sbc t2
    rts

; ---------------------------------------------------------------------------
; Lava pits throw bombs; everything glows and spits sparks
; ---------------------------------------------------------------------------
vents
    ldx #0
_l  cpx lpits
    bcs _x
    lda lpitx,x
    sec
    sbc cam
    clc
    adc #60
    cmp #280
    bcs _n
    lda lpitx,x
    tay
    lda HN,y
    and #$ff
    asl a
    asl a
    asl a
    asl a
    sta sy
    jsr rnd
    and #255
    clc
    adc #-128
    sta t0
    lda lpitx,x
    asl a
    asl a
    asl a
    asl a
    clc
    adc t0
    sta sx
    phx
    jsr rnd
    and #7
    bne +
    lda #1
    jsr sparks
+   plx
    lda tcount
    clc
    adc venofs,x
-   cmp lvent                   ; every lvent ticks, pits out of step
    bcc +
    sbc lvent
    bra -
+   cmp #0
    bne _n
    jsr rnd
    and #31
    sec
    sbc #16
    sta t0
    jsr rnd
    and #15
    clc
    adc #34
    neg
    sta t1
    lda #2
    jsr newhostile
    phx
    lda #8
    jsr sparks
    ldx #SFX_LAVA
    jsr sfx
    plx
_n  inx
    inx
    bra _l
_x  rts
venofs .word 0,37,71,13

; ---------------------------------------------------------------------------
; Explosions and particles
; ---------------------------------------------------------------------------
blast                           ; at sx,sy
    ldx #0
-   lda xst,x
    beq +
    inx
    inx
    cpx #NX*2
    bne -
    rts
+   lda #1
    sta xst,x
    lda sx
    sta xx,x
    lda sy
    sta xy,x
    ldx #SFX_BOOM
    jmp sfx

blasts
    ldx #0
-   lda xst,x
    beq +
    inc a
    cmp #30
    bcc _s
    lda #0
_s  sta xst,x
+   inx
    inx
    cpx #NX*2
    bne -
    rts

sparks                          ; A particles from sx,sy
    sta t5
-   ldx ptn
    inx
    inx
    cpx #NPT*2
    bcc +
    ldx #0
+   stx ptn
    jsr rnd
    sta t4
    and #31
    clc
    adc #12
    sta ptl,x
    lda t4
    and #1
    ora #2
    sta ptc,x
    lda sx
    sta ptx,x
    lda sy
    sta pty,x
    jsr rnd
    sta t4
    and #31
    sec
    sbc #16
    sta ptvx,x
    lda t4
    xba
    and #31
    sec
    sbc #26
    sta ptvy,x
    dec t5
    bne -
    rts

particles
    ldx #NPT*2-2
_l  lda ptl,x
    beq _n
    dec ptl,x
    lda ptx,x
    clc
    adc ptvx,x
    sta ptx,x
    lda pty,x
    clc
    adc ptvy,x
    sta pty,x
    txa
    lsr a
    eor tcount
    lsr a
    bcc _n
    inc ptvy,x
_n  dex
    dex
    bpl _l
    rts

; ---------------------------------------------------------------------------
; Drawing
; ---------------------------------------------------------------------------
; object position (1/16) in sx,sy -> blx,bly on screen
toscr
    lda sx
    lsr a
    lsr a
    lsr a
    lsr a
    sec
    sbc cam
    sta blx
    lda sy
    asr
    asr
    asr
    asr
    clc
    adc vscr
    sta bly
    rts

render
    lda scr
    beq +
    jmp drawscr
+   lda vscr
    beq +
    jsr bgshift
    jsr attrshift
    jsr skyshift
    inc skymv
    bra _drawn
+   lda skymv
    beq +
    jsr skyback
+   jsr bgcopy
    jsr attrbase
_drawn
    stz bmode
    lda #40
    sta bcmax
    jsr drawrocket
    lda mode
    cmp #M_PLAY
    bcc +
    jsr drawobjects
+   jsr overlay
    jsr hwsprites
    jmp flush

drawobjects
    lda vscr                    ; climbing: the land is out of sight
    bne _pp
; pod doors
    ldx #0
_pd lda podst,x
    beq +
    lda podfire,x               ; no door left
    bne +
    phx
    lda lpodx,x
    sec
    sbc cam
    dec a
    dec a
    sta blx
    lda lpodx,x
    tax
    lda HN,x
    and #$ff
    sec
    sbc #10
    sta bly
    ldx #S_DOOR
    jsr blit
    plx
+   inx
    inx
    cpx #NPOD*2
    bne _pd
; beacon on the tower
    lda tcount
    and #32
    beq +
    lda #PADX-51
    sec
    sbc cam
    sta blx
    lda HN+PADX
    and #$ff
    sec
    sbc #48
    sta bly
    ldx #S_SHOT
    jsr blit
; lamps at both ends of every deck
+   lda tcount
    and #16
    beq _pp
    ldx #0
-   cpx lpods
    bcs _pp
    phx
    lda lpodx,x
    clc
    adc #DECKX
    tay
    sec
    sbc cam
    sbc #18
    sta blx
    lda HN,y
    and #$ff
    sec
    sbc #3
    sta bly
    ldx #S_SHOT
    jsr blit
    lda blx
    clc
    adc #32
    sta blx
    ldx #S_SHOT
    jsr blit
    plx
    inx
    inx
    bra -
; people
_pp jsr drawruins
    ldx #0
_pl lda pst,x
    beq _pn
    cmp #4
    beq _pn
    cmp #7
    beq _pn
    sta t4
    phx
    lda psx,x
    sta sx
    ldy psy,x
    lda t4
    cmp #1
    bne +
    lda psx,x
    jsr groundy
    tay
+   sty sy
    txa
    lsr a
    sta t3                      ; its number, to vary the animation
    lda psy,x
    ldy t4
    cpy #1
    bne +
    sec                         ; waiting: how far from its spot
    sbc psx,x
    clc
    adc #16
+   sta t5
    jsr toscr
    dec blx
    dec blx
    dec blx
    ldx #S_FLOAT0               ; falling from a wreck
    lda t4
    cmp #8
    beq _prun
    ldx #S_RUN0
    lda t4
    cmp #6
    beq _prun
    lda docked
    cmp #2
    bcs _prun
    lda t5
    cmp #32
    bcs _prun
    ldx #S_WAVE0
_prun
    lda t3
    asl a
    asl a
    clc
    adc tcount
    and #8
    beq _pdraw
    inx
    inx
_pdraw
    jsr blit
    plx
_pn inx
    inx
    cpx #NP*2
    bne _pl
; crawlers
    ldx #0
_cl lda cst,x
    beq _cn
    phx
    lda cx,x
    sta sx
    jsr groundy
    sta sy
    jsr toscr
    lda blx
    sec
    sbc #11
    sta blx
    lda bly
    sec
    sbc #6
    sta bly
    ldx #S_CRAWL0
    lda tcount
    and #8
    beq +
    ldx #S_CRAWL1
+   jsr blit
    plx
_cn inx
    inx
    cpx #NC*2
    bne _cl
; turrets, with a rocket on the rail when they are nearly ready
    ldx #0
_tl lda tst,x
    beq _tn
    phx
    ldy #S_TUR0
    lda tcool,x
    cmp #70
    bcs +
    ldy #S_TUR1
+   phy
    lda lturx,x
    tay
    sec
    sbc cam
    sec
    sbc #8
    sta blx
    lda HN,y
    and #$ff
    sec
    sbc #15
    sta bly
    plx
    phx
    jsr blit
    plx
    cpx #S_TUR1                 ; about to fire: a warning lamp
    bne +
    lda tcount
    and #8
    beq +
    lda blx
    clc
    adc #6
    sta blx
    lda bly
    clc
    adc #11
    sta bly
    ldx #S_SHOT
    jsr blit
+   plx
_tn inx
    inx
    cpx #NT*2
    bne _tl
; our shots
    ldx #0
_bl lda bst,x
    beq _bn
    phx
    lda bx,x
    sta sx
    lda by,x
    sta sy
    lda btp,x
    asl a
    pha
    tay
    jsr toscr
    lda blx
    sec
    sbc bohw,y
    sta blx
    lda bly
    sec
    sbc bohh,y
    sta bly
    cpy #8
    beq _bg
    lda blx
    cmp #160
    bcs _bg
    lda gloww,y                 ; the plasma's glow
    sta t0
    lda glowh,y
    sta t1
    lda #$e3
    jsr attrbox
_bg pla
    clc
    adc #S_PLAS0
    tax
_bh jsr blit
    plx
_bn inx
    inx
    cpx #NB*2
    bne _bl
; hostile shots
    ldx #0
_el lda est,x
    beq _en
    sta t4
    phx
    lda ex,x
    sta sx
    lda ey,x
    sta sy
    jsr toscr
    lda t4
    cmp #4
    beq _mis
    cmp #5
    beq _met
    ldx #S_ESHOT
    cmp #2
    bne +
    lda blx
    sec
    sbc #4
    sta blx
    lda bly
    sec
    sbc #6
    sta bly
    ldx #S_BOMB0
    lda tcount
    and #4
    beq +
    ldx #S_BOMB1
+   phx
    lda blx
    cmp #160
    bcs +
    lda #3                      ; the glow recolours the cells it is in
    sta t0
    lda #2
    sta t1
    lda #$28
    jsr attrbox
+   plx
    jsr blit
    plx
    bra _en
_met
    lda blx
    sec
    sbc #7
    sta blx
    lda bly
    sec
    sbc #11
    sta bly
    ldx #S_MET0
    lda tcount
    and #8
    beq +
    inx
    inx
+   jsr blit
    plx
    bra _en
_mis                            ; a rocket, pointing the way it flies
    lda 1,s
    tax
    lda evx,x
    jsr third
    sta t3
    asl a
    clc
    adc t3
    sta t3
    lda evy,x
    jsr third
    clc
    adc t3
    tay
    lda mispic,y
    and #$ff
    pha
    lda blx
    sec
    sbc #4
    sta blx
    lda bly
    sec
    sbc #8
    sta bly
    lda blx
    cmp #160
    bcs +
    lda #3
    sta t0
    sta t1
    lda #$2f
    jsr attrbox
+   plx
    jsr blit
    plx
_en inx
    inx
    cpx #NE*2
    bne _el
; explosions
    ldx #0
_xl lda xst,x
    beq _xn
    phx
    lda xx,x
    sta sx
    lda xy,x
    sta sy
    lda xst,x
    pha
    jsr toscr
    lda blx
    sec
    sbc #12
    sta blx
    lda bly
    sec
    sbc #18
    sta bly
    lda #7
    sta t0
    lda #5
    sta t1
    lda #$28
    jsr attrbox
    pla
    ldy #0
-   cmp #5
    bcc +
    sbc #5
    iny
    bra -
+   tya
    asl a
    clc
    adc #S_BOOM0
    tax
    jsr blit
    plx
_xn inx
    inx
    cpx #NX*2
    bne _xl
    jsr drawsmoke
; force field, flickering as it runs out
    lda shon
    beq _nf
    cmp #30
    bcs +
    and #4
    beq _nf
+   lda pxq
    sta sx
    lda pyq
    sta sy
    jsr toscr
    lda blx
    sec
    sbc #17
    sta blx
    lda bly
    sec
    sbc #17
    sta bly
    lda #9
    sta t0
    lda #5
    sta t1
    lda #$63                    ; blue and cyan against the sky
    jsr attrbox
    lda tcount
    lsr a
    lsr a
    and #3
    cmp #3
    bcc +
    lda #1
+   asl a
    clc
    adc #S_FIELD0
    tax
    jsr blit
_nf
; particles
    ldx #NPT*2-2
_ql lda ptl,x
    beq _qn
    phx
    lda ptx,x
    sta sx
    lda pty,x
    sta sy
    lda ptc,x
    pha
    jsr toscr
    pla
    jsr plot
+   plx
_qn dex
    dex
    bpl _ql
    rts

gloww .word 5,2,4,4
glowh .word 1,4,3,3
bohw .word 8,2,6,6,3
bohh .word 3,12,10,10,7

third                           ; speed A -> 0 backward, 1 about none, 2 forward
    bmi +
    cmp #9
    lda #1
    bcc _x
    inc a
    rts
+   cmp #-8
    lda #1
    bcs _x
    dec a
_x  rts
mispic .byte S_MIS0+14,S_MIS0+12,S_MIS0+10,S_MIS0,S_MIS0,S_MIS0+8,S_MIS0+2,S_MIS0+4,S_MIS0+6

; ---- titles and messages over the picture
overlay
    lda mode
    asl a
    tax
    lda ovtab,x
    sta t5
    jmp (t5)
ovtab .word ov_title,ov_brief,ov_raid,ov_over,ov_clear,ov_won,ov_lift,ov_none
ov_none rts
ov_title
    lda tcount
    and #32
    beq +
    ldx #<>tfire
    lda #11
    ldy #138
    jsr bigat
+   rts
ov_brief
    lda level
    clc
    adc #$31
    a8
    sta tsector+6
    a16
    ldx #<>tsector
    lda #13
    ldy #12
    jsr bigat
    lda lname
    tax
    jsr center
    ldy #32
    jsr bigat
    ldx lgrav                   ; tenths of a G
    ldy #$30
    cpx #10
    bcc +
    iny
    ldx #0
+   a8
    tya
    sta tgrav+8
    txa
    ora #$30
    sta tgrav+10
    a16
    ldx #<>tgrav
    lda #7
    ldy #52
    jsr bigat
    lda tcount
    and #32
    beq +
    ldx #<>tfire
    lda #10
    ldy #116
    jsr bigat
+   rts
ov_over
    ldx #<>tover
    lda #11
    ldy #40
    jmp bigat
ov_clear
    ldx #<>tclear
    lda #9
    ldy #40
    jmp bigat
ov_won
    ldx #<>twon
    lda #4
    ldy #40
    jmp bigat
bigat
    sta blx
    sty bly
    jmp bigtext
center                          ; X = string -> A = column that centres it
    phx
    ldy #20
-   lda $0000,x
    and #$ff
    beq +
    inx
    dey
    bra -
+   tya
    plx
    rts

; ---- hardware sprites: craft (4 layered) and drones
sprput                          ; sprite Y at x = A, y = t0
    cmp #344
    bcs _x                      ; also catches negative
    pha
    tya
    asl a
    tax
    pla
    a8
    sta sprsh,x
    xba
    cmp #0                      ; VICE 3.9 does not set Z from the new low byte
    beq +
    lda bits,y
    tsb sprsh+16
+   lda t0
    sta sprsh+1,x
    lda bits,y
    tsb sprena
    a16
_x  rts
bits .byte 1,2,4,8,16,32,64,128

hwsprites
    a8
    stz sprsh+16
    stz sprena
    stz sprcol
    stz sprcol+1
    ldx #3                      ; cyan; white while just hit
    lda inv
    and #4
    beq +
    ldx #1
+   lda scr
    cmp #2
    bne +
    ldx #8                      ; orange on the map
+   stx sprcol+2
    txa
    sta sprcol+3
    a16
    lda dead
    bne _dr
    lda mode
    cmp #M_BRIEF
    beq _dr
    cmp #M_MAP
    bne +
    lda mapleg                  ; the rocket on its way
    xba
    clc
    adc #<>MAPSHIP
    bra _pic
+   lda shsc
    beq _full
    cmp #6                      ; inside the big rocket
    bcs _dr
    dec a
    xba
    clc
    adc #<>DOCKFR
    bra _pic
_full
    lda sidej                   ; picture: side*8 + burn*4 + running lights
    asl a
    ora burn
    asl a
    asl a
    sta t1
    lda frame
    lsr a
    lsr a
    and #3
    ora t1
    xba                         ; *256
    clc
    adc #<>shipframes
_pic
    sta shipptr
    lda cam
    asl a
    asl a
    asl a
    asl a
    neg
    clc
    adc pxq
    lsr a
    lsr a
    lsr a
    clc
    adc #24-24
    sta t3
    lda pyq
    asr
    asr
    asr
    asr
    clc
    adc #50-10
    clc
    adc vscr
    cmp #250
    bcs _dr                     ; above or below the picture
    sta t0
    ldy #0
    lda t3
    jsr sprput
    ldy #2
    lda t3
    jsr sprput
    lda t3
    clc
    adc #24
    sta t3
    ldy #1
    jsr sprput
    ldy #3
    lda t3
    jsr sprput
_dr lda mode
    cmp #M_PLAY
    bcc _x
    lda scr
    bne _x
    ldx #0
_l  lda dst,x
    beq _n
    sta t1
    phx
    lda dtm,x
    lsr a
    lsr a
    sta t2
    ldy #2                      ; colour
    lda t1
    cmp #1
    beq +
    ldy #4
    cmp #2
    beq +
    ldy #8
    lda t2                      ; exploding: frames 8-11
    cmp #4
    bcc _e
    lda #3
    bra _e
+   lda t2
    and #3
_e  sta t2
    lda t1
    dec a
    asl a
    asl a
    clc
    adc t2
    xba                         ; *64
    lsr a
    lsr a
    clc
    adc #<>droneframes
    sta droneptr,x
    phx
    txa
    lsr a
    tax
    a8
    tya
    sta sprcol+4,x
    a16
    plx
    lda cam
    asl a
    asl a
    asl a
    asl a
    neg
    clc
    adc dx,x
    asr
    asr
    asr
    clc
    adc #12
    sta t3
    lda dy,x
    asr
    asr
    asr
    asr
    clc
    adc #50-10
    bmi _o
    cmp #210
    bcs _o
    sta t0
    txa
    lsr a
    clc
    adc #4
    tay
    lda t3
    jsr sprput
_o  plx
_n  inx
    inx
    cpx #ND*2
    bne _l
_x  rts

tfire   .null "PRESS FIRE"
tsector .null "WORLD 1"
tgrav   .null "GRAVITY 0.0 G"
tover   .null "GAME OVER"
tcount3 .null "3"
tclear  .null "WORLD CLEAR"
twon    .null "COLONY EVACUATED"
msgtitle .null "JOYSTICK 2 OR W A D + RETURN"
msgbrief .null "UP: ENGINE  LEFT/RIGHT: JETS  FIRE: GUN"
msggo   .null "FIND THE PODS - SPACE RAISES THE SHIELD"
msgpod  .null "LAND ON THEIR DECK - NEVER THE GROUND"
msgfull .null "FULL LOAD - RETURN TO THE STATION"
msglava .null "THE LAVA TOOK ONE"
msghard .null "TOO HARD - THE SHIP IS DESTROYED"
msghard2 .null "TOO HARD - EVERYONE ABOARD WAS LOST"
msgbomb .null "YOUR BOMB HIT SOMEONE"
msgcamp .null "YOU HIT A CAMP - GET THEM OUT"
msgmet  .null "A METEORITE HIT SOMEONE"
msgmetc .null "METEORITE HIT A CAMP - GET THEM OUT"
msgcrush .null "YOU LANDED ON SOMEONE"
msgland .null "THE RESCUE ROCKET IS COMING DOWN"
msglost .null "WE LOST ONE DOWN THERE"
msgdown .null "SHIP LOST - THE CREW BAILED OUT"
msgover .null "NO SHIPS LEFT - FIRE TO CONTINUE"
msgfail .null "TOO MANY LOST TO MEET THE QUOTA"
msgboard .null "ALL ABOARD - STAND BY FOR LAUNCH"
msgup   .null "LIFTOFF - LEAVING THIS WORLD BEHIND"
msgclear .null "WORLD EVACUATED - FIRE TO CONTINUE"
