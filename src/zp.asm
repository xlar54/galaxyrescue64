; ---------------------------------------------------------------------------
; SUPER GALAXY RESCUE 64 - constants, memory map, zero page, variables
; ---------------------------------------------------------------------------
; Bank 0  $0200-$07ff variables     $0801-$3fff code + tables
;         $4000 bitmap A  $5c00 screen A + HUD  $5900 HUD font  $5b00 radar
;         $6000 bitmap B  $7c00 screen B        $7900 sprite images
;         $8000-$bfff height maps and lookup tables   $c000 objects
; Bank 1  $0000 WORK (column-major frame)  $1900 cell colours  $2000 art
;         $8000 scratch  $9800 frame cache directory
; $02     software sprites, 4 pre-shifted copies each
; $03,$04 generated "flush" code, one bank per display buffer
; $05-$14 parallax layers, 4 pre-shifted copies each
; $15-$eb one finished 6400-byte background per camera position (2145 frames)
WORLD   = 2304                  ; level width, multicolour pixels
CAMMAX  = WORLD-160
MIDW    = 1240
FARW    = 700
WORK    = $0000                 ; bank 1
ATTR    = $1900                 ; bank 1
ART     = $012000
TMPH    = $018000
CVALID  = $019800
CBANK   = $01a200
COFS    = $01ac00
RADARBG = $01c000
DOCKFR  = $01c200               ; small ship pictures, for the hangar
MAPSHIP = DOCKFR+1280           ; the rocket on the galaxy map, one per leg
SCREENS = $ec0000               ; title, galaxy map: 6400 bytes picture + 800 cell colours
LOWCODE = $0600                 ; end-of-world rules
MAPCODE = $cb10                 ; title and map code
SPRB    = $02
FLUSHA  = $030000
FLUSHB  = $040000
FARB    = $05
MIDB    = $09
NEARB   = $0d
CACHEB  = $15
HN      = $8000                 ; near surface height per pixel
TOPN    = $8a00                 ; first row the near layer can touch, per 4-pixel window
OPQN    = $9400                 ; first row it is solid
HM      = $9e00
TOPM    = $a300
OPQM    = $a800
HF      = $ad00
PF      = $b000                 ; 1 = lava
HPT     = $e000                 ; as HN, with buildings
TERRAIN = $e908                 ; level builder code
MASKTAB = $ba00
COL160  = $bb00                 ; col*160, 400 words
VICA    = $4000
VICB    = $6000
HUD     = $5c00+800

NP  = 40                        ; survivors
NB  = 8                         ; our shots
NE  = 16                        ; hostile shots / lava bombs
NPT = 96                        ; particles
NT  = 3                         ; rocket turrets
NC  = 6                         ; crawlers
ND  = 4                         ; drones (hardware sprites 4-7)
NX  = 6                         ; explosions
NPOD = 5
NPIT = 4
NSM = 14                        ; smoke clouds at the launch
NST = 36                        ; stars streaming past in space

a8  .macro
    sep #$20
    .as
    .endm
a16 .macro
    rep #$20
    .al
    .endm
asr .macro                      ; arithmetic shift right, 16 bit
    cmp #$8000
    ror a
    .endm
neg .macro
    eor #$ffff
    inc a
    .endm
absa .macro
    bpl +
    eor #$ffff
    inc a
+
    .endm

    .virtual $02
; the IRQ's own
irqvec  .word ?
gi      .word ?
tcount  .word ?
flipreq .word ?
showd18 .byte ?
nextd18 .byte ?
shipptr .word ?
lastshp .word ?
iq0     .word ?
iq1     .word ?
; engine
ps      .long ?
        .byte ?                 ; so a 16-bit store to ps+2 is safe
pd      .long ?
        .byte ?                 ; so a 16-bit store to pd+2 is safe
pq      .long ?
        .byte ?                 ; so a 16-bit store to pq+2 is safe
t0      .word ?
t1      .word ?
t2      .word ?
t3      .word ?
t4      .word ?
t5      .word ?
idx     .word ?
cam     .word ?
camq    .word ?
back    .word ?
yt      .word ?
yo      .word ?
ye      .word ?
ym      .word ?
bcam    .word ?
bc      .word ?
xm      .word ?
xn      .word ?
blx     .word ?
bly     .word ?
bw      .word ?
bh      .word ?
bcol    .word ?
bsy     .word ?
bcnt    .word ?
bmode   .word ?                 ; 0 WORK, 1 near layer, 2 far layer, 3 mid layer
bcmax   .word ?
blim    .word ?                 ; first row software sprites may not touch
gx      .word ?
gd      .word ?
gcnt    .word ?
gh      .word ?
gbias   .word ?
gshade  .word ?
gx3     .word ?
gtx     .word ?
seed    .word ?
fillp   .word ?
; game
joy     .word ?
joyold  .word ?
joyhit  .word ?
dbgjoy  .word ?                 ; test hook: ORed into the joystick
mode    .word ?
sx      .word ?
sy      .word ?
i0      .word ?
i1      .word ?
i2      .word ?
zpend
    .endv
    .cerror zpend > $100, "zero page overflow"

    .virtual $0200
sprpre  .fill 140               ; software sprite: address in bank SPRB
sprsz   .fill 140               ; bytes per shift phase
sprsh   .fill 18                ; pending $d000-$d010
sprcol  .fill 8
sprena  .fill 2
droneptr .fill 8
lastdrn .fill 8
gline   .fill 170               ; sky gradient: raster line, colour
gcol    .fill 170
rowscr  .fill 20
rowcol  .fill 20
ntsc    .word ?
ntscn   .word ?
ltick   .word ?
frame   .word ?
fps     .word ?
cachen  .word ?
built   .word ?                 ; level now in SuperRAM ($ffff none)
level   .word ?
round   .word ?
lives   .word ?
score   .long ?
        .byte ?
hiscore .long ?
        .byte ?
; player
pxq     .word ?
pyq     .word ?
pvx     .word ?
pvy     .word ?
prx     .word ?
pry     .word ?
face    .word ?                 ; 0 right 1 left
burn    .word ?                 ; main engine lit
sidej   .word ?                 ; side drives: 0 none 1 pushing left 2 right
hull    .word ?
inv     .word ?
dead    .word ?
cool    .word ?
docked  .word ?                 ; 0 no, 1 station pad, 2+ habitat deck (index*2+2)
near    .word ?
boardt  .word ?                 ; ticks until the next one can board
cargo   .word ?
shon    .word ?                 ; force field: ticks left
shch    .word ?                 ; and its charge, SHFULL = ready
saved   .word ?
lost    .word ?
total   .word ?
quota   .word ?
msgt    .word ?
panv    .word ?
drnt    .word ?
endt    .word ?
paused  .word ?
beep    .word ?
; level parameters (copied from the level table)
lvp
lseed   .word ?
lbase   .word ?
lpods   .word ?
lpits   .word ?
lcrawl  .word ?
ldrn    .word ?
ldrate  .word ?
ldart   .word ?
lvent   .word ?
lquota  .word ?
lgrav   .word ?                 ; 1/256 pixel per tick per tick; 10 = 1.0 G
lpodx   .fill 10
lpitx   .fill 8
lcrx    .fill 12
lturx   .fill 6                 ; rocket turrets
lname   .word ?
lvpend
podst   .fill 10
podt    .fill 10
ptn     .word ?
shake   .word ?
drop    .word ?
engine  .word ?                 ; engine noise pitch, 0 = off
; sound
sxt     .word ?
sxf     .word ?
sxd     .word ?
sxw     .word ?
sxpri   .word ?
mon     .word ?                 ; 0 off, 1 in game (bass + arpeggio), 2 title (with lead)
mrow    .word ?
mbar    .word ?
mtick   .word ?
marp    .word ?
mpw     .word ?
; the evacuation rocket
lph     .word ?                 ; 1 = launch, until the next world; 2 = arrival
lt      .word ?                 ; its clock, from when the camera has arrived
lflame  .word ?
rky     .word ?                 ; top of the rocket, 1/16 pixel, signed
rkv     .word ?                 ; climb, 1/256 pixel per tick
rkrem   .word ?
rkrest  .word ?                 ; rky when standing on the ground
lbay    .word ?                 ; hangar open
shsc    .word ?                 ; our ship: 0 full size, 1-5 inside the hangar, 6 out of sight
lsw     .word ?
lstage  .word ?
scr     .word ?                 ; 0 the world, 1 title picture, 2 galaxy map
mapleg  .word ?                 ; journey 0-5: to world n, 5 = home
mapt    .word ?
mapdone .word ?
bombx   .word ?
raid    .word ?                 ; everyone is out: 1 bomb the camps, 2 all gone, back to base
mett    .word ?                 ; ticks to the next meteorite
metn    .word ?
hitmsg  .word ?                 ; what to say if a blast hits people
raidt   .word ?                 ; how long the big text still flashes
skymv   .word ?                 ; the sky on show is a shifted one
wasdock .word ?
hard    .word ?                 ; this wreck leaves no survivors
rksx    .word ?                 ; where it is on screen
rksy    .word ?
vscr    .word ?                 ; rows the view has climbed: the land is drawn this much lower
limbrow .word ?                 ; first cell row the planet's curve covers
glnew   .word ?                 ; gl2/gc2 hold a new sky for the next flip
varend
    .endv
    .cerror varend > LOWCODE, "variables overflow"

    .virtual $c000
pst     .fill NP*2              ; survivors
psx     .fill NP*2
psy     .fill NP*2
bst     .fill NB*2              ; our shots: life
bx      .fill NB*2
by      .fill NB*2
bvx     .fill NB*2
bvy     .fill NB*2
btp     .fill NB*2              ; 0-3 plasma (level, upright, / and \), 4 bomb
tst     .fill NT*2              ; turrets: hits left
tcool   .fill NT*2
est     .fill NE*2              ; hostile: 0 none 1 shot 2 lava bomb 3 shell 4 rocket 5 meteorite
ex      .fill NE*2
ey      .fill NE*2
evx     .fill NE*2
evy     .fill NE*2
el      .fill NE*2
cst     .fill NC*2              ; crawlers: hp
cx      .fill NC*2
cdir    .fill NC*2
ccool   .fill NC*2
dst     .fill ND*2              ; drones: 0 none 1 wasp 2 dart 3 exploding
dx      .fill ND*2
dy      .fill ND*2
dvx     .fill ND*2
dvy     .fill ND*2
dhp     .fill ND*2
dtm     .fill ND*2
dhy     .fill ND*2              ; the height a wasp flies at
xst     .fill NX*2              ; explosions: timer
xx      .fill NX*2
xy      .fill NX*2
ptl     .fill NPT*2             ; particles
ptx     .fill NPT*2
pty     .fill NPT*2
ptvx    .fill NPT*2
ptvy    .fill NPT*2
ptc     .fill NPT*2
smt     .fill NSM*2             ; smoke: ticks left
smx     .fill NSM*2
smy     .fill NSM*2
smvx    .fill NSM*2
smvy    .fill NSM*2
podfire .fill NPOD*2            ; camp bombed to rubble
stx0    .fill NST*2             ; stars, screen coordinates (y in 1/16)
sty0    .fill NST*2
objend
gl0     .fill 170               ; the world's sky list, and the shifted one
gc0     .fill 170
gl2     .fill 170
gc2     .fill 170
gl2end
    .endv
    .cerror gl2end > MAPCODE, "objects overflow"
