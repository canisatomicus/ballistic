; ============================================================================
;  BALLISTIC - simultaneous artillery for the Atari 2600 (NTSC, paddles)
;  8K F8 bankswitching + 128 bytes Superchip RAM (F8SC)
;
;  Bank 0: game logic, vertical blank, score/indicator area
;  Bank 1: battlefield kernel (see tools/gen.py for the generated lines)
;
;  Vertical positions count UP from the bottom: y 0..79 in two-scanline units,
;  row = y/4 (0..19). The terrain is a 40x20 bitmap kept in Superchip RAM.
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

; ---- Superchip RAM: write port $F000, read port $F080
SCW     = $F000
SCR     = $F080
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

TIMV    = 33
TIMO    = 34

; ---- RIOT RAM
        SEG.U vars
        ORG $80
slots   ds 18           ; guns by position 1..18: alive(7) team(6-5) row(4-0)
slotz   = slots-1
st      ds 4            ; player state. Must sit just before exitb/plist: the
exitb   ds 1            ; kernel reads plist-2 and plist-1 (=19 ends the field)
plist   ds 20           ; per band: sprite position (odd: P0, even: P1)
glist   ds 20           ; per band: sprite shape pointer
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
        ds 256,$FF      ; hidden by Superchip RAM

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
; Release the paddle capacitors at one of four phases. The kernel polls each
; paddle every 8 lines; summing four staggered frames gives 2-line resolution.
        lda frame
        and #3
        asl
        sta t0
        ldy #7
Dith    sta WSYNC
        dey
        cpy t0
        bne DithN
        lda #2
        sta VBLANK
DithN   tya
        bne Dith
        
; ---------------------------------------------------------------- indicators
; Four 8-line rows: angle in degrees on the left, force bar on the right.
hrow    = ptr1+1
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
SndX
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
        bcs GenUnits
        lsr
        tax                             ; x = column pair
        bcs GenDraw
        cpx #0
        bne GenWalk
        jsr Random
        and #7
        adc #3
        bne GenSet
GenWalk jsr Random                      ; random walk, reflected at the limits
        lsr
        lsr
        and #7
        tay
        lda heights-1,x
        clc
        adc Steps,y
        cmp #2
        bcc GenRefl
        cmp #15
        bcc GenSet
GenRefl lda heights-1,x
        sec
        sbc Steps,y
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

GenUnits
        cmp #56
        bcs GenSmooth
        and #3                          ; (40 is a multiple of 4)
        tax
        ldy modeR
        cmp Teams,y
        bcs GenNext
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
        lda gtry                        ; prefer a band of its own per gun, so
        cmp #12                         ; one sprite can show them flicker-free
        bcs GuOk
        ldy #18
GuChk   lda slotz,y
        sec
        sbc t0
        cmp #32
        bcs GuC2
        eor t1
        and #$1E
        beq GuFail
GuC2    dey
        bne GuChk
GuOk    lda t1
        ora t0
        sta slotz,x
        lda #0
        sta gtry
        beq GenNext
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
        bne GenNext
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
        jsr AiPick
        jmp PlNext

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
        lda SCR-1,y
        and t1
        bne FaX
        dec slots,x
FaX     rts

; ============================================================ CPU gunner
; Random enemy gun, one of two steep trajectories, small random force error.
AiPick  jsr Random
        and #15
        tay
        lda TeamBits,x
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
        rts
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
        lsr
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
        jsr Random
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
        rts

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
        ECHO "Bank 0 free:", [$FFD0-.]d

        MAC STUBS
        ORG {1}+$FD0
        RORG $FFD0
{2}     sta $FFF9                       ; to bank 1
        jmp {3}
{4}     sta $FFF8                       ; to bank 0
        jmp {5}
{6}     sta $FFF8
        jmp {7}
{8}     sta $FFF9
        jmp {9}
{10}    sta $FFF8
        jmp {11}
        ORG {1}+$FFA
        RORG $FFFA
        .word {6},{6},{6}
        ENDM
        STUBS $1000,ToField,$FFFF,ToOver,Overscan,Reset,Start,ToBuild,$FFFF,ToWait,WaitVB

; ============================================================================
;  Bank 1: battlefield kernel. 10 bands of 16 lines (two terrain rows each).
;  Both player sprites may be repositioned once per band, in lines 0 and 1.
;  X = terrain row, Y = y position. The PF registers are rewritten mid-line on
;  every line, so every instruction's place matters.
; ============================================================================
        ORG $2000
        RORG $F000
        ds 256,$FF

        MAC KLINE                       ; {1} = sprite/missile number; ends at 58
        sta WSYNC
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
        ldy plist+19
        lda V0Lo,y
        sta ptr0
        lda V0Hi,y
        sta ptr0+1
        ldy plist+18
        lda V1Lo,y
        sta ptr1
        lda V1Hi,y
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
        lda RowCol,x
        sta COLUPF
        KLINE 1                         ; 3
        POLL 0
        dey
        KLINE 0                         ; 4
        POLL 3
        KLINE 1                         ; 5
        POLL 1
        dey
        KLINE 0                         ; 6: next band's sprite 0 position
        ldy plist-2,x
        lda V0Lo,y
        sta ptr0
        ldy Y0,x
        KLINE 1                         ; 7
        POLL 2
        dey
        dex
        KLINE 0                         ; 8: lower terrain row
        ldy plist-1,x
        lda V0Hi,y
        sta ptr0+1
        ldy Y3,x
        KLINE 1                         ; 9: next band's sprite 1 position
        ldy plist-2,x
        lda V1Lo,y
        sta ptr1
        ldy Y2,x
        KLINE 0                         ; 10
        ldy plist-2,x
        lda V1Hi,y
        sta ptr1+1
        ldy Y2,x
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
        jmp ToOver1

        INCLUDE "gen_kernel.inc"

        ALIGN_FIT 80
Y0
.n      SET 0
        REPEAT 20
        .byte .n
.n      SET .n+4
        REPEND
Y2
.n      SET 2
        REPEAT 20
        .byte .n
.n      SET .n+4
        REPEND
Y3
.n      SET 3
        REPEAT 20
        .byte .n
.n      SET .n+4
        REPEND
RowCol  .byte $F2,$F2,$F2,$F4,$F4,$F4,$F6,$F6,$E6,$D4,$D4,$C6,$C6,$C8,$C8,$08,$0A,$0C,$0C,$0E

        ALIGN 256
ShapePg ds 84,0                         ; blank sprite, also padding
        MAC SHAPE                       ; bottom line first
        .byte {1},{2},{3},0,0,0,0,0
        ENDM
        SHAPE %11111111,%01111110,%00011000
        SHAPE %11111110,%01111100,%00111111
        SHAPE %11111110,%01111100,%00011110
        SHAPE %11111110,%01111100,%00011100
        SHAPE %01111111,%00111110,%00111000
        SHAPE %01111111,%00111110,%01111000
        SHAPE %01111111,%00111110,%11111100
S_IDLE  = 84
S_R1    = 92
S_R2    = 100
S_R3    = 108
S_L3    = 116
S_L2    = 124
S_L1    = 132
        ds 4,0
        INCLUDE "gen_dotx.inc"

        ALIGN 256
MissT   ds 80,0
        .byte 2
        ds 80,0
        INCLUDE "gen_doty.inc"

; ================================================= vertical blank: display list
tA5     = t0            ; alive+team bits shown by player sprites 0 and 1
tB5     = t1
actA    = t2            ; active gun position of each, 0 if none
actB    = t3
shA     = t4
shB     = t5
conf    = t6
tm      = t7

BuildDL lda #0
        ldx #19
BdClr   sta plist,x
        sta glist,x
        dex
        bpl BdClr
        lda #19
        sta exitb

        ldy modeR                       ; 3-4 teams alternate in pairs
        lda Teams1,y
        cmp #3
        lda frame
        and #3
        tay
        ldx #0
        bcc BdTwo
        lda frame
        lsr
        and #3
        tay
        lda frame
        and #1
        asl
        tax
BdTwo   lda ConfT,y
        sta conf
        stx tm
        lda TmBits1,x
        sta tA5
        lda TmBits1+1,x
        sta tB5
        jsr ActShape
        sta shA
        sty actA
        inx
        jsr ActShape
        sta shB
        sty actB

        ldx #18
BdL     lda slotz,x
        bpl BdN
        and #$E0
        cmp tA5
        bne BdB
        lda slotz,x
        and #$1E
        ora #1
        tay
        lda plist,y
        beq BdA1
        asl conf                        ; two guns in one band: take turns
        bcc BdN
BdA1    stx plist,y
        lda #S_IDLE
        cpx actA
        bne BdPut
        lda shA
        jmp BdPut
BdB     cmp tB5
        bne BdN
        lda slotz,x
        and #$1E
        tay
        lda plist,y
        beq BdB1
        asl conf
        bcc BdN
BdB1    stx plist,y
        lda #S_IDLE
        cpx actB
        bne BdPut
        lda shB
BdPut   sta mp0                         ; pointer = shape - 4*row
        lda slotz,x
        and #$1F
        asl
        asl
        eor #$FF
        sec
        adc mp0
        sta glist,y
BdN     dex
        bne BdL

; shells, explosions and aiming dots use the missiles
        ldx tm
        jsr Missile                     ; -> A = x, y = table offset, t0 = size
        sty mp0
        ldy t0
        sty NUSIZ0
        ldx #2
        jsr PosObj
        ldx tm
        inx
        jsr Missile
        sty mp1
        ldy t0
        sty NUSIZ1
        ldx #3
        jsr PosObj
        lda #16                         ; indicator digits
        ldx #0
        jsr PosObj
        lda #24
        inx
        jsr PosObj
        sta WSYNC
        sta HMOVE
        lda #0
        sta CTRLPF
        jmp ToWait1

; player X -> A = shape, Y = active gun (0 when not aiming)
ActShape
        ldy st,x
        dey
        cpy #2                          ; AIM or CHARGE
        bcs AsNone
        lda angleR,x
        adc #3
        lsr
        lsr
        lsr
        lsr
        tay
        lda BarrelS,y
        ldy cur,x
        rts
AsNone  ldy #0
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

Teams1  .byte 2,3,4,2,3,3
TmBits1 .byte $80,$A0,$C0,$E0
        .byte 0
ConfT   .byte $00,$AA,$55,$FF
BarrelS .byte S_R1,S_R2,S_R3,S_L3,S_L2,S_L1
        ALIGN_FIT 80
        INCLUDE "gen_sky.inc"
        ECHO "Bank 1 free:", [$FFD0-.]d
        STUBS $2000,ToField1,FieldStart,ToOver1,$FFFF,Reset1,$FFFF,ToBuild1,BuildDL,ToWait1,$FFFF
