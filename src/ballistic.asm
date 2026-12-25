; ============================================================================
;  BALLISTIC - simultaneous artillery for the Atari 2600 (NTSC, paddles)
;  12K "CBS RAM Plus" cartridge: FA bankswitching + 256 bytes of RAM
;
;  Bank 0: game logic, indicator area
;  Bank 1: battlefield kernel (see tools/gen.py for the generated lines)
;  Bank 2: vertical blank, display list
;
;  Vertical positions count UP from the bottom: y 0..79 in two-scanline units,
;  row = y/4 (0..19). The terrain is a 40x20 bitmap kept in cartridge RAM.
; ============================================================================
        processor 6502

; ---- hardware
VSYNC   = $00
VBLANK  = $01
WSYNC   = $02
NUSIZ0  = $04
NUSIZ1  = $05
COLUP0  = $06
COLUP1  = $07
COLUPF  = $08
COLUBK  = $09
CTRLPF  = $0A
PF0     = $0D
PF1     = $0E
PF2     = $0F
RESP0   = $10
RESP1   = $11
AUDC0   = $15
AUDC1   = $16
AUDF0   = $17
AUDF1   = $18
AUDV0   = $19
AUDV1   = $1A
GRP0    = $1B
GRP1    = $1C
ENAM0   = $1D
ENAM1   = $1E
HMP0    = $20
HMOVE   = $2A
HMCLR   = $2B
INPT0   = $08           ; read addresses
INPT1   = $09
INPT2   = $0A
INPT3   = $0B
SWCHA   = $280
SWCHB   = $282
INTIM   = $284
TIM64T  = $296

; ---- cartridge RAM: write port $F000, read port $F100
SCW     = $F000
SCR     = $F100
PF0L    = SCR+0
PF1L    = SCR+20
PF2L    = SCR+40
PF0R    = SCR+60
PF1R    = SCR+80
PF2R    = SCR+100
angleW  = SCW+120       ; 4: barrel angle, 0..90 = 0..180 degrees
angleR  = SCR+120
modeW   = SCW+124
modeR   = SCR+124
gstW    = SCW+125
gstR    = SCR+125
holdW   = SCW+126
holdR   = SCR+126
swpW    = SCW+127
swpR    = SCR+127
; per band, odd index: sprite 0, even: sprite 1. plo/phi[-1] ends the field
ploW    = SCW+132       ; 20: address of the line that positions the sprite
plo     = SCR+132
phiW    = SCW+154       ; 20
phi     = SCR+154
clistW  = SCW+176       ; 20: sprite colour
clist   = SCR+176
eposW   = SCW+196       ; 20: position of the gun shown, 0 = none
epos    = SCR+196
foundW  = SCW+216       ; 18: guns found while refreshing a band
found   = SCR+216
bshpW   = SCW+234       ; 4: barrel shape of each player's active gun
bshp    = SCR+234
rotW    = SCW+238       ; 10: whose turn it is in a crowded band
rot     = SCR+238

; ---- game states
GS_SELECT = 0
GS_GEN    = 1
GS_PLAY   = 2
GS_OVER   = 3

; ---- player states
DEAD    = 0
AIM     = 1
CHARGE  = 2
FLY     = 3
BOOM    = 4
WAITREL = 5             ; wait for the button to be let go / CPU is thinking
LAUNCH  = 6

TIMV    = 41
TIMP    = 14            ; timer value at which object positioning starts
TIMR    = 13            ; overscan time needed to refresh one more band
TIMO    = 34

; ---- RIOT RAM
        SEG.U vars
        ORG $80
slots   ds 18           ; guns by position 1..18: alive(7) team(6-5) row(4-0)
slotz   = slots-1
st      ds 4            ; player state
glist   ds 20           ; per band: sprite shape pointer, 0 = no gun (odd index:
                        ; sprite 0, even: sprite 1)
objx    ds 4            ; horizontal positions of P0, P1, M0, M1
apos    ds 4            ; active guns already placed in the display list
teamA   ds 1            ; first of the two teams whose dots/shells are shown
rr      ds 1            ; next band to refresh, counting down
crA     ds 1            ; up to two crowded bands, refreshed more often
crB     ds 1
shells
xl      ds 4            ; shells (8.8 fixed point); reused as scratch while
xh      ds 4            ; aiming (CPU: xl=target angle, xh=target force),
yl      ds 4            ; charging (vyl=force, vyh=direction), exploding
yh      ds 4            ; (vyl=timer) and generating (heights)
vxl     ds 4
vxh     ds 4
vyl     ds 4
vyh     ds 4
cur     ds 4            ; active gun of each player (1..18)
pad     ds 4            ; paddle charge counters
rng     ds 1            ; must follow pad (HUD may poll INPT4 into it)
frame   ds 1
sfx0    ds 1
sfx1    ds 1
fall    ds 1
gp0     ds 2            ; kernel pointers; scratch outside the kernel
gp1     ds 2
ptr0    ds 2
ptr1    ds 2
mp0     ds 2
mp1     ds 2
skyp    ds 2            ; sky colour table, picked by explosion brightness
        ECHO "RIOT RAM left for stack:", [$100-.]d

heights = shells        ; 20 bytes, GS_GEN only
gtry    = shells+20
gcnt    = shells+21     ; 9 bytes: gun sites per band
t0      = gp0
t1      = gp0+1
t2      = gp1
t3      = gp1+1
t4      = ptr0
t5      = ptr0+1
t6      = ptr1
t7      = ptr1+1
bstop   = mp1
hum     = mp0           ; number of humans (overscan only)

        MAC ALIGN_FIT   ; start a new page if {1} bytes would cross one
        IF (<.) + {1} > 256
        ALIGN 256
        ENDIF
        ENDM

; ============================================================================
        SEG code
        ORG $1000
        RORG $F000
        ds 512,$FF      ; hidden by cartridge RAM

Start   sei
        cld
        ldx #$FF
        txs
        inx
        txa
Clr     sta $00,x
        inx
        bne Clr
        sta modeW
        ldx #3
        lda #45
ClrA    sta angleW,x
        dex
        bpl ClrA
        ldx #19                         ; every list entry must be a valid line
InitL   lda #<V0_0
        sta ploW,x
        lda #>V0_0
        sta phiW,x
        dex
        lda #<V1_0
        sta ploW,x
        lda #>V1_0
        sta phiW,x
        dex
        bpl InitL
        ldy #9
        lda #0
InitR   sta rotW,y
        dey
        bpl InitR
        stx crA                         ; $FF: none
        stx crB
        lda #<FieldDone
        sta ploW-1
        lda #>FieldDone
        sta phiW-1
        lda #$FF
        sta swpW
        sta rng
        jsr EnterSelect

; ---------------------------------------------------------------- frame top
MainLoop
        lda #$82        ; blank, paddle capacitors grounded
        sta VBLANK
        lda #2
        sta WSYNC
        sta VSYNC
        sta WSYNC
        sta WSYNC
        lda #0
        sta WSYNC
        sta VSYNC
        lda #TIMV
        sta TIM64T
        inc frame
        jmp ToBuild
WaitVB  lda INTIM
        bne WaitVB
; ---------------------------------------------------------------- indicators
; Four 8-line rows: angle in degrees on the left, force bar on the right.
hrow    = ptr1+1
        ldy #0
        sty COLUBK
        dey
        sty hrow
        lda #>Glyphs
        sta gp0+1
        sta gp1+1
HudRow  sta WSYNC                       ; line 0
        lda #0
        sta VBLANK
        sta GRP0
        sta GRP1
        sta PF0
        sta PF1
        sta PF2
        inc hrow
        ldx hrow
        cpx #4
        bne HudGo
        jmp HudEnd
HudGo        lda TeamCol,x
        sta COLUP0
        sta COLUP1
        sta COLUPF
        ldy angleR,x
        lda TensT,y
        sta gp0
        lda OnesT,y
        sta gp1
        sta WSYNC                       ; line 1
        ldy st,x
        beq HudBlank
        lda gstR
        cmp #GS_PLAY
        beq HudSet
        bcc HudLab
        lda frame                       ; game over: survivor blinks
        and #16
        beq HudBlank
HudLab  ldy modeR
        txa
        cmp Humans,y
        lda #GL_CP
        bcs HudLb2
        lda LabelGl,x
HudLb2  sta gp0
        lda #GL_BLANK
        sta gp1
        jmp HudSet
HudBlank lda #GL_BLANK
        sta gp0
        sta gp1
HudSet  sta WSYNC                       ; line 2
        lda st,x
        cmp #CHARGE
        bne HudNoB
        lda vyl,x
        lsr
        lsr
        tay
        lda Bar0,y
        sta ptr0
        lda Bar1,y
        sta ptr0+1
        lda Bar2,y
        sta ptr1
        jmp HudB
HudNoB  lda #0
        sta ptr0
        sta ptr0+1
        sta ptr1
HudB    ldy #4
HudLine sta WSYNC                       ; lines 3-7
        lda (gp0),y
        sta GRP0
        lda (gp1),y
        sta GRP1
        lda #0
        sta PF0
        sta PF1
        sta PF2
        lda ptr0
        sta PF0
        lda ptr0+1
        sta PF1
        tya
        tax
        lda INPT0,x
        bmi HudP
        inc pad,x
HudP    lda ptr1
        sta PF2
        dey
        bpl HudLine
        jmp HudRow

HudEnd                                  ; set up the battlefield
        ldx #0
        ldy modeR
        lda Teams,y
        cmp #3
        bcc HudTwo
        lda frame
        and #1
        asl
        tax
HudTwo  lda TeamCol,x
        sta COLUP0
        lda TeamCol+1,x
        sta COLUP1
        sta WSYNC
        lda sfx0                        ; explosions light up the sky
        lsr
        lsr
        and #$0E                        ; 4 levels, 2 bytes apart
        clc
        adc #<[SkyT-7]
        sta skyp
        lda #>[SkyT-7]
        sta skyp+1
        jmp ToField

; ---------------------------------------------------------------- frame bottom
Overscan
        lda #TIMO
        sta TIM64T
        lda #0
        sta COLUBK
        ldy modeR
        lda Humans,y
        sta hum

; paddles: every 4th frame turn the summed counts into angles
        lda frame
        and #3
        cmp #3
        bne PadX
        ldx #3
PadL    lda pad,x
        sec
        sbc #3
        bcs Pad1
        lda #0
Pad1    cmp #91
        bcc Pad2
        lda #90
Pad2    cpx hum
        bcs Pad3
        sta angleW,x
Pad3    lda #0
        sta pad,x
        dex
        bpl PadL
PadX
; console switches and "any fire button", edge triggered
        lda SWCHA
        and #$CC
        cmp #$CC                        ; C set: nothing pressed
        lda SWCHB
        and #3
        bcc Con1
        ora #4
Con1    tay
        eor #$FF
        and swpR                        ; was up, now down
        sta t0
        tya
        sta swpW
        lda t0
        lsr
        bcs DoStart                     ; RESET
        lsr
        bcs DoSelect
        lsr
        bcc ConX
        lda gstR                        ; fire starts from select / game over
        beq DoStart
        cmp #GS_OVER
        bne ConX
        lda holdR
        bne ConX
DoStart lda frame
        eor rng
        bne Seed
        lda #$A5
Seed    sta rng
        jsr SetupPl
        lda #GS_GEN
        sta gstW
        lda #0
        sta holdW
        jmp OverDone
DoSelect
        lda gstR
        bne Sel1                        ; first press only returns to the menu
        ldx modeR
        inx
        cpx #6
        bcc Sel0
        ldx #0
Sel0    stx modeW
Sel1    jsr EnterSelect
        jmp OverDone
ConX    lda gstR
        beq UpSel
        cmp #GS_PLAY
        bcc UpGenJ
        beq UpPlayJ
        ldx holdR                       ; game over: short lockout
        beq OverDone
        dex
        stx holdW
        jmp OverDone
UpGenJ  jsr UpdateGen
        jmp OverDone
UpPlayJ jsr UpdatePlay
        jmp OverDone
UpSel   jsr UpdateSelect

OverDone
; ---- sound
        ldx sfx0                        ; channel 0: explosions
        beq Snd0
        dex
        stx sfx0
        lda #8
        sta AUDC0
        txa
        eor #31
        sta AUDF0
        txa
        lsr
Snd0    sta AUDV0                       ; (A=0 is forced below when idle)
        ldx sfx0
        bne Snd1
        stx AUDV0
Snd1    ldx sfx1                        ; channel 1: shot, else force tone
        beq SndC
        dex
        stx sfx1
        lda #3
        sta AUDC1
        txa
        eor #15
        sta AUDF1
        txa
        lsr
        sta AUDV1
        jmp SndX
SndC    lda gstR
        cmp #GS_PLAY
        bne SndOff
        ldx #3
SndL    lda st,x
        cmp #CHARGE
        beq SndF
        dex
        bpl SndL
SndOff  lda #0
        sta AUDV1
        beq SndX
SndF    lda vyl,x
        lsr
        eor #31
        sta AUDF1
        lda #4
        sta AUDC1
        sta AUDV1
SndX    lda INTIM
        cmp #TIMR
        bcc WaitOS
        jmp ToMore
WaitOS  lda INTIM
        bne WaitOS
        jmp MainLoop

; ============================================================ random numbers
Random  lda rng
        asl
        bcc Rnd1
        eor #$1D
Rnd1    sta rng
        eor frame
        rts

; ================================================================ menu state
EnterSelect
        lda #GS_SELECT
        sta gstW
        lda #2
        sta holdW
SetupPl ldx #17                         ; clear guns, mark who takes part
        lda #0
SpL     sta slots,x
        dex
        bpl SpL
        sta sfx0
        sta sfx1
        sta gtry
        ldy modeR
        ldx #3
SpL2    lda #WAITREL
        txa
        cmp Teams,y
        lda #WAITREL
        bcc Sp1
        lda #DEAD
Sp1     sta st,x
        dex
        bpl SpL2
        rts

UpdateSelect                            ; paint the game number into the terrain
        ldx holdR
        beq UsX
        dex
        stx holdW
        beq UsDraw
        ldx #119
        lda #0
UsClr   sta SCW,x
        dex
        bpl UsClr
UsX     rts
UsDraw  lda modeR
        asl
        asl
        adc modeR                       ; x5
        tay
        ldx #17
UsRow   lda Digits,y
        sta t0
        lda #3
        sta t1
UsDot   lda t0
        and #4
        beq Us1
        lda #$F0
Us1     sta SCW+40,x
        lda t0
        and #2
        beq Us2
        lda #$F0
Us2     sta SCW+60,x
        lda t0
        and #1
        beq Us3
        lda #$F0
Us3     sta SCW+80,x
        dex
        dec t1
        bne UsDot
        iny
        cpx #3
        bcs UsRow
        rts

; ======================================================== battlefield builder
; One small step per frame: 40 terrain columns, 16 guns, 18 slopes.
UpdateGen
        lda holdR
        cmp #40
        bcc GenCols
        jmp GenUnits
GenCols        lsr
        tax                             ; x = column pair
        bcs GenDraw
        cpx #0
        bne GenWalk
        jsr Random
        and #7
        adc #3
        bne GenSet
GenWalk jmp GenWide
GenSet  sta heights,x
GenDraw lda heights,x
        sta t1
        lda holdR
        sta t0
        jsr DrawCol
GenNext ldx holdR
        inx
        stx holdW
        rts

; At most two gun sites per band, so that the two sprites can show
; all guns in every frame. Walk if possible, else jump to any band with room.
GenWide cpx #1
        bne GwGo
        ldy #8
        lda #0
GwClr   sta gcnt,y
        dey
        bpl GwClr
GwGo    lda #6
        sta t7
GwTry   jsr Random
        ldy gtry
        cpy #4
        bcs GwJump
        lsr
        lsr
        and #7
        tay
        lda heights-1,x
        clc
        adc Steps,y
        jmp GwChk
GwJump  and #31
GwChk   beq GwFail
        cmp #18
        bcs GwFail
        sta t1
        cpx #19                         ; no gun on the last column pair
        bcs GwOk
        lsr
        tay
        lda gcnt,y
        cmp #2
        bcs GwFail
        adc #1
        sta gcnt,y
GwOk    lda #0
        sta gtry
        lda t1
        jmp GenSet
GwFail  dec t7
        bne GwTry
        inc gtry
        rts

GenUnits
        cmp #56
        bcs GenSmooth
        and #3                          ; (40 is a multiple of 4)
        tax
        ldy modeR
        cmp Teams,y
        bcs GnJ
        lda TeamBits,x
        sta t0
        lda #3
        sta t7
GuTry   jsr Random
        and #31
        beq GuFail
        cmp #19
        bcs GuFail
        tax
        lda slotz,x
        bne GuFail
        lda heights,x
        sta t1
        lda gtry                        ; at most two guns per band: there are
        cmp #12                         ; two sprites to show them
        bcs GuOk
        lda #0
        sta t2
        ldy #18
GuChk   lda slotz,y
        bpl GuC2
        eor t1
        and #$1E
        bne GuC2
        inc t2
GuC2    dey
        bne GuChk
        lda t2
        cmp #2
        bcs GuFail
GuOk    lda t1
        ora t0
        sta slotz,x
        lda #0
        sta gtry
        beq GnJ
GnJ     jmp GenNext
GuFail  dec t7
        bne GuTry
        inc gtry
        rts

GenSmooth
        cmp #74
        bcs GenPlay
        sbc #54                         ; C clear: 56 -> 1
        tax
        lda slotz,x
        bne GnJ
        lda heights,x
        clc
        adc heights+1,x
        lsr
        sta t1
        txa
        sec
        rol
        sta t0
        jsr DrawCol
        jmp GenNext
GenPlay lda #GS_PLAY
        sta gstW
        ldx #3
GpL     lda #0
        sta cur,x
        lda st,x
        beq GpN
        jsr NextUnit
GpN     dex
        bpl GpL
        rts

; column t0 := solid below row t1, empty above; row 0 is bedrock
DrawCol ldx t0
        lda ColMask,x
        sta t3
        lda ColBase,x
        clc
        adc #19
        tay
        ldx #19
DcL     lda SCR,y
        ora t3
        cpx t1
        bcc DcS
        eor t3
DcS     sta SCW,y
        dey
        dex
        bne DcL
        lda SCR,y
        ora t3
        sta SCW,y
        rts

; ================================================================ game play
UpdatePlay
        ldx #3
UpL     ldy st,x
        lda StHi,y
        pha
        lda StLo,y
        pha
        rts                             ; -> state handler, returns to PlNext
PlNext  dex
        bpl UpL

        jsr Fall                        ; undermined guns drop
        jsr Fall

        ldx #3                          ; anybody left to fight?
        ldy #0
WinL    lda st,x
        beq WinN
        iny
        cmp #FLY
        beq WinX                        ; wait until everything has landed
        cmp #BOOM
        beq WinX
        cmp #LAUNCH
        beq WinX
WinN    dex
        bpl WinL
        cpy #2
        bcs WinX
        lda #GS_OVER
        sta gstW
        lda #60
        sta holdW
        lda #31
        sta sfx0
WinX    rts

; ---- waiting for release / CPU thinking
StWait  jsr CheckCur
        bne StWaitX
        cpx hum
        bcs WaitCpu
        lda SWCHA
        and FireM,x
        beq StWaitX
        lda #AIM
        sta st,x
StWaitX jmp PlNext
WaitCpu jsr MySlice
        bne StWaitX
        jmp ToAi

; ---- aiming
StAim   jsr CheckCur
        bne StAimX
        cpx hum
        bcs AimCpu
        lda SWCHA
        and FireM,x
        bne StAimX
AimGo   lda #CHARGE
        sta st,x
        lda #0
        sta vyl,x
        lda #1
        sta vyh,x
StAimX  jmp PlNext
AimCpu  lda angleR,x                    ; turn the barrel one step per 2 frames
        cmp xl,x
        beq AimGo
        lda frame
        lsr
        bcs StAimX
        lda angleR,x
        cmp xl,x
        bcc AimUp
        sbc #3                          ; C stays set: -3 +1 +1 = -1
AimUp   adc #1
        sta angleW,x
        jmp PlNext

; ---- force counter sweeps 0..63..0 until the button is released
StCharge
        jsr CheckCur
        bne StAimX
        lda vyl,x
        clc
        adc vyh,x
        sta vyl,x
        beq ChUp
        cmp #63
        bne ChRel
        lda #$FF
        bne ChDir
ChUp    lda #1
ChDir   sta vyh,x
ChRel   cpx hum
        bcs ChCpu
        lda SWCHA
        and FireM,x
        beq StAimX
ChGo    lda #LAUNCH
        sta st,x
        jmp PlNext
ChCpu   lda vyl,x
        cmp xh,x
        beq ChGo
        jmp PlNext

; ---- shot: split force into velocity (one player per frame)
StLaunch
        jsr MySlice
        bne LaX
        ldy cur,x
        lda slotz,y
        bpl LaGone
        and #$1F
        asl
        asl
        adc #4                          ; muzzle: just above the gun
        sta yh,x
        tya
        asl
        asl
        asl
        adc #4
        sta xh,x
        lda #$80
        sta xl,x
        sta yl,x
        lda vyl,x
        sta t2
        ldy angleR,x
        lda SinT,y
        jsr Mul
        sta vyh,x
        lda t1
        sta vyl,x
        ldy angleR,x
        lda CosT,y
        jsr Mul
        sta vxh,x
        lda t1
        sta vxl,x
        lda angleR,x
        cmp #46
        bcc LaR
        lda #0
        sec
        sbc vxl,x
        sta vxl,x
        lda #0
        sbc vxh,x
        sta vxh,x
LaR     lda #FLY
        sta st,x
        lda #15
        sta sfx1
LaX     jmp PlNext
LaGone  jsr NextUnit
        jmp PlNext

; ---- ballistic flight
StFly   clc
        lda xl,x
        adc vxl,x
        sta xl,x
        lda xh,x
        adc vxh,x
        sta xh,x
        clc
        lda yl,x
        adc vyl,x
        sta yl,x
        lda yh,x
        adc vyh,x
        sta yh,x
        sec
        lda vyl,x
        sbc #GRAV
        sta vyl,x
        bcs Fl1
        dec vyh,x
Fl1     lda xh,x
        cmp #160
        bcs FlGone                      ; left the screen
        lda yh,x
        cmp #80
        bcs FlX                         ; above the screen
        lsr
        lsr
        sta t1                          ; row
        lda xh,x
        lsr
        lsr
        tay
        lda ColMask,y
        sta t3
        lda ColBase,y
        clc
        adc t1
        tay
        lda SCR,y
        and t3
        bne FlHit
        lda xh,x                        ; direct hit on a gun?
        lsr
        lsr
        lsr
        beq FlX
        tay
        cpy #19
        bcs FlX
        lda slotz,y
        bpl FlX
        eor t1
        and #$1F
        bne FlX
FlHit   lda #BOOM
        sta st,x
        lda #6
        sta vyl,x
        lda #31
        sta sfx0
FlX     jmp PlNext
FlOut   jsr NextUnit
        jmp PlNext
FlGone  lda #0                          ; hide it; finish up as a spent explosion
        sta vyl,x
        sta xh,x
        lda #$F0
        sta yh,x
        lda #BOOM
        sta st,x
        jmp PlNext

; ---- explosion: flash solid, destroy guns, remove terrain, next gun
StBoom  jsr MySlice
        bne FlX
        dec vyl,x
        ldy vyl,x
        iny
        tya
        beq FlOut
        cmp #4
        beq BoKill
        tay
        lda BoMode-1,y                  ; 6,5 = fill; 3 = wait; 2,1 = clear
        sta t0
        lda BoLast-1,y
        sta bstop
        lda BoFirst-1,y
        bmi FlX
        jmp Blast
BoKill  jmp Kill

; Z set when it is player X's turn for heavy work
MySlice lda frame
        and #3
        sta t0
        cpx t0
        rts

; Z set when player X's gun still stands; otherwise Z clear, and the next gun is
; looked up on the player's time slice (one expensive job per frame at most)
CheckCur
        ldy cur,x
        lda slotz,y
        and #$E0
        cmp TeamBits,x
        beq CcX
        jsr MySlice
        bne CcX
        jsr NextUnit
        lda #1
CcX     rts

; advance player X to the next surviving gun, round robin
NextUnit
        lda TeamBits,x
        sta t0
        lda #18
        sta t1
        ldy cur,x
NuL     iny
        cpy #19
        bcc Nu1
        ldy #1
Nu1     lda slotz,y
        and #$E0
        cmp t0
        beq NuF
        dec t1
        bne NuL
        lda #DEAD
        sta st,x
        rts
NuF     sty cur,x
        lda #WAITREL
        sta st,x
        rts

; A * t2 (0..63) / 32 -> A (high), t1 (low)
Mul     sta t0
        lda t2
        sta t1
        lda #0
        ldy #8
        lsr t1
MuL     bcc Mu1
        clc
        adc t0
Mu1     ror
        ror t1
        dey
        bne MuL
        ldy #5
Mu2     lsr
        ror t1
        dey
        bne Mu2
        rts

; blast centre: t1 = column, t2 = row
Centre  lda xh,x
        lsr
        lsr
        sta t1
        lda yh,x
        lsr
        lsr
        sta t2
        rts

; set (t0=$FF) or clear (t0=0) rows A down to bstop of the blast disc
Blast   stx t7
        pha
        jsr Centre
        pla
        tax
BlRow   stx t3
        txa
        clc
        adc t2
        sec
        sbc #2
        beq BlNext                      ; bedrock
        cmp #20
        bcs BlNext
        sta t4                          ; row
        lda t1
        sec
        sbc HalfW,x
        sta t5                          ; first column
        lda Width,x
        sta t6
BlCol   ldx t5
        cpx #40
        bcs BlSkip
        lda ColBase,x
        clc
        adc t4
        tay
        lda SCR,y
        ora ColMask,x
        bit t0
        bmi BlSet
        eor ColMask,x
BlSet   sta SCW,y
BlSkip  inc t5
        dec t6
        bne BlCol
BlNext  ldx t3
        dex
        cpx bstop
        bne BlRow
        ldx t7
        jmp PlNext

; remove every gun, friend or foe, touched by the blast disc
Kill    stx t7
        jsr Centre
        lsr                             ; refresh the bands around it first
        clc
        adc #2
        cmp #11
        bcc KiR
        lda #10
KiR     sta rr
        ldx #18
KiL     lda slotz,x
        bpl KiN
        and #$1F
        sec
        sbc t2
        clc
        adc #2
        cmp #5
        bcs KiN
        tay
        txa                             ; 0 <= 2n+1+hw-cx <= 2hw+1 ?
        sec
        rol
        clc
        adc HalfW,y
        sec
        sbc t1
        cmp KillW,y
        bcs KiN
        lda #0
        sta slotz,x
KiN     dex
        bne KiL
        ldx t7
        jmp PlNext

; one gun per call: drop a row if nothing is left underneath
Fall    ldx fall
        dex
        bpl Fa1
        ldx #17
Fa1     stx fall
        lda slots,x
        bpl FaX
        and #$1F
        cmp #2
        bcc FaX
        sta t0
        txa
        sec
        adc #0                          ; slot number
        asl                             ; left column (both share a byte)
        tay
        lda ColMask,y
        ora ColMask+1,y
        sta t1
        lda ColBase,y
        clc
        adc t0
        tay
        dey                             ; (SCR-1,y would cross a page, and the dummy
        lda SCR,y                       ; read would hit the RAM's write port)
        and t1
        bne FaX
        dec slots,x
        lda t0                          ; refresh its band, then the one below
        lsr
        tay
        iny
        sty rr
FaX     rts

StDead  = PlNext

; ==================================================================== tables
Teams   .byte 2,3,4,2,3,3
Humans  .byte 2,3,4,1,2,1
TeamCol .byte $1C,$46,$AC,$0E
TeamBits .byte $80,$A0,$C0,$E0
        .byte 0
FireM   .byte $80,$40,$08,$04
Steps   .byte -4,-3,-2,-1,1,2,3,4
BoMode  .byte $00,$00,$00,$00,$FF,$FF
BoFirst .byte 1,4,$FF,0,1,4
BoLast  .byte $FF,1,0,0,$FF,1
HalfW   .byte 1,2,2,2,1
Width   .byte 3,5,5,5,3
KillW   .byte 4,6,6,6,4
StLo    .byte <[StDead-1],<[StAim-1],<[StCharge-1],<[StFly-1],<[StBoom-1],<[StWait-1],<[StLaunch-1]
StHi    .byte >[StDead-1],>[StAim-1],>[StCharge-1],>[StFly-1],>[StBoom-1],>[StWait-1],>[StLaunch-1]
Digits  .byte 2,6,2,2,7, 7,1,7,4,7, 7,1,3,1,7, 5,5,7,1,1, 7,4,7,1,7, 7,4,7,5,7
        INCLUDE "gen_tables.inc"
        ECHO "Bank 0 free:", [$FFBE-.]d

; Every bank carries the same switching code at the same address.
ToField = $FFD0
ToOver  = $FFD6
Reset   = $FFDC
ToBuild = $FFE2
ToWait  = $FFE8
ToAi    = $FFEE
ToAiX   = $FFCA
ToMore  = $FFBE
ToOS    = $FFC4
        MAC STUBS
        ORG {1}+$FBE
        RORG $FFBE
        sta $FFFA
        jmp MoreRR
        sta $FFF8
        jmp WaitOS
        sta $FFF8
        jmp PlNext
        sta $FFF9
        jmp FieldStart
        sta $FFF8
        jmp Overscan
        sta $FFF8
        jmp Start
        sta $FFFA
        jmp BuildDL
        sta $FFF8
        jmp WaitVB
        sta $FFFA
        jmp AiPick
        ORG {1}+$FFA
        RORG $FFFA
        .word Reset,Reset,Reset
        ENDM
        STUBS $1000

; ============================================================================
;  Bank 1: battlefield kernel. 10 bands of 16 lines (two terrain rows each).
;  Both player sprites may be repositioned once per band, in lines 0 and 1.
;  X = terrain row, Y = y position. The PF registers are rewritten mid-line on
;  every line, so every instruction's place matters.
; ============================================================================
        ORG $2000
        RORG $F000
        ds 512,$FF

        MAC KLINE                       ; {1} = sprite/missile number; ends at 58
        sta WSYNC
        KBODY {1}
        ENDM
        MAC KBODY
        lda (gp{1}),y
        sta GRP{1}
        lda PF0L,x
        sta PF0
        lda PF1L,x
        sta PF1
        lda PF2L,x
        sta PF2
        lda PF0R,x
        sta PF0
        lda PF1R,x
        sta PF1
        lda PF2R,x
        sta PF2
        lda (mp{1}),y
        sta ENAM{1}
        ENDM
        MAC POLL
        lda INPT{1}
        bmi .p
        inc pad+{1}
.p
        ENDM

FieldStart
        lda plo+19
        sta ptr0
        lda phi+19
        sta ptr0+1
        lda plo+18
        sta ptr1
        lda phi+18
        sta ptr1+1
        sta WSYNC
        lda glist+19
        sta gp0
        lda #>ShapePg
        sta gp0+1
        sta gp1+1
        lda #>MissT
        sta mp0+1
        sta mp1+1
        lda RowCol+19
        sta COLUPF
        ldx #19
        ldy #80
        jmp (ptr0)                      ; -> line 0 -> line 1 -> Line2

Line2   KLINE 0
        lda glist-1,x
        sta gp1
        lda clist-1,x
        sta COLUP1
        KLINE 1                         ; 3
        POLL 0
        dey
        KLINE 0                         ; 4
        POLL 3
        KLINE 1                         ; 5
        POLL 1
        dey
        KLINE 0                         ; 6
        POLL 2
        KLINE 1                         ; 7
        dey
        dex
        lda RowCol,x
        sta WSYNC                       ; 8: lower terrain row; its colour must
        sta COLUPF                      ; change in horizontal blanking
        KBODY 0
        lda phi-1,x                     ; next band's sprite 0 position
        sta ptr0+1
        KLINE 1                         ; 9: next band's sprite 1 position
        lda plo-2,x
        sta ptr1
        dey
        KLINE 0                         ; 10
        lda phi-2,x
        sta ptr1+1
        lda plo-1,x
        sta ptr0
        KLINE 1                         ; 11
        POLL 0
        dey
        KLINE 0                         ; 12
        POLL 3
        KLINE 1                         ; 13
        POLL 1
        dey
        KLINE 0                         ; 14
        POLL 2
        KLINE 1                         ; 15
        lda glist-1,x
        sta gp0
        dex
        jmp (ptr0)

FieldDone
        sta WSYNC
        lda #$82
        sta VBLANK
        lda #0
        sta GRP0
        sta GRP1
        sta PF0
        sta PF1
        sta PF2
        sta ENAM0
        sta ENAM1
        jmp ToOver

        INCLUDE "gen_kernel.inc"

RowCol  .byte $F2,$F2,$F2,$F4,$F4,$F4,$F6,$F6,$E6,$D4,$D4,$C6,$C6,$C8,$C8,$08,$0A,$0C,$0C,$0E

        ALIGN 256
ShapePg ds 84,0                         ; blank sprite, also padding
        MAC SHAPE                       ; bottom line first; 6 pixels wide, centred
        .byte {1},{2},{3},0,0,0,0,0
        ENDM
        SHAPE %01111110,%00111100,%00011000
        SHAPE %01111110,%00111100,%00011110
        SHAPE %01111110,%00111100,%00011100
        SHAPE %01111110,%00111100,%00001100
        SHAPE %01111110,%00111100,%00110000
        SHAPE %01111110,%00111100,%00111000
        SHAPE %01111110,%00111100,%01111000
S_IDLE  = 84
S_R1    = 92
S_R2    = 100
S_R3    = 108
S_L3    = 116
S_L2    = 124
S_L1    = 132
        ds 4,0

        ALIGN 256
MissT   ds 80,0
        .byte 2
        ds 80,0

        ALIGN_FIT 80
        INCLUDE "gen_sky.inc"
        ECHO "Bank 1 free:", [$FFBE-.]d
        STUBS $2000

; ============================================================================
;  Bank 2: vertical blank. Maintains the display list: in each band (two terrain
;  rows) the two sprites can show any two guns, each in its team's colour, so
;  guns only take turns while three or more stand in the same band.
;  The list persists; every frame refreshes as many bands as time allows.
; ============================================================================
        ORG $3000
        RORG $F000
        ds 512,$FF

rb      = t2            ; band being refreshed
key     = t3
cnt     = t4
g1      = t5
g2      = t6
BuildDL ldx #0                          ; teams 0-1, then 2-3
        ldy modeR
        lda Teams1,y
        cmp #3
        bcc BdTwo
        lda frame
        and #1
        asl
        tax
BdTwo   stx teamA
        jsr Barrel
        inx
        jsr Barrel

        ldx teamA                       ; shells and dots
        jsr Missile                     ; -> A = x, y = table offset, t0 = size
        sta objx+2
        sty mp0
        ldy t0
        sty NUSIZ0
        ldx teamA
        inx
        jsr Missile
        sta objx+3
        sty mp1
        ldy t0
        sty NUSIZ1

; One band per vertical blank: crowded ones first, so that their guns alternate
; quickly, but every fourth frame and whenever there are none the next in turn.
        lda frame
        and #3
        beq BdTurn
        lsr
        lda crA
        ldy crB
        bcc BdCr1
        tya
        ldy crA
BdCr1   tax
        bpl BdCr2
        tya
        bmi BdTurn
BdCr2   jsr Refresh
        jmp BdDone
BdTurn  jsr NextRR
BdDone

; A missile shares its sprite's colour. Swap the two if that suits the guns in
; those bands better, and colour sprites that show no gun there.
        ldx teamA
        lda mp0
        ldy #1
        jsr Match
        bcc BdSwap
        inx
        lda mp1
        ldy #0
        jsr Match
        bcs BdKeep
BdSwap  lda mp0
        ldy mp1
        sty mp0
        sta mp1
        lda objx+2
        ldy objx+3
        sty objx+2
        sta objx+3
        ldx teamA
        lda st,x                        ; explosion width goes along
        jsr Width4
        sta NUSIZ1
        lda st+1,x
        jsr Width4
        sta NUSIZ0
        inx
        lda mp0
        ldy #1
        jsr Match
        dex
        lda mp1
        ldy #0
        jsr Match
BdKeep
        lda #16                         ; indicator digits
        sta objx
        lda #24
        sta objx+1

; Position the objects, and release the paddle capacitors at one of four phases
; two lines apart: the kernel polls each paddle every 8 lines, and summing four
; staggered frames gives 2-line resolution.
BdWait  lda INTIM
        cmp #TIMP
        bcs BdWait
        lda frame
        and #3
        sta t0
        ldx #3
        sta WSYNC
BdPos   cpx t0
        bne BdP1
        lda #2
        sta VBLANK
BdP1    lda objx,x
        jsr PosObj
        lda objx,x                      ; always two lines per object: from 120 on
        cmp #120                        ; PosObj itself runs into the second one
        bcs BdP2
        sta WSYNC
BdP2    dex
        bpl BdPos
        sta WSYNC
        sta HMOVE
        lda #0
        sta CTRLPF
        jmp ToWait

Width4  cmp #BOOM
        beq Wi8
        lda #$10
        rts
Wi8     lda #$30
        rts

; missile with table offset A for team X on sprite 0 (y=1) or 1 (y=0): C set if
; the colour fits. Takes over the colour of a sprite without a gun in that band.
Match   sty t0
        eor #$FF                        ; 80 - offset = y position
        sec
        adc #80
        bmi MaYes                       ; off screen
        lsr
        lsr
        and #$FE
        ora t0
        tay
        lda glist,y
        bne MaGun
        lda TmCol1,x
        sta clistW,y
MaYes   sec
        rts
MaGun   lda clist,y
        cmp TmCol1,x
        beq MaYes
        clc
        rts

; player X's barrel: note active gun and shape, and show it right away
Barrel  lda #0
        sta apos,x
        ldy st,x
        dey
        cpy #2                          ; AIM or CHARGE
        bcs PaX
        lda angleR,x
        adc #3                          ; C clear
        lsr
        lsr
        lsr
        lsr
        tay
        lda BarrelS,y
        sta bshpW,x
        ldy cur,x
        sty apos,x
        lda slotz,y
        bpl PaX
        tay
        clc
        lda GunG-128,y
        adc bshp,x
        sta t0
        tya
        and #$1E
        tay
        lda apos,x
        cmp epos,y
        beq PaPut
        iny
        cmp epos,y
        bne PaX
PaPut   lda t0
        sta glist,y
PaX     rts

; overscan had time left: refresh one more band
MoreRR  jsr NextRR
        jmp ToOS

NextRR  ldx rr
        dex
        bpl Nr1
        ldx #9
Nr1     stx rr
        txa

; find the guns standing in band A and give the two sprites to two of them
Refresh sta rb
        asl
        ora #$80
        sta key
        ldx #0
.n      SET 1
        REPEAT 18
        lda slotz+.n
        eor key
        and #$9E
        bne *+8
        lda #.n
        sta foundW,x
        inx
.n      SET .n+1
        REPEND
        ldy #0
        sty g2
        cpx #3
        bcs RfCrowd
        lda rb                          ; not crowded (any more)
        cmp crA
        bne Rf1
        lda #$FF
        sta crA
Rf1     lda rb
        cmp crB
        bne Rf2
        lda #$FF
        sta crB
Rf2     txa
        beq RfNone
        lda found
        sta g1
        dex
        beq RfPut
        lda found+1
        sta g2
        bne RfPut
RfNone  sta g1
        beq RfPut

RfCrowd stx cnt                         ; take turns, two at a time
        ldy rb
        cpy crA
        beq RfC2
        cpy crB
        beq RfC2
        lda crA
        bpl RfC1
        sty crA
        bmi RfC2
RfC1    lda crB
        bpl RfC2
        sty crB
RfC2    lda rot,y
        clc
        adc #2
RfC3    cmp cnt
        bcc RfC4
        sbc cnt
        bcs RfC3
RfC4    sta rotW,y
        tax
        lda found,x
        sta g1
        inx
        cpx cnt
        bcc RfC5
        ldx #0
RfC5    lda found,x
        sta g2

; teams 0 and 2 prefer sprite 0, teams 1 and 3 sprite 1
RfPut   ldx g1
        lda slotz,x
        and #$20
        beq RfEven
        ldy g2
        sty g1
        stx g2
RfEven  ldx g1                          ; sprite 0
        jsr GunLook
        lda key
        and #$1E
        tay
        iny
        lda t0
        sta glist,y
        txa
        sta eposW,y
        beq RfP1
        lda t1
        sta clistW,y
        lda V0Lo,x
        sta ploW,y
        lda V0Hi,x
        sta phiW,y
RfP1    ldx g2                          ; sprite 1
        jsr GunLook
        lda key
        and #$1E
        tay
        lda t0
        sta glist,y
        txa
        sta eposW,y
        beq RfX
        lda t1
        sta clistW,y
        lda V1Lo,x
        sta ploW,y
        lda V1Hi,x
        sta phiW,y
RfX     rts

; gun at position X (0 = none) -> t0 = shape pointer, t1 = colour
GunLook lda #0
        sta t0
        txa
        beq RfX
        lda slotz,x
        tay
        lda GunC-128,y
        sta t1
        lda GunG-128,y
        sta t0
        lda GunT-128,y
        tay
        txa
        cmp apos,y
        bne RfX
        lda bshp,y
        clc
        adc t0
        sta t0
        rts

Missile lda #$10                        ; 2 clocks wide
        sta t0
        lda st,x
        cmp #FLY
        beq MiFly
        cmp #BOOM
        beq MiBoom
        cmp #AIM
        beq MiDot
        cmp #CHARGE
        beq MiDot
        ldy #81                         ; hidden
        lda #8
        rts
MiBoom  lda #$30                        ; 8 clocks wide
        sta t0
        lda xh,x
        sec
        sbc #3
        bcs MiY
        lda #0
        beq MiY
MiFly   lda xh,x
MiY     pha
        lda yh,x
        jmp MiOff
MiDot   ldy angleR,x
        lda cur,x
        asl
        asl
        asl
        adc #3
        adc DotX,y
        pha
        lda DotY,y
        sta t1
        ldy cur,x
        lda slotz,y
        and #$1F
        asl
        asl
        adc #2
        adc t1
MiOff   eor #$FF                        ; offset = 80 - y, 81 if off screen
        clc
        adc #81
        cmp #81
        bcc Mi1
        lda #81
Mi1     tay
        pla
        rts

        ALIGN_FIT 24
PosObj  sec
        sta WSYNC
PoL     sbc #15
        bcs PoL
        eor #7
        asl
        asl
        asl
        asl
        sta.wx HMP0,x
        sta RESP0,x
        rts

; ============================================================ CPU gunner
; Random enemy gun, one of two steep trajectories, small random force error.
AiPick  jsr Random2
        and #15
        tay
        lda TmBits2,x
        sta t0
        lda #18
        sta t1
AiL     iny
        cpy #19
        bcc Ai1
        ldy #1
Ai1     lda slotz,y
        bpl Ai2
        and #$E0
        cmp t0
        bne AiF
Ai2     dec t1
        bne AiL
        jmp ToAiX
AiF     lda slotz,y                     ; row difference -> table line
        and #$1F
        sta t2
        sty t3
        ldy cur,x
        lda slotz,y
        and #$1F
        eor #$FF
        sec
        adc t2
        clc
        adc #14
        bpl AiR1                        ; limit to the table's +-14 rows
        lda #0
AiR1    cmp #29
        bcc AiR2
        lda #28
AiR2    lsr
        sta t2
        asl
        asl
        asl
        asl
        adc t2                          ; x17
        sta t2
        lda t3                          ; distance in gun positions
        sec
        sbc cur,x
        sta t3                          ; sign = direction
        bcs Ai3
        eor #$FF
        adc #1
Ai3     clc
        adc t2
        tay
        dey
        jsr Random2
        sta t4
        bmi AiB
        lda AiForce0,y
        sta t5
        lda #AI_A0
        bne AiC
AiB     lda AiForce1,y
        sta t5
        lda #AI_A1
AiC     bit t3
        bpl AiD
        sta t6                          ; shoot left: 180 degrees - angle
        lda #90
        sec
        sbc t6
AiD     sta xl,x
        lda t4
        bit SWCHB                       ; left difficulty: A = sharp, B = sloppy
        bvs AiSharp
        and #15
        clc
        adc t5
        sec
        sbc #7                          ; error -7..+8
        bcs AiClip
        lda #0
        beq AiClip
AiSharp and #3
        clc
        adc t5
        sec
        sbc #1                          ; error -1..+2
AiClip
        cmp #63
        bcc AiE
        lda #62
AiE     sta xh,x
        lda #AIM
        sta st,x
        jmp ToAiX

Random2 lda rng
        asl
        bcc Rn21
        eor #$1D
Rn21    sta rng
        eor frame
        rts


Teams1  .byte 2,3,4,2,3,3
TmBits2 .byte $80,$A0,$C0,$E0
TmCol1  .byte $1C,$46,$AC,$0E
BarrelS .byte S_R1-S_IDLE,S_R2-S_IDLE,S_R3-S_IDLE,S_L3-S_IDLE,S_L2-S_IDLE,S_L1-S_IDLE
        INCLUDE "gen_vtab.inc"
        INCLUDE "gen_dotx.inc"
        INCLUDE "gen_doty.inc"
        INCLUDE "gen_guntab.inc"
        INCLUDE "gen_ai.inc"
        ECHO "Bank 2 free:", [$FFBE-.]d
        STUBS $3000
