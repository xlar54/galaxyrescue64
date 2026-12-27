; ---------------------------------------------------------------------------
; SUPER GALAXY RESCUE 64 - a rescue-flight game for the C64 with a 16 MB SuperCPU
; Assemble with 64tass (see build.bat)
; ---------------------------------------------------------------------------
    .cpu "65816"
    .include "zp.asm"
    * = $0801
    .word +, 10
    .byte $9e
    .text "2061",0
+   .word 0
    .cerror * != 2061
    .as
    .xs
start
    sei
    lda $d0bc                   ; bit 7 clear = SuperCPU present
    bpl +
    ldx #0
    beq noscpu
+   sta $d07b                   ; 20 MHz
    sta $d07e                   ; SuperCPU registers on
    lda #$aa                    ; 16 MB fitted? the top bank must not alias
    sta @l $2bff00
    sta @l $6bff00
    sta @l $abff00
    lda #$55
    sta @l $ebff00
    cmp @l $ebff00
    bne noram
    lda #$aa
    cmp @l $2bff00
    bne noram
    cmp @l $6bff00
    bne noram
    cmp @l $abff00
    beq go
noram
    sta $d07f
    ldx #msgram-msgscpu
noscpu
    lda msgscpu,x
    beq +
    jsr $ffd2
    inx
    bne noscpu
+   cli
    rts
msgscpu .byte 13
    .text "GALAXY RESCUE NEEDS A SUPERCPU",13,0
msgram .byte 13
    .text "GALAXY RESCUE NEEDS 16 MB OF SUPERRAM",13,0

go  lda #$35
    sta $01
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #0
    sta $d011
    sta $d015
    sta $d020
    sta $d01a
    clc
    xce
    rep #$30
    .al
    .xl
    ldx #$01ff
    txs
    lda #0
    tcd
    ldx #<>artload              ; unpack the art, clear of video memory
    ldy #<>ART
    lda #`ART
    jsr unpack
    ldx #<>dockload
    ldy #<>DOCKFR
    lda #`DOCKFR
    jsr unpack
    ldx #<>scrload
    ldy #<>SCREENS
    lda #`SCREENS
    jsr unpack
    ldx #<>mapload
    ldy #MAPCODE
    lda #maplen-1
    .byte $54,0,0
    ldx #<>raidload
    ldy #LOWCODE
    lda #raidlen-1
    .byte $54,0,0
    ldx #<>terrload             ; level builder to the RAM under the KERNAL
    ldy #TERRAIN
    lda #terrlen-1
    .byte $54,0,0
    phk
    plb
    a8
    sta $d075                   ; only $4000-$7fff is written through to the C64
    a16
    jsr init
    jmp game

; packed data at X -> bank A, address Y. 0 end, 1-127 literals,
; 128+n: n+3 bytes again from a 16-bit distance back
unpack
    sty $04
    sta $06
    a8
    sta _far+1
    sta _far+2
    a16
_l  lda $0000,x
    inx
    and #$ff
    beq _x
    cmp #$80
    bcs _far0
    tay
    a8
-   lda $0000,x
    sta [$04]
    inx
    rep #$20
    inc $04
    sep #$20
    dey
    bne -
    a16
    bra _l
_far0
    and #$7f
    inc a
    inc a
    pha
    lda $0000,x
    sta $08
    inx
    inx
    stx $0a
    lda $04
    tay
    sec
    sbc $08
    tax
    pla
_far
    .byte $54,0,0
    phk
    plb
    sty $04
    ldx $0a
    bra _l
_x  rts

    .include "engine.asm"
    .include "irq.asm"
    .include "sound.asm"
    .include "hud.asm"
    .include "game.asm"
    .include "space.asm"
    .include "gen/art.asm"
codeend
    .cerror codeend > $4000, "code overflows into video memory: ", codeend
    .cerror ART+$6000 > TMPH
artload .binary "gen/art.lz"
dockload .binary "gen/dock.lz"
scrload .binary "gen/screens.lz"
mapload
    .logical MAPCODE
    .include "map.asm"
mapend
    .here
maplen = * - mapload
    .cerror mapend > $d000, "title and map code too big"
raidload
    .logical LOWCODE
    .include "raid.asm"
raidend
    .here
raidlen = * - raidload
    .cerror raidend > $0800, "end-of-world rules too big"
terrload
    .logical TERRAIN
    .include "terrain.asm"
    .include "launch.asm"
terrend
    .here
terrlen = * - terrload
    .cerror terrend > $ff00, "level builder too big"
    .cerror * > $c000, "program too big to load"
