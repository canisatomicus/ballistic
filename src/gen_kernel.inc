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
	lda (skyp),y
	sta COLUBK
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
	lda (skyp),y
	bit $80
	sta COLUBK
	jmp (ptr1)
V0_9
	sta WSYNC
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
	lda (skyp),y
	bit $80
	sta COLUBK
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
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda (skyp),y
	sta.w COLUBK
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
	lda #0
	sta GRP0
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda (skyp),y
	sta.w COLUBK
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
	lda clist,x
	sta COLUP0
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
	lda clist,x
	sta COLUP0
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
	lda clist,x
	sta RESP1
	sta COLUP0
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
V1_3
	lda clist,x
	sta COLUP0
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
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
	lda clist,x
	sta COLUP0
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
	lda clist,x
	sta COLUP0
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
	lda (mp1),y
	sta ENAM1
	sta RESP1
	lda PF0R,x
	sta PF0
	lda PF1R,x
	sta PF1
	lda PF2R,x
	sta PF2
	lda clist,x
	sta COLUP0
	dey
	jmp Line2
V1_7
	lda clist,x
	sta COLUP0
	lda #0
	sta GRP1
	lda PF0L,x
	sta PF0
	lda PF1L,x
	sta PF1
	lda PF2L,x
	sta PF2
	lda PF0R,x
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
V1_8
	lda clist,x
	sta COLUP0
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
V1_9
	lda clist,x
	sta COLUP0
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
	nop
	sta RESP1
	lda PF1R,x
	sta PF1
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
	lda clist,x
	sta COLUP0
	dey
	jmp Line2
V1_11
	lda clist,x
	sta COLUP0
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
	sta RESP1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_12
	lda clist,x
	sta COLUP0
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
	bit $80
	sta RESP1
	lda PF2R,x
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	jmp Line2
V1_13
	lda clist,x
	sta COLUP0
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
	sta RESP1
	sta PF2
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
	bit $80
	sta PF2
	lda (mp1),y
	sta RESP1
	sta ENAM1
	lda clist,x
	sta COLUP0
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
	bit $80
	sta PF2
	lda (mp1),y
	sta ENAM1
	sta RESP1
	lda clist,x
	sta COLUP0
	dey
	jmp Line2
V1_16
	lda clist,x
	sta COLUP0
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
	sta PF2
	lda (mp1),y
	nop
	sta RESP1
	sta ENAM1
	dey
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
	lda (mp1),y
	sta ENAM1
	lda PF2R,x
	sta PF2
	dey
	lda clist,x
	nop
	sta RESP1
	sta COLUP0
	jmp Line2
V1_18
	lda clist,x
	sta COLUP0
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
	sta PF2
	lda (mp1),y
	sta ENAM1
	dey
	nop
	sta RESP1
	jmp Line2
