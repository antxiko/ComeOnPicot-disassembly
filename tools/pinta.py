#!/usr/bin/env python3
"""Las pantallas de Come On! Picot dibujadas desde la ROM: transcribe las rutinas que llenan la VRAM. Aqui no se ejecuta el juego."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402

REGS = bytes([2, 0xE2, 6, 0xFF, 3, 0x36, 7, 1])                         # SCREEN 2, sprites de 16 x 16, borde negro
CAJAS = [0x2D, 0x2E, 0xC4, 0xC0, 0xC8, 0xCC]                            # 0xA82A


# ------------------------------------------------------------------ la VRAM
class Vram(bytearray):
    def __init__(self):
        super().__init__(0x4000)
        self[0x2000:0x3800] = b"\x01" * 0x1800                          # lo que deja 0x409B
        self[0x1800:0x1B00] = bytes(range(256)) * 3

    def copia(self, d, x):
        self[d:d + len(x)] = x

    def bloque(self, ch, dc):
        """0xA3CC: cuatro caracteres desde ch, en los tres tercios."""
        for t in (0, 0x800, 0x1000):
            for i, (d, c) in enumerate(dc):
                self.copia(t + 8 * (ch + i), d)
                self.copia(0x2000 + t + 8 * (ch + i), c)

    def celda(self, x, y, ch):
        """0x99A4: un bloque de 2 x 2 caracteres en la celda x, y del campo."""
        n = 0x1841 + 64 * y + 2 * x
        self[n], self[n + 1], self[n + 32], self[n + 33] = ch, ch + 1, ch + 2, ch + 3

    def dibujo(self, a, col, fila):
        """0x97AC: 16 x 16 puntos en ese sitio de la pantalla: 32 bytes de dibujo y 32 de color."""
        d = fila * 256 + col * 8
        for i, q in enumerate((0, 0x100, 0x2000, 0x2100)):
            self.copia(d + q, F.trozo(a + 16 * i, 16))

    def letra(self, ch, col, fila, color):
        """0x9916."""
        d = fila * 256 + col * 8
        self.copia(d, F.letra(ch if isinstance(ch, int) else ord(ch)))
        self.copia(0x2000 + d, bytes([color]) * 8)

    def texto(self, t, col, fila, color):
        for i, ch in enumerate(t):
            self.letra(ch, col + i, fila, color)

    def numero(self, n, cifras, col, fila, color):
        self.texto("%0*d" % (cifras, n), col, fila, color)


def portada():
    """0x5401: las letras grandes son caracteres de 0x82 a 0x8A."""
    v = Vram()
    for a, fila, n, colores in ((0x5221, 0, 5, 0x538D), (0x52AD, 7, 8, 0x53A9)):
        for f in range(n):
            for c in range(28):
                v.letra(F.B(a + 28 * f + c), c + 2, fila + f, F.B(colores + c))
    for a, col, fila in ((0x53C5, 5, 16), (0x53D7, 7, 18), (0x53E3, 7, 19), (0x53F5, 15, 21)):
        v.texto(F.texto(a), col, fila, 0xF1)
    return v


def marcador(v, vidas=2, fuerza=0x20, p_fuerza=0x60, puntos=0, piso=None, col=None, cosa=None):
    """0x5190, 0x5693, 0x56B3 y 0x56E9."""
    v.texto(F.texto(0x514C), 1, 0, 0xF1)
    for i, a in enumerate((0x705E, 0x709E, 0x70DE, 0x711E)):
        v.dibujo(a, 1 + 2 * i, 1)
    v.texto(F.texto(0x5155), 2, 3, 0x81)
    for a, col_, fila, c in ((0x515C, 10, 0, 0xF1), (0x5165, 18, 0, 0x21), (0x516E, 18, 1, 0x21), (0x5174, 18, 2, 0x71), (0x5182, 18, 3, 0xB1)):
        v.texto(F.texto(a), col_, fila, c)
    v.numero(vidas, 1, 23, 0, 0xF1)
    for fila, e in ((0, fuerza & 0x3F), (1, p_fuerza >> 2 & 0x3F)):       # 0x9304: cuatro casillas de 16
        for i in range(4):
            v.letra(0x81 if e > 0 else 0x20, 0x1B + i, fila, F.B(0x9300 + i))
            e -= 16 if e > 0 else 0
    if puntos:
        v.numero(puntos, 5, 24, 2, 0x71)
    if piso is not None:
        v.numero(piso, 2, 0x1A, 3, 0xB1)
    if col is not None:
        v.numero(col, 2, 0x1D, 3, 0xB1)
    if cosa is not None:
        v.dibujo(F.BLOQUE[0x31 + min(cosa, 8)], 10, 1)


FONDO = {True: 0x10, False: 0xC0}                                       # el color del ladrillo de detras: sala JX o de un piso


def bloques_de_sala(v, s, base=0xC0):
    """0xA2B5 y 0xA333: los bloques de la sala s, desde el caracter base."""
    v.bloque(base + 4, F.bloque(F.BLOQUE[0x20 if s.piso is not None else 0x21]))
    v.bloque(base + 8, F.bloque(F.BLOQUE[s.segunda & 0x7F]))
    v.bloque(base + 12, F.bloque(F.BLOQUE[s.tercera & 0x7F]))
    fondo = F.bloque(0x87CC)
    v.bloque(base + 16, fondo)
    v.bloque(base, [(d, bytes([FONDO[s.piso is None]]) * 8) for d, _ in fondo])
    v.bloque(base + 0x18, F.bloque(0x876B))
    v.bloque(base + 0x1C, F.bloque(0x874A))


def reja(s, abierta=False):
    """0xA899: las celdas de la reja en las JX 10 y 11, y lo que se pinta."""
    if s.piso is not None or s.col < 10:
        return []
    ch = 0xD8 if abierta else 0xDC
    return [(F.B(0xA895 + 2 * (s.col - 10) + i) & 15, F.B(0xA895 + 2 * (s.col - 10) + i) >> 4, ch) for i in range(2)]


def sala(s, visitada=False, abierta=False, caja="cerrada"):
    """La sala s como queda en pantalla, sin sprites. caja: "cerrada", "abierta" (se ve la cosa) o "vacia"."""
    v = Vram()
    bloques_de_sala(v, s)
    for y in range(1, 11):
        v.celda(15, y, 0x68)                                            # de la calle, que ahi no se vuelve a pintar
        for x in range(15):
            if y in (1, 10):
                ch = 0xD0 if s.valor(x, y) else 0xC0
            else:
                c = s.celdas[y][x]
                ch = 0xC0 + 4 * c if s.valor(x, y, visitada) else 0xC0
            v.celda(x, y, ch)
    for x, y, ch in reja(s, abierta):
        v.celda(x, y, ch)
    if s.piso is not None and s.caja and caja != "vacia":
        k = s.caja
        x, y = s.sitio
        if caja == "abierta" or k == 14:
            v.bloque(0xB8, F.bloque(F.BLOQUE[0x31 + min(s.cosa, 8)]))
            v.celda(x, y, 0xB8)
        elif k != 15:
            q = CAJAS[(k - 1) % 6]
            if q < 0xC0:
                v.bloque(0xB8, F.bloque(F.BLOQUE[q]))
                q = 0xB8
            v.celda(x, y, q)
    for f in (0, 1, 2, 3):                                              # el marcador va aparte
        for c in range(32):
            v[0x1800 + 32 * f + c] = 32 * f + c
    return v


def calle():
    """0x98C8: la calle de fuera, la sala JX numero 1."""
    v = Vram()
    # 0x9FA9: seis bloques fijos desde el caracter 0xC0
    v.bloque(0xC0, [(bytes(8), bytes(8))] * 4)                          # 0xE12A: RAM a cero
    for i in range(1, 6):
        v.bloque(0xC0 + 4 * i, F.bloque(F.W(0x9F9D + 2 * i)))
    v.bloque(0xFC, F.bloque(0x874A))
    v.bloque(0xF8, F.bloque(0x876B))
    for y in range(1, 11):
        for x in range(16):                                             # la decimosexta, 0x68, tapa los bordes de la pantalla
            v.celda(x, y, F.B(0x9828 + 16 * (y - 1) + x))
    return v


def dibujo_de_especie(t, paso=0, izquierda=False):
    """[(dx, dy, 32 bytes)] de la especie t; las altas (9 a 14), dos sprites (0x9534)."""
    d = F.dibujos_especie(t)
    n = len(d) // 2
    p = paso + (n if izquierda else 0)
    return [(0, 0, d[p + 3]), (0, -16, d[p])] if n == 6 else [(0, 0, d[p])]


def sprite_de_bloque(k, paso=0):
    """El sprite que sueltan los bloques 0x00 a 0x13: numero de dibujo por 0x6388, dos dibujos de 0x7298 y sus espejos."""
    n = (F.B(0x6388 + 2 * k + paso) - 0x40) >> 2
    s = F.trozo(F.W(0x7298 + 4 * k + 2 * (n & 1)), 32)
    return F.espejo(s) if n & 2 else s


# ------------------------------------------------------------------ a puntos
def pantalla(v, sprites=False):
    """SCREEN 2 en indices de color, con cuatro sprites por linea como mucho."""
    o = bytearray(256 * 192)
    for f in range(24):
        t = f // 8 * 0x800
        for c in range(32):
            g = v[0x1800 + 32 * f + c] * 8 + t
            for y in range(8):
                p, k = v[g + y], v[0x2000 + g + y]
                a, b = k >> 4 or 1, k & 15 or 1
                i = (8 * f + y) * 256 + 8 * c
                for x in range(8):
                    o[i + x] = a if p & 0x80 >> x else b
    return bytes(o)


class Lienzo:
    def __init__(self, an, al, fondo=1):
        self.an, self.al, self.o = an, al, bytearray([fondo]) * (an * al)

    def punto(self, x, y, c):
        if 0 <= x < self.an and 0 <= y < self.al:
            self.o[y * self.an + x] = c

    def caracter(self, x, y, dc, transparente=False):
        d, k = dc
        for j in range(8):
            for i in range(8):
                c = k[j] >> 4 if d[j] & 0x80 >> i else k[j] & 15
                if c or not transparente:
                    self.punto(x + i, y + j, c or 1)

    def sprite(self, x, y, s, c):
        for j in range(16):
            w = s[j] << 8 | s[16 + j]
            for i in range(16):
                if w & 0x8000 >> i:
                    self.punto(x + i, y + j, c)

    def letra(self, x, y, ch, c):
        g = F.trozo(0x6B86 + 8 * (ord(ch) - 32), 8)
        for j in range(8):
            for i in range(8):
                if g[j] & 0x80 >> i:
                    self.punto(x + i, y + j, c)

    def texto(self, x, y, t, c=15):
        for i, ch in enumerate(t.upper()):
            self.letra(x + 8 * i, y, ch, c)

    def imagen(self):
        return imagen(self.o, self.an)


def imagen(ix, ancho=256):
    from PIL import Image
    from vdp import PALETA
    im = Image.frombytes("P", (ancho, len(ix) // ancho), bytes(ix))
    im.putpalette([c for p in PALETA for c in p] + [0] * (768 - 48))
    return im
