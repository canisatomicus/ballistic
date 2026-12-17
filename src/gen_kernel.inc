V0_0
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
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
	dey
	lda (mp0),y
	sta ENAM0
	nop
	nop
	nop
	jmp (ptr1)
V0_1
	sta WSYNC
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	dey
	sta RESP0
	lda PF2L,x
	sta PF2
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	lda (mp0),y
	sta ENAM0
	lda (skyp),y
	bit $80
	sta COLUBK
	jmp (ptr1)
V0_2
	sta WSYNC
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta RESP0
	sta PF2
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	lda (mp0),y
	sta ENAM0
	lda (skyp),y
	bit $80
	sta COLUBK
	jmp (ptr1)
V0_3
	sta WSYNC
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	sta RESP0
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	lda (mp0),y
	sta ENAM0
	lda (skyp),y
	bit $80
	sta COLUBK
	jmp (ptr1)
V0_4
	sta WSYNC
	lda (skyp),y
	sta.w COLUBK
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	sta RESP0
	lda PF2L,x
	sta PF2
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	lda (mp0),y
	sta ENAM0
	nop
	jmp (ptr1)
V0_5
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta RESP0
	sta PF2
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	lda (mp0),y
	sta ENAM0
	bit $80
	jmp (ptr1)
V0_6
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	sta RESP0
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	lda (mp0),y
	sta ENAM0
	bit $80
	jmp (ptr1)
V0_7
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	bit $80
	sta RESP0
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	lda (mp0),y
	sta ENAM0
	jmp (ptr1)
V0_8
	sta WSYNC
	lda (skyp),y
	sta.w COLUBK
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	lda PF0R,x
	sta RESP0
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	lda (mp0),y
	sta ENAM0
	nop
	jmp (ptr1)
V0_9
	sta WSYNC
	lda (skyp),y
	sta.w COLUBK
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	lda PF0R,x
	sta PF0
	sta RESP0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	lda (mp0),y
	sta ENAM0
	nop
	jmp (ptr1)
V0_10
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta RESP0
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	lda (mp0),y
	sta ENAM0
	bit $80
	jmp (ptr1)
V0_11
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	lda PF0R,x
	sta PF0
	dey
	lda PF1R,x
	sta RESP0
	sta PF1
	lda PF2R,x
	sta PF2
	lda (mp0),y
	sta ENAM0
	bit $80
	jmp (ptr1)
V0_12
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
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
	dey
	sta RESP0
	lda PF2R,x
	sta PF2
	lda (mp0),y
	sta ENAM0
	bit $80
	jmp (ptr1)
V0_13
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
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
	dey
	bit $80
	sta RESP0
	lda PF2R,x
	sta PF2
	lda (mp0),y
	sta ENAM0
	jmp (ptr1)
V0_14
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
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
	sta RESP0
	dey
	lda (mp0),y
	sta ENAM0
	bit $80
	jmp (ptr1)
V0_15
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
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
	bit $80
	sta RESP0
	dey
	lda (mp0),y
	sta ENAM0
	jmp (ptr1)
V0_16
	sta WSYNC
	lda (skyp),y
	sta COLUBK
	lda #0
	sta GRP0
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
	dey
	bit $80
	sta RESP0
	lda (mp0),y
	sta ENAM0
	jmp (ptr1)
V0_17
	sta WSYNC
	lda (skyp),y
	sta.w COLUBK
	lda #0
	sta GRP0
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
	dey
	lda (mp0),y
	sta RESP0
	sta ENAM0
	nop
	jmp (ptr1)
V0_18
	sta WSYNC
	lda (skyp),y
	sta.w COLUBK
	lda #0
	sta GRP0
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
	dey
	lda (mp0),y
	sta ENAM0
	sta RESP0
	nop
	jmp (ptr1)
V1_0
	lda #0
	sta GRP1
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
	nop
	nop
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_1
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	nop
	sta RESP1
	lda PF2L,x
	sta PF2
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_2
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta RESP1
	sta PF2
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_3
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	sta RESP1
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_4
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	bit $80
	sta RESP1
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_5
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	lda (mp1),y
	sta RESP1
	sta ENAM1
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	dey
	jmp Line2
V1_6
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	lda PF0R,x
	nop
	nop
	sta RESP1
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_7
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta RESP1
	sta PF1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_8
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	lda PF0R,x
	sta PF0
	lda PF1R,x
	nop
	sta RESP1
	sta PF1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_9
	lda #0
	sta GRP1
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
	nop
	sta RESP1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_10
	lda #0
	sta GRP1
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
	lda (mp1),y
	sta RESP1
	sta ENAM1
	lda PF2R,x
	sta PF2
	dey
	jmp Line2
V1_11
	lda #0
	sta GRP1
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
	bit $80
	sta RESP1
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_12
	lda #0
	sta GRP1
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
	nop
	nop
	nop
	sta RESP1
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_13
	lda #0
	sta GRP1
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
	nop
	nop
	sta PF2
	nop
	sta RESP1
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_14
	lda #0
	sta GRP1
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
	nop
	nop
	sta PF2
	nop
	nop
	sta RESP1
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_15
	lda #0
	sta GRP1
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
	nop
	nop
	sta PF2
	lda (mp1),y
	nop
	sta RESP1
	sta ENAM1
	dey
	jmp Line2
V1_16
	lda #0
	sta GRP1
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
	nop
	nop
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	sta RESP1
	jmp Line2
V1_17
	lda #0
	sta GRP1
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
	nop
	nop
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	nop
	sta RESP1
	jmp Line2
V1_18
	lda #0
	sta GRP1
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
	nop
	nop
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	nop
	bit $80
	sta RESP1
	jmp Line2
	ALIGN_FIT 80
V0Lo
	.byte <V0_0
	.byte <V0_1
	.byte <V0_2
	.byte <V0_3
	.byte <V0_4
	.byte <V0_5
	.byte <V0_6
	.byte <V0_7
	.byte <V0_8
	.byte <V0_9
	.byte <V0_10
	.byte <V0_11
	.byte <V0_12
	.byte <V0_13
	.byte <V0_14
	.byte <V0_15
	.byte <V0_16
	.byte <V0_17
	.byte <V0_18
	.byte <FieldDone
V0Hi
	.byte >V0_0
	.byte >V0_1
	.byte >V0_2
	.byte >V0_3
	.byte >V0_4
	.byte >V0_5
	.byte >V0_6
	.byte >V0_7
	.byte >V0_8
	.byte >V0_9
	.byte >V0_10
	.byte >V0_11
	.byte >V0_12
	.byte >V0_13
	.byte >V0_14
	.byte >V0_15
	.byte >V0_16
	.byte >V0_17
	.byte >V0_18
	.byte >FieldDone
V1Lo
	.byte <V1_0
	.byte <V1_1
	.byte <V1_2
	.byte <V1_3
	.byte <V1_4
	.byte <V1_5
	.byte <V1_6
	.byte <V1_7
	.byte <V1_8
	.byte <V1_9
	.byte <V1_10
	.byte <V1_11
	.byte <V1_12
	.byte <V1_13
	.byte <V1_14
	.byte <V1_15
	.byte <V1_16
	.byte <V1_17
	.byte <V1_18
	.byte <FieldDone
V1Hi
	.byte >V1_0
	.byte >V1_1
	.byte >V1_2
	.byte >V1_3
	.byte >V1_4
	.byte >V1_5
	.byte >V1_6
	.byte >V1_7
	.byte >V1_8
	.byte >V1_9
	.byte >V1_10
	.byte >V1_11
	.byte >V1_12
	.byte >V1_13
	.byte >V1_14
	.byte >V1_15
	.byte >V1_16
	.byte >V1_17
	.byte >V1_18
	.byte >FieldDone
