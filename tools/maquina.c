/* Un MSX1 con el cartucho puesto: Z80 por ciclos, TMS9918, PSG, teclado y mando, con la BIOS de un ordenador de verdad (32 KB, no se
   distribuyen). Ranura 0, la BIOS; ranura 1, el cartucho de 32 KB en 0x4000-0xBFFF; ranura 3, 64 KB de RAM; en la 2 no hay nada.
   Se puede parar antes de ejecutar una direccion (para). Lo usa tools/maquina.py con ctypes. */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
typedef uint8_t u8; typedef uint16_t u16; typedef uint32_t u32; typedef int64_t i64;
#define EXP __declspec(dllexport)
#define CICLOS_LINEA 228
#define LINEAS 262
EXP u8 bios[0x8000], ram[65536], vram[16384], vr[8], psg[16], teclas[16], cartucho[0x8000];
EXP i64 reloj, cuadro;
EXP u32 sonido[1 << 20], sonido_t[1 << 20]; EXP int n_sonido;
EXP u8 para[65536], visto[65536], leido_de[65536]; EXP int parado, veces;   /* donde parar, y donde ha parado; lo ejecutado y lo leido */
EXP u8 palanca = 0x3F;                               /* el mando 1: bits 0 a 3, direcciones; 4 y 5, botones; a 0, apretado */
EXP int azar = -1;                                   /* si no es -1, lo que lee ld a,r */
EXP struct { u16 pc, sp, ix, iy; u8 a, f, b, c, d, e, h, l; u8 a2, f2, b2, c2, d2, e2, h2, l2; u8 iff, im, halt, r; } z;
static u8 a8, psgr, med, hay_med, vf, fila, leido; static u16 vdir;
static int desconocida, salta;

static u8 rd(u16 d) { leido_de[d] = 1; int s = a8 >> (d >> 14) * 2 & 3; return s == 3 ? ram[d] : s == 0 && d < 0x8000 ? bios[d] : s == 1 && d >= 0x4000 && d < 0xC000 ? cartucho[d - 0x4000] : 0xFF; }
EXP int copiado;                                     /* 1: el cartucho copiado en RAM, donde si se puede escribir */
static void wr(u16 d, u8 v) { int s = a8 >> (d >> 14) * 2 & 3; if (s == 3) ram[d] = v; else if (copiado && s == 1 && d >= 0x4000 && d < 0xC000) cartucho[d - 0x4000] = v; }
static u16 rd16(u16 d) { return rd(d) | rd(d + 1) << 8; }
static void wr16(u16 d, u16 v) { wr(d, v); wr(d + 1, v >> 8); }
static void sale(u8 p, u8 v) {
    switch (p) {
    case 0x98: hay_med = 0; vram[vdir & 0x3FFF] = v; leido = v; vdir++; break;
    case 0x99: if (!hay_med) { med = v; hay_med = 1; break; } hay_med = 0;
               if (v & 0x80) vr[v & 7] = med; else { vdir = (v & 63) << 8 | med; if (!(v & 0x40)) { leido = vram[vdir & 0x3FFF]; vdir++; } } break;
    case 0xA0: psgr = v & 15; break;
    case 0xA1: psg[psgr] = v; if (psgr < 14 && n_sonido < (1 << 20)) { sonido_t[n_sonido] = (u32)reloj; sonido[n_sonido++] = psgr << 8 | v; } break;
    case 0xA8: a8 = v; break;
    case 0xAA: fila = v; break;
    case 0xAB: if (!(v & 0x80)) { int b = v >> 1 & 7; fila = v & 1 ? fila | 1 << b : fila & ~(1 << b); } break;
    }
}
static u8 entra(u8 p) {
    u8 v;
    switch (p) {
    case 0x98: hay_med = 0; v = leido; leido = vram[vdir & 0x3FFF]; vdir++; return v;
    case 0x99: hay_med = 0; v = vf; vf = 0; return v;
    case 0xA2: return psgr == 14 ? 0x40 | (psg[15] & 0x40 ? 0x3F : palanca) : psg[psgr];
    case 0xA8: return a8;
    case 0xA9: return teclas[fila & 15];
    case 0xAA: return fila;
    }
    return 0xFF;
}

/* ---------------------------------------------------------------- Z80 */
#define SF 128
#define ZF 64
#define YF 32
#define HF 16
#define XF 8
#define PF 4
#define NF 2
#define CF 1
static u8 szp[256], sz[256];
#define BC (z.b << 8 | z.c)
#define DE (z.d << 8 | z.e)
#define HL (z.h << 8 | z.l)
static void sBC(u16 v) { z.b = v >> 8; z.c = v; }
static void sDE(u16 v) { z.d = v >> 8; z.e = v; }
static void sHL(u16 v) { z.h = v >> 8; z.l = v; }
static u8 sig(void) { return rd(z.pc++); }
static u16 sig16(void) { u16 v = rd16(z.pc); z.pc += 2; return v; }
static void push(u16 v) { z.sp -= 2; wr16(z.sp, v); }
static u16 pop(void) { u16 v = rd16(z.sp); z.sp += 2; return v; }
static void add8(u8 v, int c) { int r = z.a + v + c; z.f = sz[r & 255] | (r >> 8 & 1) | ((z.a ^ v ^ r) & HF) | (((z.a ^ ~v) & (z.a ^ r) & 0x80) >> 5); z.a = r; }
static u8 sub8(u8 v, int c) { int r = z.a - v - c; z.f = sz[r & 255] | NF | (r >> 8 & 1) | ((z.a ^ v ^ r) & HF) | (((z.a ^ v) & (z.a ^ r) & 0x80) >> 5); return r; }
static u8 inc8(u8 v) { v++; z.f = (z.f & CF) | sz[v] | (v == 0x80 ? PF : 0) | ((v & 15) ? 0 : HF); return v; }
static u8 dec8(u8 v) { v--; z.f = (z.f & CF) | NF | sz[v] | (v == 0x7F ? PF : 0) | ((v & 15) == 15 ? HF : 0); return v; }
static u16 add16(u16 a, u16 b) { u32 r = a + b; z.f = (z.f & (SF | ZF | PF)) | (r >> 16 & 1) | ((a ^ b ^ r) >> 8 & HF) | (r >> 8 & (XF | YF)); return r; }
static void adc16(u16 b) { u32 a = HL, r = a + b + (z.f & 1); z.f = (r >> 16 & 1) | ((a ^ b ^ r) >> 8 & HF) | (r >> 8 & (SF | XF | YF)) | ((r & 0xFFFF) ? 0 : ZF) | (((a ^ ~b) & (a ^ r) & 0x8000) >> 13); sHL(r); }
static void sbc16(u16 b) { u32 a = HL, r = a - b - (z.f & 1); z.f = NF | (r >> 16 & 1) | ((a ^ b ^ r) >> 8 & HF) | (r >> 8 & (SF | XF | YF)) | ((r & 0xFFFF) ? 0 : ZF) | (((a ^ b) & (a ^ r) & 0x8000) >> 13); sHL(r); }
static void alu(int o, u8 v) {
    switch (o) {
    case 0: add8(v, 0); break; case 1: add8(v, z.f & 1); break; case 2: z.a = sub8(v, 0); break; case 3: z.a = sub8(v, z.f & 1); break;
    case 4: z.a &= v; z.f = szp[z.a] | HF; break; case 5: z.a ^= v; z.f = szp[z.a]; break; case 6: z.a |= v; z.f = szp[z.a]; break;
    case 7: sub8(v, 0); z.f = (z.f & ~(XF | YF)) | (v & (XF | YF)); }
}
static u8 rota(int o, u8 v) {
    u8 c, r;
    switch (o) {
    case 0: c = v >> 7; r = v << 1 | c; break; case 1: c = v & 1; r = v >> 1 | c << 7; break;
    case 2: c = v >> 7; r = v << 1 | (z.f & 1); break; case 3: c = v & 1; r = v >> 1 | (z.f & 1) << 7; break;
    case 4: c = v >> 7; r = v << 1; break; case 5: c = v & 1; r = v >> 1 | (v & 0x80); break;
    case 6: c = v >> 7; r = v << 1 | 1; break; default: c = v & 1; r = v >> 1; }
    z.f = szp[r] | c; return r;
}
static int cond(int n) { static const u8 m[4] = {ZF, CF, PF, SF}; int s = (z.f & m[n >> 1]) != 0; return n & 1 ? s : !s; }
static u8 *reg8(int n) { switch (n) { case 0: return &z.b; case 1: return &z.c; case 2: return &z.d; case 3: return &z.e; case 4: return &z.h; case 5: return &z.l; case 7: return &z.a; } return 0; }
static u16 rp(int n, u16 *ii) { return n == 0 ? BC : n == 1 ? DE : n == 2 ? (ii ? *ii : HL) : z.sp; }
static void srp(int n, u16 *ii, u16 v) { if (n == 0) sBC(v); else if (n == 1) sDE(v); else if (n == 2) { if (ii) *ii = v; else sHL(v); } else z.sp = v; }

static int ed(void) {
    u8 op = sig(); int x = op >> 6, y = op >> 3 & 7, zz = op & 7, p = y >> 1, q = y & 1; u16 a; u8 v;
    if (x == 1) switch (zz) {
        case 0: v = entra(z.c); if (y != 6) *reg8(y) = v; z.f = (z.f & CF) | szp[v]; return 12;
        case 1: sale(z.c, y == 6 ? 0 : *reg8(y)); return 12;
        case 2: if (q) adc16(rp(p, 0)); else sbc16(rp(p, 0)); return 15;
        case 3: a = sig16(); if (q) srp(p, 0, rd16(a)); else wr16(a, rp(p, 0)); return 20;
        case 4: v = z.a; z.a = 0; z.a = sub8(v, 0); return 8;
        case 5: z.pc = pop(); return 14;
        case 6: z.im = y > 2 ? y - 1 : y > 1 ? 1 : 0; if (op == 0x5E) z.im = 2; if (op == 0x56) z.im = 1; return 8;
        case 7: switch (y) {
            case 0: case 1: return 9;
            case 2: z.a = 0; z.f = (z.f & CF) | sz[0]; return 9; case 3: z.a = azar < 0 ? z.r : azar; z.f = (z.f & CF) | sz[z.a] | (z.iff ? PF : 0); return 9;
            case 4: v = rd(HL); wr(HL, z.a << 4 | v >> 4); z.a = (z.a & 0xF0) | (v & 15); z.f = (z.f & CF) | szp[z.a]; return 18;
            case 5: v = rd(HL); wr(HL, v << 4 | (z.a & 15)); z.a = (z.a & 0xF0) | v >> 4; z.f = (z.f & CF) | szp[z.a]; return 18; } return 8; }
    if (x == 2 && y >= 4 && zz < 4) {
        int d = y & 1 ? -1 : 1, rep = y >= 6, r = 0;
        switch (zz) {
        case 0: v = rd(HL); wr(DE, v); sHL(HL + d); sDE(DE + d); sBC(BC - 1); z.f = (z.f & (SF | ZF | CF)) | (BC ? PF : 0); r = BC != 0; break;
        case 1: v = rd(HL); { u8 c = z.f & CF, k = z.a - v; sHL(HL + d); sBC(BC - 1); z.f = c | NF | (sz[k] & (SF | ZF)) | ((z.a ^ v ^ k) & HF) | (BC ? PF : 0); r = BC && k; } break;
        case 2: v = entra(z.c); wr(HL, v); sHL(HL + d); z.b--; z.f = sz[z.b] | NF; r = z.b != 0; break;
        case 3: v = rd(HL); z.b--; sale(z.c, v); sHL(HL + d); z.f = sz[z.b] | NF; r = z.b != 0; break; }
        if (rep && r) { z.pc -= 2; return 21; } return 16;
    }
    desconocida = 0xED00 | op; return 8;
}
static int cb(u16 *ii) {
    u16 a = HL; int t = 8; if (ii) { a = *ii + (int8_t)sig(); t = 23; }
    u8 op = sig(); int x = op >> 6, y = op >> 3 & 7, n = op & 7; int m = ii || n == 6; u8 v = m ? rd(a) : *reg8(n);
    if (m && !ii) t = 15;
    if (x == 1) { u8 k = v & 1 << y; z.f = (z.f & CF) | HF | (k ? k & SF : ZF | PF) | (v & (XF | YF)); return ii ? 20 : m ? 12 : 8; }
    v = x == 0 ? rota(y, v) : x == 2 ? v & ~(1 << y) : v | 1 << y;
    if (m) wr(a, v); if (!ii || n != 6) if (n != 6) *reg8(n) = v;
    return t;
}
static int una(u16 *ii) {
    u8 op = sig(); int x = op >> 6, y = op >> 3 & 7, n = op & 7, p = y >> 1, q = y & 1, t; u16 a, w; u8 v;
#define M1() (z.r = (z.r & 0x80) | (z.r + 1 & 0x7F), 1)
#define M() (ii ? (u16)(*ii + (int8_t)sig()) : (u16)HL)
#define TI (ii ? 12 : 0)
    if (op == 0xCB) return ii ? cb(ii) : M1() + cb(ii); if (op == 0xED) return M1() + ed();
    if (op == 0xDD) return M1() + 4 + una(&z.ix); if (op == 0xFD) return M1() + 4 + una(&z.iy);
#define IH ((u8 *)ii + 1)
#define IL ((u8 *)ii)
#define RG(k) (ii && (k) == 4 ? IH : ii && (k) == 5 ? IL : reg8(k))
    if (x == 1) {
        if (op == 0x76) { z.halt = 1; z.pc--; return 4; }
        if (n == 6) { a = M(); *reg8(y) = rd(a); return 7 + (ii ? 8 : 0); }
        if (y == 6) { a = M(); wr(a, *reg8(n)); return 7 + (ii ? 8 : 0); }
        *RG(y) = *RG(n); return 4;
    }
    if (x == 2) { if (n == 6) { alu(y, rd(M())); return 7 + (ii ? 8 : 0); } alu(y, *RG(n)); return 4; }
    if (x == 0) switch (n) {
        case 0: if (y == 0) return 4;
                if (y == 1) { v = z.a; z.a = z.a2; z.a2 = v; v = z.f; z.f = z.f2; z.f2 = v; return 4; }
                v = sig(); if (y == 2) { if (--z.b) { z.pc += (int8_t)v; return 13; } return 8; }
                if (y == 3 || cond(y - 4)) { z.pc += (int8_t)v; return 12; } return 7;
        case 1: if (!q) { srp(p, ii, sig16()); return 10; } if (ii) *ii = add16(*ii, rp(p, ii)); else sHL(add16(HL, rp(p, 0))); return 11;
        case 2: switch (y) {
            case 0: wr(BC, z.a); return 7; case 1: z.a = rd(BC); return 7; case 2: wr(DE, z.a); return 7; case 3: z.a = rd(DE); return 7;
            case 4: a = sig16(); wr16(a, rp(2, ii)); return 16; case 5: a = sig16(); srp(2, ii, rd16(a)); return 16;
            case 6: a = sig16(); wr(a, z.a); return 13; default: a = sig16(); z.a = rd(a); return 13; }
        case 3: srp(p, ii, rp(p, ii) + (q ? -1 : 1)); return 6;
        case 4: if (y == 6) { a = M(); wr(a, inc8(rd(a))); return 11 + (ii ? 8 : 0); } *RG(y) = inc8(*RG(y)); return 4;
        case 5: if (y == 6) { a = M(); wr(a, dec8(rd(a))); return 11 + (ii ? 8 : 0); } *RG(y) = dec8(*RG(y)); return 4;
        case 6: if (y == 6) { a = M(); v = sig(); wr(a, v); return 10 + (ii ? 5 : 0); } *RG(y) = sig(); return 7;
        case 7: switch (y) {
            case 0: case 1: case 2: case 3: { u8 k = z.f & (SF | ZF | PF); z.a = rota(y, z.a); z.f = k | (z.f & CF) | (z.a & (XF | YF)); return 4; }
            case 4: { int c = z.f & CF, d = 0; if ((z.a & 15) > 9 || (z.f & HF)) d = 6; if (z.a > 0x99 || c) { d |= 0x60; c = 1; }
                      u8 antes = z.a; if (z.f & NF) z.a -= d; else z.a += d; z.f = (z.f & NF) | szp[z.a] | c | ((antes ^ z.a) & HF); return 4; }
            case 5: z.a = ~z.a; z.f |= HF | NF; return 4;
            case 6: z.f = (z.f & (SF | ZF | PF)) | CF; return 4; default: z.f = (z.f & (SF | ZF | PF)) | (z.f & CF ? HF : CF); return 4; } }
    switch (n) {
    case 0: if (cond(y)) { z.pc = pop(); return 11; } return 5;
    case 1: if (!q) { w = pop(); if (p == 3) { z.a = w >> 8; z.f = w; } else srp(p, ii, w); return 10; }
            if (p == 0) { z.pc = pop(); return 10; }
            if (p == 1) { u8 k[6] = {z.b, z.c, z.d, z.e, z.h, z.l}; z.b = z.b2; z.c = z.c2; z.d = z.d2; z.e = z.e2; z.h = z.h2; z.l = z.l2;
                          z.b2 = k[0]; z.c2 = k[1]; z.d2 = k[2]; z.e2 = k[3]; z.h2 = k[4]; z.l2 = k[5]; return 4; }
            if (p == 2) { z.pc = rp(2, ii); return 4; } z.sp = rp(2, ii); return 6;
    case 2: a = sig16(); if (cond(y)) z.pc = a; return 10;
    case 3: switch (y) {
        case 0: z.pc = sig16(); return 10; case 2: sale(sig(), z.a); return 11; case 3: z.a = entra(sig()); return 11;
        case 4: w = rd16(z.sp); wr16(z.sp, rp(2, ii)); srp(2, ii, w); return 19;
        case 5: w = DE; sDE(HL); sHL(w); return 4; case 6: z.iff = 0; return 4; default: z.iff = 2; return 4; }
    case 4: a = sig16(); if (cond(y)) { push(z.pc); z.pc = a; return 17; } return 10;
    case 5: if (!q) { if (p == 3) push(z.a << 8 | z.f); else push(rp(p, ii)); return 11; } a = sig16(); push(z.pc); z.pc = a; return 17;
    case 6: alu(y, sig()); return 7;
    default: push(z.pc); z.pc = y * 8; return 11; }
}

/* ---------------------------------------------------------------- la maquina */
EXP void prepara(void) {
    int i, j; for (i = 0; i < 256; i++) { int p = 0; for (j = 0; j < 8; j++) p ^= i >> j & 1; sz[i] = (i & (SF | XF | YF)) | (i ? 0 : ZF); szp[i] = sz[i] | (p ? 0 : PF); }
    memset(&z, 0, sizeof z); memset(ram, 0, sizeof ram); memset(vram, 0, sizeof vram); memset(vr, 0, sizeof vr); memset(teclas, 255, sizeof teclas);
    memset(visto, 0, sizeof visto); memset(leido_de, 0, sizeof leido_de); memset(psg, 0, sizeof psg);
    reloj = cuadro = 0; n_sonido = 0; vf = hay_med = a8 = fila = 0; memset(para, 0, sizeof para); desconocida = -1; salta = 0;
}
/* todo lo que cambia mientras corre, para volver a un punto: a la memoria de quien llama (sentido 1) o de ella (0) */
EXP int estado(u8 *o, int sentido) {
    struct { void *p; int n; } q[] = {{ram, sizeof ram}, {vram, sizeof vram}, {vr, sizeof vr}, {psg, sizeof psg}, {teclas, sizeof teclas}, 
        {&reloj, sizeof reloj}, {&cuadro, sizeof cuadro}, {&n_sonido, sizeof n_sonido}, {&z, sizeof z}, {&palanca, 1}, {&a8, 1}, {&psgr, 1}, {&med, 1}, {&hay_med, 1}, {&vf, 1},
        {&fila, 1}, {&leido, 1}, {&vdir, sizeof vdir}, {&salta, sizeof salta}};
    int i, t = 0; for (i = 0; i < (int)(sizeof q / sizeof *q); t += q[i++].n) if (o) { if (sentido) memcpy(o + t, q[i].p, q[i].n); else memcpy(q[i].p, o + t, q[i].n); }
    return t;
}
/* lo mismo sin la VRAM y con los 8 KB de RAM que usa el juego: para buscar */
EXP int estado_corto(u8 *o, int sentido) {
    struct { void *p; int n; } q[] = {{ram + 0xE000, 0x2000}, {vr, sizeof vr}, {psg, sizeof psg}, {teclas, sizeof teclas},
        {&reloj, sizeof reloj}, {&cuadro, sizeof cuadro}, {&n_sonido, sizeof n_sonido}, {&z, sizeof z}, {&palanca, 1}, {&a8, 1}, {&psgr, 1}, {&med, 1}, {&hay_med, 1}, {&vf, 1},
        {&fila, 1}, {&leido, 1}, {&vdir, sizeof vdir}, {&salta, sizeof salta}};
    int i, t = 0; for (i = 0; i < (int)(sizeof q / sizeof *q); t += q[i++].n) if (o) { if (sentido) memcpy(o + t, q[i].p, q[i].n); else memcpy(q[i].p, o + t, q[i].n); }
    return t;
}
/* corre n cuadros, o hasta que toque ejecutar una direccion de para[]; devuelve los cuadros hechos */
EXP int corre(int n) {
    i64 fin = cuadro + n; int hechos = 0; parado = -1;
    while (cuadro < fin) {
        int t, ei = z.iff;
        if (para[z.pc] && !salta && !(para[z.pc] == 2 && --veces > 0)) { parado = z.pc; salta = 1; return hechos; }
        salta = 0; visto[z.pc] = 1;
        if (z.halt && !((vf & 0x80) && (vr[1] & 0x20))) {                  /* parado: las vueltas de cuatro ciclos que faltan, de golpe */
            i64 k = ((cuadro + 1) * (i64)(CICLOS_LINEA * LINEAS) - reloj - 1) / 5; if (k > 0) { reloj += 5 * k; z.r = (z.r & 0x80) | ((z.r + k) & 0x7F); } }
        z.r = (z.r & 0x80) | (z.r + 1 & 0x7F);
        t = una(0) + 1; reloj += t;
        if (ei == 0 && z.iff == 2) { z.iff = 1; goto linea; }              /* la que sigue a un ei no se interrumpe */
        if (z.iff) z.iff = 2;
        if (z.iff == 2 && (vf & 0x80) && (vr[1] & 0x20)) { z.iff = 0; if (z.halt) { z.halt = 0; z.pc++; } push(z.pc); z.pc = 0x38; reloj += 13; }
linea:
        if (reloj / (CICLOS_LINEA * LINEAS) != cuadro) { cuadro++; hechos++; vf |= 0x80; }
    }
    return hechos;
}
/* la pantalla entera, 256 x 192 indices de color, como la pinta el TMS9918 en SCREEN 0, 1 y 2; cuatro sprites por linea */
EXP void pantalla_de(u8 *o, const u8 *V, const u8 *R, int sprites) {
    int y, x, i, fondo = R[7] & 15, nom = (R[2] & 15) * 0x400;
    memset(o, fondo, 256 * 192); if (!(R[1] & 0x40)) return;
    for (y = 0; y < 192; y++) for (x = 0; x < 256; x++) {
        int c, p, col;
        if (R[1] & 0x10) { if (x < 8 || x >= 248) continue; c = V[nom + y / 8 * 40 + (x - 8) / 6]; p = V[(R[4] & 7) * 0x800 + c * 8 + (y & 7)] >> (7 - (x - 8) % 6) & 1; col = p ? R[7] >> 4 : fondo; }
        else { c = V[nom + y / 8 * 32 + x / 8];
            if (R[0] & 2) { int q = y / 64 << 8 | c; p = V[((R[4] & 4) << 11) + (q & ((R[4] & 3) << 8 | 255)) * 8 + (y & 7)]; col = V[((R[3] & 0x80) << 6) + (q & ((R[3] & 0x7F) << 3 | 7)) * 8 + (y & 7)]; }
            else { p = V[(R[4] & 7) * 0x800 + c * 8 + (y & 7)]; col = V[R[3] * 0x40 + (c >> 3) & 0x3FFF]; }
            col = p >> (7 - (x & 7)) & 1 ? col >> 4 : col & 15; }
        o[y * 256 + x] = col ? col : fondo;
    }
    if (!sprites || (R[1] & 0x10)) return;
    int at = (R[5] & 0x7F) * 0x80, pt = (R[6] & 7) * 0x800, lado = R[1] & 2 ? 16 : 8, amp = R[1] & 1;
    for (y = 0; y < 192; y++) { u8 puesto[256]; int n = 0; memset(puesto, 0, 256);
        for (i = 0; i < 32; i++) { const u8 *s = V + at + 4 * i; if (s[0] == 208) break;
            int f = (y - s[0] - 1) & 255; if (amp) f >>= 1; if (f >= lado) continue; if (n++ == 4) break;
            int px = s[1] - (s[3] & 0x80 ? 32 : 0), d = lado == 16 ? s[2] & 0xFC : s[2];
            for (x = 0; x < lado << amp; x++) { int k = x >> amp, q = px + x; if (q < 0 || q > 255 || puesto[q]) continue;
                if (V[pt + 8 * d + (k >> 3) * 16 + f & 0x3FFF] >> (7 - (k & 7)) & 1) { if (s[3] & 15) { puesto[q] = 1; o[y * 256 + q] = s[3] & 15; } } } } }
}
EXP void pantalla(u8 *o, int sprites) { pantalla_de(o, vram, vr, sprites); }
