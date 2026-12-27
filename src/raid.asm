; ---------------------------------------------------------------------------
; When nobody is left to rescue: bomb every camp, under heavier attack, then leave
; ---------------------------------------------------------------------------
endgame                         ; every tick once all are saved or lost
    lda dead
    bne _x                      ; not without a ship
    stz t2                      ; camps still standing
    ldx #0
-   cpx lpods
    bcs +
    lda podfire,x
    bne _n
    inc t2
_n  inx
    inx
    bra -
+   lda raidt
    beq +
    dec raidt
+   lda t2
    bne _left
    lda raid
    cmp #2
    beq +
    lda #2                      ; the last one is gone
    sta raid
    lda docked                  ; (already at the station? then no need to say so)
    cmp #1
    beq _go
    ldx #<>msgback
    bra _tell
+   lda docked                  ; down at the station: away
    cmp #1
    bne _again
_go jmp startlift
_again
    lda msgt
    bne _x
    ldx #<>msgback
    jmp message
_left
    lda raid
    bne +
    inc raid
    lda #50
    sta drnt
    ldx #<>msgraid
_tell
    lda #300
    sta raidt
    phx
    ldx #SFX_FIELD
    jsr sfx
    plx
    jmp message
+   lda msgt
    bne _x
    lda t2
    ora #$30
    a8
    sta msgleft
    a16
    ldx #<>msgleft
    jmp message
_x  rts
msgraid .null "EVERYONE IS OUT - NOW BOMB THE CAMPS"
msgleft .null "0 MORE TO BOMB BEFORE WE LEAVE"
msgback .null "ALL CAMPS DESTROYED - RETURN TO BASE"

ov_raid                         ; big flashing orders
    lda raidt
    and #16
    beq _x
    lda raid
    cmp #2
    beq +
    ldx #<>tcamps
    lda #3
    ldy #10
    jsr bigat
    ldx #<>tthen
    lda #1
    ldy #30
    jmp bigat
+   ldx #<>tthen+5
    lda #6
    ldy #20
    jmp bigat
_x  rts
tcamps .null "DESTROY ALL CAMPS"
tthen .null "THEN RETURN TO BASE"

moredrones                      ; A = twice the drones allowed: two more in the raid
    ldy raid
    beq +
    clc
    adc #4
+   rts

dronegap                        ; ticks until the next one
    lda ldrate
    ldy raid
    beq +
    lsr a
    lsr a
    lsr a
    clc
    adc #45
+   rts

campdot                         ; does camp X blink on the radar?
    lda raid
    beq _p
    cpx lpods
    bcs _no
    lda podfire,x
    bne _no
    lda #1
    rts
_no lda #0
    rts
_p  lda podt,x
    rts

campmsg                         ; a camp has just been hit
    lda hitmsg
    cmp #<>msgbomb
    php
    lda raid
    beq +
    stz msgt                    ; the count follows at once
    plp
    bne _x                      ; no points for a meteorite's work
    lda #$0500
    jmp addscore
+   ldx #<>msgcamp
    plp
    beq _say
    ldx #<>msgmetc
_say
    jmp message
_x  rts
