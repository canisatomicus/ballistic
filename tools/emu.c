/* Minimal headless Atari 2600 (6507 + TIA + RIOT, FA cart: 12K + 256 bytes RAM) for testing.
   Video is modelled per colour clock; sound registers are only stored. */
#include <stdint.h>
#include <string.h>
typedef uint8_t u8; typedef uint16_t u16; typedef int64_t i64;
u8 rom[12288], ram[128], sc[256], tia[64]; u8 fb[320][160];
int paddle[4] = {100,100,100,100}; u8 swcha = 0xFF, swchb = 0xFF;
int bank, lines_last, line, bad_op, warn_exec; int min_sp, vis_first, vis_last; int hmoves_visible; int slack[256]; static int tfirst; int watch_pc, watch_min, wcode[4], wmax[4]; static int wfirst; static i64 wt[4];
static i64 cyc, tiacl, dump_release; static u8 A,X,Y,S,P; static u16 PC;
static int dumping, frame_done, objx[5]; static i64 timer_start; static int timer_val, timer_shift;
static i64 last_ws; int wp_n, wp_pc, wp_bank, wp_list[16]; static int wp_pend=-1; static int curpc; int line2_pc, late_pc, late_n, late_bank;
i64 vblank_idle, overscan_idle; int prof_max[2];

static int pix(int x){
  int on0=0,on1=0,m0=0,m1=0,pf=0;
  int d=(x-objx[0]+160)%160; if(d<8) on0=(tia[0x1B]>>(7-d))&1;
  d=(x-objx[1]+160)%160; if(d<8) on1=(tia[0x1C]>>(7-d))&1;
  d=(x-objx[2]+160)%160; m0=(tia[0x1D]&2)&&d<(1<<((tia[4]>>4)&3));
  d=(x-objx[3]+160)%160; m1=(tia[0x1E]&2)&&d<(1<<((tia[5]>>4)&3));
  /* the TIA latches each playfield bit at the start of its 4-clock column */
  static int pfbit; int c=(x/4)%20; if(x&3) pf=pfbit; else {
  if(c<4) pf=(tia[0x0D]>>(4+c))&1; else if(c<12) pf=(tia[0x0E]>>(11-c))&1; else pf=(tia[0x0F]>>(c-12))&1; pfbit=pf; }
  if(on0||m0) return tia[6]; if(on1||m1) return tia[7]; if(pf) return tia[8]; return tia[9];
}
static void tia_to(i64 cl){
  while(tiacl<cl){ int h=tiacl%228;
    if(h>=68 && line<320) fb[line][h-68]=(tia[1]&2)?0:pix(h-68);
    if(h==100 && !(tia[1]&2)){ if(vis_first<0) vis_first=line; vis_last=line; }
    tiacl++; if(h==227) line++; }
}
static void tiaw(int r,u8 v){
  i64 now=cyc*3; tia_to(now); int h=now%228, x=h-68;
  if(r>=0x0D&&r<=0x0F){ tia_to(now+2); tia[r]=v; return; } /* PF writes show 2 clocks late, as in Stella */
  switch(r){
   case 0: if((tia[0]&2)&&!(v&2)){} if(!(tia[0]&2)&&(v&2)){ lines_last=line; line=0; frame_done=1; } break;
   case 1: if((tia[1]&0x80)&&!(v&0x80)){ dump_release=now; } dumping=v>>7; break;
   case 2: cyc=(cyc+75)/76*76; if(!(tia[1]&2) && last_ws && cyc-last_ws>(bank==1 && PC==line2_pc?152:76) && cyc-last_ws<76*4){ late_n++; late_pc=PC; late_bank=bank; } last_ws=cyc; return;
   case 0x10: case 0x11: objx[r-0x10]= x<0?3:(x+5)%160; break;
   case 0x12: case 0x13: objx[r-0x10]= x<0?2:(x+4)%160; break;
   case 0x2A: if(!(tia[1]&2)) hmoves_visible++;
     for(int i=0;i<4;i++){ int m=((int8_t)tia[0x20+i])>>4; objx[i]=(objx[i]-m+160)%160; } break;
   case 0x2B: for(int i=0x20;i<0x25;i++) tia[i]=0; return;
  }
  tia[r]=v;
}
static u8 rd(u16 a){ a&=0x1FFF;
  if(a&0x1000){ int o=a&0xFFF; if(o==0xFF8)bank=0; if(o==0xFF9)bank=1; if(o==0xFFA)bank=2;
    if(o<0x100){ /* reading the write port stores garbage, as on real carts */ wp_pend=o; sc[o]=(u8)(cyc*37+o*11+5); return 0xFF; } if(o<0x200) return sc[o&0xFF]; return rom[bank*4096+o]; }
  if(!(a&0x80)){ int r=a&0xF; if(r>=8&&r<12){ if(dumping) return 0; return (cyc*3-dump_release>=(i64)paddle[r-8]*228)?0x80:0; }
    return (r==12||r==13)?0x80:0; }
  if(!(a&0x200)) return ram[a&0x7F];
  switch(a&7){ case 0: return swcha; case 2: return swchb;
    case 4: case 6: if(tfirst){ tfirst=0; int r=(timer_val<<timer_shift)-(int)(cyc-timer_start); if(r<slack[timer_val]) slack[timer_val]=r; } { i64 e=cyc-timer_start; i64 v=timer_val-1-((e-1)>>timer_shift); if(v<0){ v= (i64)(timer_val<<timer_shift)-e; return v&0xFF;} return v; } }
  return 0;
}
static void wr(u16 a,u8 v){ a&=0x1FFF;
  if(a&0x1000){ int o=a&0xFFF; if(o==0xFF8)bank=0; if(o==0xFF9)bank=1; if(o==0xFFA)bank=2; if(o<0x100){ sc[o]=v; if(o==wp_pend) wp_pend=-1; } return; }
  if(!(a&0x80)){ tiaw(a&0x3F,v); return; }
  if(!(a&0x200)){ ram[a&0x7F]=v; return; }
  if((a&0x14)==0x14){ static const int sh[4]={0,3,6,10}; timer_shift=sh[a&3]; timer_val=v; timer_start=cyc; tfirst=wfirst=1; }
}
#define NZ(v) (P=(P&0x7D)|((v)&0x80)|((v)?0:2))
static void adc(u8 m){ int t=A+m+(P&1); P=(P&0x3E)|((~(A^m)&(A^t)&0x80)>>1)|(t>255); A=t; NZ(A); }
static void cmp(u8 r,u8 m){ P=(P&~1)|(r>=m); u8 t=r-m; NZ(t); }
static void push(u8 v){ ram[S&0x7F]=v; S--; if(S<min_sp) min_sp=S; }
static u8 pop(void){ S++; return ram[S&0x7F]; }
static u8 rmw(int k,u8 m){ int c; switch(k){
  case 0: P=(P&~1)|(m>>7); m<<=1; break; case 1: c=P&1; P=(P&~1)|(m>>7); m=(m<<1)|c; break;
  case 2: P=(P&~1)|(m&1); m>>=1; break; case 3: c=P&1; P=(P&~1)|(m&1); m=(m>>1)|(c<<7); break;
  case 6: m--; break; case 7: m++; break; } NZ(m); return m; }
static void step1(void);
void step(void){ wp_pend=-1; int b=bank; step1(); if(wp_pend>=0){ wp_pc=curpc; wp_bank=b; int k=(b<<16)|curpc,i; for(i=0;i<16&&wp_list[i]&&wp_list[i]!=k;i++); if(i<16) wp_list[i]=k; wp_n++; } }
static void step1(void){
  u16 pc0=PC; curpc=PC;
  if(bank==2){ if(PC==watch_pc && wfirst){ wfirst=0; int r=(timer_val<<timer_shift)-(int)(cyc-timer_start); if(r<watch_min) watch_min=r; }
    for(int i=0;i<2;i++){ if(PC==wcode[2*i]) wt[i]=cyc; if(PC==wcode[2*i+1]&&wt[i]){ int d=cyc-wt[i]; if(d>wmax[i]) wmax[i]=d; wt[i]=0; } } }
  if((PC&0xFFF)<0x200) warn_exec++;
  u8 op=rd(PC++); u16 a=0; u8 m; int t;
#define IMM a=PC++
#define ZP a=rd(PC++)
#define ABS a=rd(PC)|(rd(PC+1)<<8),PC+=2
  switch(op){
   case 0x10: t=!(P&0x80); goto br; case 0x30: t=P&0x80; goto br; case 0x50: t=!(P&0x40); goto br; case 0x70: t=P&0x40; goto br;
   case 0x90: t=!(P&1); goto br; case 0xB0: t=P&1; goto br; case 0xD0: t=!(P&2); goto br; case 0xF0: t=P&2;
   br: { int8_t o=rd(PC++); cyc+=2; if(t){ u16 n=PC+o; cyc+=1+((n^PC)>>8?1:0); PC=n; } return; }
   case 0x4C: ABS; PC=a; cyc+=3; return; case 0x6C: ABS; PC=rd(a)|(rd(a+1)<<8); cyc+=5; return;
   case 0x20: ABS; PC--; push(PC>>8); push(PC); PC=a; cyc+=6; return;
   case 0x60: PC=pop(); PC|=pop()<<8; PC++; cyc+=6; return;
   case 0x48: push(A); cyc+=3; return; case 0x68: A=pop(); NZ(A); cyc+=4; return;
   case 0x18: P&=~1; break; case 0x38: P|=1; break; case 0x78: P|=4; break; case 0xD8: P&=~8; break; case 0xEA: break;
   case 0xAA: X=A; NZ(X); break; case 0xA8: Y=A; NZ(Y); break; case 0x8A: A=X; NZ(A); break; case 0x98: A=Y; NZ(A); break;
   case 0x9A: S=X; break; case 0xBA: X=S; NZ(X); break;
   case 0xE8: X++; NZ(X); break; case 0xC8: Y++; NZ(Y); break; case 0xCA: X--; NZ(X); break; case 0x88: Y--; NZ(Y); break;
   case 0x0A: case 0x2A: case 0x4A: case 0x6A: A=rmw(op>>5,A); break;
   default: {
    int c=op&3, k=op>>5, md=(op>>2)&7, st=(k==4), cy=2, cross=0; u16 b;
    if(c==1) switch(md){ case 0: b=rd(PC++)+X; a=rd(b&255)|(rd((b+1)&255)<<8); cy=6; break; case 1: ZP; cy=3; break; case 2: IMM; break;
      case 3: ABS; cy=4; break; case 4: b=rd(PC++); b=rd(b)|(rd((b+1)&255)<<8); a=b+Y; cross=(a^b)>>8; cy=5; goto cr;
      case 5: ZP; a=(a+X)&255; cy=4; break; case 6: ABS; b=a; a+=Y; cross=(a^b)>>8; cy=4; goto cr; case 7: ABS; b=a; a+=X; cross=(a^b)>>8; cy=4;
      cr: if(st||cross) rd((b&0xFF00)|(a&0xFF)); if(st) cy++; else if(cross) cy++; }
    else { int yi=(c==2&&(k==4||k==5)); switch(md){ case 0: IMM; break; case 1: ZP; cy=3; break; case 3: ABS; cy=4; break;
      case 5: ZP; a=(a+(yi?Y:X))&255; cy=4; break; case 7: ABS; b=a; a+=(yi?Y:X); cy=4; cross=(a^b)>>8; if(cross||(k!=4&&k!=5)) rd((b&0xFF00)|(a&0xFF)); if(cross) cy++; break;
      default: bad_op=op|(pc0<<8); return; }
      if(c==2&&k!=4&&k!=5){ cy+=2; if(md==7) cy=7; cyc+=cy; m=rd(a); wr(a,rmw(k,m)); return; } }
    cyc+=cy;
    if(st){ wr(a, c==1?A:c==2?X:Y); return; }
    m=rd(a);
    if(c==1) switch(k){ case 0: A|=m; NZ(A); break; case 1: A&=m; NZ(A); break; case 2: A^=m; NZ(A); break; case 3: adc(m); break;
      case 5: A=m; NZ(A); break; case 6: cmp(A,m); break; case 7: adc(~m); break; }
    else if(c==2) { X=m; NZ(X); }
    else if(c==0) switch(k){ case 1: P=(P&0x3D)|(m&0xC0)|((A&m)?0:2); break; case 5: Y=m; NZ(Y); break; case 6: cmp(Y,m); break; case 7: cmp(X,m); break; default: bad_op=op|(pc0<<8); }
    else bad_op=op|(pc0<<8);
    return; } }
  cyc+=2;
}
void reset(void){ for(int i=0;i<256;i++) slack[i]=1<<20; cyc=tiacl=0; line=0; bank=1; memset(sc,0xA7,256); memset(ram,0x5C,128); memset(tia,0,64); S=0xFF; P=4; min_sp=255; bad_op=0; warn_exec=0; PC=rd(0xFFFC)|(rd(0xFFFD)<<8); }
/* run to the next VSYNC; returns scanlines of the frame just finished */
int run_frame(void){ frame_done=0; vis_first=-1; i64 lim=cyc+76*2000; while(!frame_done && cyc<lim && !bad_op) step(); return frame_done?lines_last:-1; }
u16 getpc(void){ return PC; }
