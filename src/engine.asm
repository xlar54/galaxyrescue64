; ---------------------------------------------------------------------------
; Set-up, frame cache, software sprites, flush to the display
; Convention: every routine is entered and left with A, X, Y 16 bit and B = 0
; ---------------------------------------------------------------------------
init
    stz $02
    ldx #$02
    ldy #$03
    lda #zpend-$02-2
    .byte $54,0,0
    stz $0200
    ldx #$0200
    ldy #$0201
    lda #varend-$0200-2
    .byte $54,0,0
    stz VICA                    ; clear all video memory
    ldx #VICA
    ldy #VICA+1
    lda #$3ffe
    .byte $54,0,0
    lda #$ffff
    sta built
    lda #160
    sta blim
    lda #$1234
    sta seed
; MASKTAB: byte of four pixels -> $03 fields where the pixel is transparent
    ldx #0
-   stz t0
    txa
    ldy #4
_m  asl a
    asl a
    sta t1
    and #$300
    php
    asl t0
    asl t0
    plp
    bne +
    lda t0
    ora #3
    sta t0
+   lda t1
    dey
    bne _m
    a8
    lda t0
    sta MASKTAB,x
    a16
    inx
    cpx #256
    bne -
; COL160
    ldx #0
    lda #0
-   sta COL160,x
    clc
    adc #160
    inx
    inx
    cpx #800
    bne -
; cache directory
    ldx #0
    stz t0                      ; offset
    lda #CACHEB
    sta t1
-   a8
    lda t1
    sta @l CBANK,x
    a16
    phx
    txa
    asl a
    tax
    lda t0
    sta @l COFS,x
    plx
    clc
    adc #6400
    cmp #64000
    bcc +
    inc t1
    lda #0
+   sta t0
    inx
    cpx #CAMMAX+1
    bne -
    jsr preshift
    lda #VICA
    ldx #`FLUSHA
    jsr genflush
    lda #VICB
    ldx #`FLUSHB
    jsr genflush
; font
    ldx #0
-   lda @l font,x
    sta $5900,x
    inx
    inx
    cpx #512
    bne -
    ldx #0                      ; sprite pointers
    a8
-   txa
    clc
    adc #($7900-$4000)/64
    sta $5ff8,x
    sta $7ff8,x
    inx
    cpx #8
    bne -
    lda $dd00
    and #$fc
    ora #2
    sta $dd00
    lda #%11111100
    sta $d01c
    stz $d017
    stz $d01d
    stz $d01b
    lda #11
    sta $d025
    lda #1
    sta $d026
    lda #$ff
    sta $dc02
    stz $dc03
; PAL or NTSC: highest raster line
-   lda $d011
    bpl -
    stz t0
-   lda $d012
    cmp t0
    bcc +
    sta t0
+   lda $d011
    bmi -
    lda t0
    cmp #$20
    bcs +
    lda #1
    sta ntsc
+   lda #$70
    sta showd18
    a16
    jsr hudinit
    jsr sndinit
    jmp irqinit

; ---- four pre-shifted copies of every software sprite -> bank SPRB
preshift
    lda #0
    sta pd
    lda #SPRB
    sta pd+2
    ldx #0
_s  stx t5
    lda pd
    sta sprpre,x
    lda sprw,x
    inc a
    tay
    lda #0
-   clc
    adc sprh,x
    dey
    bne -
    sta sprsz,x
    stz t4                      ; phase
_p  lda sprofs,x
    sta ps
    a8
    lda #`ART
    sta ps+2
    a16
    lda sprw,x
    inc a
    sta t3                      ; columns left
    lda #0
    sta t2                      ; first column has nothing to its left
_c  ldy #0
_y  stz t0
    ldx t3
    cpx #1
    beq +                       ; last column: nothing to its right
    lda [ps],y
    and #$ff
    sta t0
+   lda t2
    beq +
    phy                         ; the byte one column back
    tya
    ldx t5
    sec
    sbc sprh,x
    clc
    adc ps
    tax
    lda @l $010000,x
    ply
    and #$ff
    xba
    ora t0
    sta t0
+   ldx t4
    beq +
-   lsr t0
    lsr t0
    dex
    bne -
+   a8
    lda t0
    sta [pd],y
    a16
    iny
    ldx t5
    tya
    cmp sprh,x
    bne _y
    clc
    adc ps
    sta ps
    tya
    clc
    adc pd
    sta pd
    inc t2
    dec t3
    bne _c
    inc t4
    lda t4
    cmp #4
    bne _p
    inx
    inx
    cpx #NSPR*2
    bne _s
    rts

; ---- write the flush code: for each word of the frame
;      lda WORK+n / cmp vic / beq +3 / sta vic
; A = bitmap address, X = bank for the code
genflush
    sta t0
    stx pd+2
    stz pd
    stz t1                      ; row
_r  stz t2                      ; column
_c  lda t2
    asl a
    tax
    lda t1
    asl a
    asl a
    asl a
    clc
    adc COL160,x
    adc #WORK
    sta t3
    ldy #0
    ldx #4
_w  lda #$af                    ; lda long
    sta [pd],y
    iny
    lda t3
    sta [pd],y
    iny
    iny
    lda #$cd01                  ; bank 1, cmp abs
    sta [pd],y
    iny
    iny
    lda t0
    sta [pd],y
    iny
    iny
    lda #$03f0                  ; beq +3
    sta [pd],y
    iny
    iny
    lda #$8d                    ; sta abs
    sta [pd],y
    iny
    lda t0
    sta [pd],y
    iny
    iny
    inc t3
    inc t3
    inc t0
    inc t0
    dex
    bne _w
    tya
    clc
    adc pd
    sta pd
    inc t2
    lda t2
    cmp #40
    bne _c
    inc t1
    lda t1
    cmp #20
    bne _r
    lda #$6b                    ; rtl
    sta [pd]
    rts

; ---- 16-bit xorshift
rnd lda seed
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    asl a
    eor seed
    sta seed
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    lsr a
    eor seed
    sta seed
    xba
    and #$ff00
    eor seed
    sta seed
    rts

; ---------------------------------------------------------------------------
; Frame cache
; ---------------------------------------------------------------------------
; WORK <- background for camera position cam
bgcopy
    ldx cam
    lda @l CVALID,x
    and #$ff
    bne +
    txa
    jsr buildcam
+   ldx cam
    a8
    lda @l CBANK,x
    sta _mv+2
    a16
    txa
    asl a
    tax
    lda @l COFS,x
    tax
    ldy #WORK
    lda #6399
_mv .byte $54,1,0
    phk
    plb
    rts

; the same, vscr rows lower, with empty space above
bgshift
    ldx cam
    lda @l CVALID,x
    and #$ff
    bne +
    txa
    jsr buildcam
+   lda vscr
    cmp #160
    bcs _all
    sta t0                      ; rows of space
    ldx cam
    a8
    lda @l CBANK,x
    sta _mv+2
    a16
    txa
    asl a
    tax
    lda @l COFS,x
    sta t2
    lda #WORK
    sta t3
    lda #40
    sta t1
_c  ldx t3
    lda #0
    sta @l $010000,x
    lda t0
    dec a
    dec a
    bmi +
    txy
    iny
    .byte $54,1,1
+   lda t3
    clc
    adc t0
    tay
    ldx t2
    lda #159
    sec
    sbc t0
_mv .byte $54,1,0
    lda t2
    clc
    adc #160
    sta t2
    lda t3
    clc
    adc #160
    sta t3
    dec t1
    bne _c
    phk
    plb
    rts
_all
    lda #0
    sta @l $010000+WORK
    ldx #WORK
    ldy #WORK+1
    lda #6398
    .byte $54,1,1
    phk
    plb
    rts

; cell colours to match, to the nearest cell
attrshift
    lda vscr
    clc
    adc #4
    lsr a
    lsr a
    lsr a
    cmp #20
    bcc +
    lda #20
+   asl a
    tax
    beq _pl
    cpx #40
    bcs _sky
    lda row40,x
    sta t0
    clc
    adc #ATTR
    tay
    ldx #ATTR+800
    lda #799
    sec
    sbc t0
    .byte $54,1,1
    lda t0
    bra +
_sky
    lda #800
+   dec a
    dec a
    pha
    lda @l $010000+ATTR+800
    sta @l $010000+ATTR
    ldx #ATTR
    ldy #ATTR+1
    pla
    .byte $54,1,1
    phk
    plb
    rts
_pl jmp attrbase

; the sky colours to match -> gl2/gc2, taken over at the flip
skyshift
    ldy #1
    a8
    stz gc2
    a16
    lda vscr
    cmp #158
    bcs _end
    adc #51
    a8
    sta gl2,y
    lda gc0
    sta gc2,y
    iny
    ldx #1
-   lda gl0,x
    cmp #210
    bcs _end8
    clc
    adc vscr
    bcs _end8
    cmp #210
    bcs _end8
    sta gl2,y
    lda gc0,x
    sta gc2,y
    iny
    inx
    bra -
_end8
    a16
_end
    a8
    lda #210
    sta gl2,y
    a16
    inc glnew
    rts

; back on the ground: the world's own sky again
skyback
    ldx #168
-   lda gl0,x
    sta gl2,x
    lda gc0,x
    sta gc2,x
    dex
    dex
    bpl -
    stz skymv
    inc glnew
    rts

; render the background for camera A into its cache slot
buildcam
    sta bcam
    tax
    a8
    lda #1
    sta @l CVALID,x
    lda @l CBANK,x
    sta pd+2
    sta _mv+1
    a16
    inc cachen
    txa
    asl a
    tax
    lda @l COFS,x
    sta pd
    tay
    lda bcam                    ; far layer: one straight copy
    lsr a
    lsr a
    sta t0
    and #3
    clc
    adc #FARB
    a8
    sta _mv+2
    a16
    lda t0
    lsr a
    lsr a
    asl a
    tax
    lda COL160,x
    tax
    lda #6399
_mv .byte $54,0,0
    phk
    plb
    lda bcam
    sta xn
    lsr a
    sta xm
    lda #40
    sta bc
_c  lda xm                      ; middle layer, down to the solid part of the near one
    and #3
    clc
    adc #MIDB
    sta ps+2
    lda xm
    lsr a
    and #$fffe
    tax
    lda COL160,x
    sta ps
    ldx xm
    lda TOPM,x
    and #$ff
    sta yt
    lda OPQM,x
    and #$ff
    sta yo
    ldx xn
    lda OPQN,x
    and #$ff
    sta ye
    jsr vcopy
    lda ye                      ; near layer, down to the bottom
    sta yo
    ldx xn
    lda TOPN,x
    and #$ff
    sta yt
    lda #160
    sta ye
    lda xn
    and #3
    asl a
    adc #NEARB
    sta ps+2
    lda xn
    lsr a
    and #$fffe
    cmp #800
    bcc +
    sbc #800
    inc ps+2
+   tax
    lda COL160,x
    sta ps
    jsr vcopy
    lda pd
    clc
    adc #160
    sta pd
    lda xm
    clc
    adc #4
    sta xm
    lda xn
    clc
    adc #4
    sta xn
    dec bc
    bne _c
    rts

; column [ps] over [pd]: masked rows yt..yo, solid rows yo..ye
vcopy
    ldy yt
    cpy ye
    bcs _x
    lda yo
    cmp ye
    bcc +
    lda ye
+   sta ym
    tay
    lda ye
    sec
    sbc ym
    lsr a
    tax
    bcc +
    a8
    lda [ps],y
    sta [pd],y
    a16
    iny
+   cpx #0
    beq _m
-   lda [ps],y
    sta [pd],y
    iny
    iny
    dex
    bne -
_m  ldy yt
    cpy ym
    bcs _x
    stz idx
    a8
-   lda [ps],y
    beq +
    sta idx
    ldx idx
    lda [pd],y
    and MASKTAB,x
    ora idx
    sta [pd],y
+   iny
    cpy ym
    bne -
    a16
_x  rts

; spare time before the next flip: render one background nobody has asked for yet
idlefill
    lda scr
    bne _x
    lda cachen
    cmp #CAMMAX+1
    bcs _x
    a8
    lda $d011                   ; only if there is time to finish
    bmi _ok
    lda $d012
    cmp #212
    bcs _ok
    cmp #70
    bcc _ok
    a16
    bra _x
_ok a16
    ldy #1                      ; nearest to the camera first
_n  tya
    clc
    adc cam
    cmp #CAMMAX+1
    bcs +
    tax
    lda @l CVALID,x
    and #$ff
    beq _do
+   sty t0
    lda cam
    sec
    sbc t0
    bcc +
    tax
    lda @l CVALID,x
    and #$ff
    beq _do
+   iny
    cpy #40
    bne _n
    ldx fillp
-   lda @l CVALID,x
    and #$ff
    beq _s
    inx
    cpx #CAMMAX+1
    bcc -
    ldx #0
_s  stx fillp
_do txa
    lda @l CVALID,x
    and #$ff
    bne _x
    txa
    jsr buildcam
_x  rts

; ---------------------------------------------------------------------------
; Column address -> pd.  A = column, bmode = target
; ---------------------------------------------------------------------------
coladr
    ldx bmode
    beq _w
    cpx #1
    beq _n
    cpx #2
    beq _f
    ldx #MIDB
    bra +
_w  ldx #1                      ; WORK is at offset 0 of bank 1
    bra +
_f  ldx #FARB
    bra +
_n  ldx #NEARB
    cmp #400
    bcc +
    sbc #400
    inx
+   stx pd+2
    asl a
    tax
    lda COL160,x
    sta pd
    rts

; draw software sprite X at (blx,bly), clipped
blit
    lda sprw,x
    inc a
    sta bw
    lda sprh,x
    sta bh
    sta bcnt
    stz bsy
    lda bly
    bpl +
    neg
    sta bsy
    lda bcnt
    sec
    sbc bsy
    sta bcnt
    bmi _x
    beq _x
    lda #0
+   sta t2                      ; first row on screen
    clc
    adc bcnt
    cmp blim
    bcc +
    lda blim
    sec
    sbc t2
    sta bcnt
    bmi _x
    beq _x
+   lda blx
    and #3
    tay
    lda sprpre,x
    cpy #0
    beq +
-   clc
    adc sprsz,x
    dey
    bne -
+   clc
    adc bsy
    sta ps
    lda #SPRB
    sta ps+2
    lda blx
    asr
    asr
    sta bcol
    stz idx
_c  lda bcol
    cmp bcmax
    bcs _nx
    jsr coladr
    lda pd
    clc
    adc t2
    sta pd
    ldy bcnt
    dey
    a8
-   lda [ps],y
    beq +
    sta idx
    ldx idx
    lda [pd],y
    and MASKTAB,x
    ora idx
    sta [pd],y
+   dey
    bpl -
    a16
_nx lda ps
    clc
    adc bh
    sta ps
    inc bcol
    dec bw
    bne _c
_x  rts

; plot pixel (blx,bly) in colour A (1-3)
plot
    sta t1
    lda bly
    cmp #160
    bcs _x
    lda blx
    lsr a
    lsr a
    cmp bcmax
    bcs _x
    jsr coladr
    lda blx
    and #3
    tax
    asl a
    asl a
    ora t1
    tay
    a8
    lda pixmask,x
    sta t1
    tyx
    ldy bly
    lda [pd],y
    and t1
    ora pixcol,x
    sta [pd],y
    a16
_x  rts
pixmask .byte $3f,$cf,$f3,$fc
pixcol  .byte 0,$40,$80,$c0,0,$10,$20,$30,0,4,8,12,0,1,2,3

; vertical line of colour 3 at blx, rows bly..t2 (winch cable)
vline
    lda blx
    cmp #160
    bcs _x
    and #3
    tax
    lda blx
    phx
    lsr a
    lsr a
    jsr coladr
    plx
    ldy bly
    bpl +
    ldy #0
+   a8
-   cpy t2
    bcs +
    cpy #160
    bcs +
    lda [pd],y
    ora pixlin,x
    sta [pd],y
    iny
    bra -
+   a16
_x  rts
pixlin .byte $c0,$30,$0c,$03

; double-size text: X = string, blx = column 0-39, bly = row; two columns per character
bigtext
    lda #1
    sta pd+2
_l  lda $0000,x
    and #$ff
    beq _x
    inx
    phx
    sec
    sbc #32
    asl a
    asl a
    asl a
    tax
    lda blx
    cmp #39
    bcs _nx
    asl a
    tay
    lda COL160,y
    clc
    adc bly
    sta pd
    ldy #0
_r  lda @l font,x
    and #$ff
    beq _bl
    sta t0
    phx
    and #$f0
    lsr a
    lsr a
    lsr a
    lsr a
    tax
    jsr _put
    lda t0
    and #$0f
    tax
    tya
    clc
    adc #160
    tay
    jsr _put
    tya
    sec
    sbc #160
    tay
    plx
_bl iny
    iny
    inx
    cpy #16
    bne _r
_nx inc blx
    inc blx
    plx
    bra _l
_x  rts
_put
    a8
    lda nib,x
    beq +
    sta idx
    eor #$ff
    sta idx+1
    lda [pd],y
    ora idx
    sta [pd],y
    iny
    lda [pd],y
    ora idx
    sta [pd],y
    iny                         ; drop shadow in colour 1
    lda idx
    and #$55
    sta idx
    lda [pd],y
    and idx+1
    ora idx
    sta [pd],y
    dey
    dey
+   a16
    stz idx
    rts
nib .byte $00,$03,$0c,$0f,$30,$33,$3c,$3f,$c0,$c3,$cc,$cf,$f0,$f3,$fc,$ff

; ---------------------------------------------------------------------------
; Cell colours: base colours per row, objects recolour cells around them
; ---------------------------------------------------------------------------
attrbase
    ldx #ATTR+800
    ldy #ATTR
    lda #799
    .byte $54,1,1
    phk
    plb
    rts

; recolour the cells under pixel box blx,bly, t0 cells wide, t1 high, to A.
; Only cells of open sky: over the hills it would show as solid blocks.
attrbox
    sta t4
    lda blx
    asr
    asr
    sta t2
    lda bly
    asr
    asr
    asr
    sta t3
_r  lda t3
    cmp #20
    bcs _nr
    asl a
    tax
    lda row40,x
    sta t5
    ldy t0
    lda t2
_c  cmp #40
    bcs +
    pha
    jsr opensky
    bcs _sk
    lda 1,s
    adc t5                      ; carry is clear
    tax
    a8
    lda t4
    sta @l $010000+ATTR,x
    a16
_sk pla
+   inc a
    dey
    bne _c
_nr inc t3
    dec t1
    bne _r
    rts
row40 .word range(0,800,40)

; column A, row t3: carry clear if the far and middle hills are both below the cell
opensky
    asl a
    asl a
    sta bcol
    lda t3
    cmp limbrow
    bcs _no
    inc a
    asl a
    asl a
    asl a
    sec
    sbc vscr
    bmi _open                   ; above the top of the old sky
    sta bsy                     ; first row under the cell
    lda cam
    lsr a
    pha
    clc
    adc bcol
    tax
    lda TOPM,x
    and #$ff
    cmp bsy
    pla
    bcc _no
    lsr a
    clc
    adc bcol
    tax
    lda HF,x
    and #$ff
    cmp bsy
    bcc _no
_open
    clc
    rts
_no sec
    rts

; ---------------------------------------------------------------------------
; Send the finished frame to the hidden buffer, changed words only
; ---------------------------------------------------------------------------
flush
    lda back
    bne _b
    jsl FLUSHA
    ldx #798
-   lda @l $010000+ATTR,x
    cmp $5c00,x
    beq +
    sta $5c00,x
+   dex
    dex
    bpl -
    a8
    lda #$70
    bra _e
    .al
_b  jsl FLUSHB
    ldx #798
-   lda @l $010000+ATTR,x
    cmp $7c00,x
    beq +
    sta $7c00,x
+   dex
    dex
    bpl -
    a8
    lda #$f8
_e  .as
    sta nextd18
    a16
    lda back
    eor #1
    sta back
    lda #1
    sta flipreq
    rts
