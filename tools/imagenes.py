#!/usr/bin/env python3
"""Las imagenes fijas, dibujadas desde la ROM (tools/formatos.py y tools/pinta.py). Las grandes, a tamano real y ademas reducidas (_peq).

Uso: imagenes.py <carpeta>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
import pinta as P  # noqa: E402

AN, AL = 240, 160                                                       # el campo de una sala: 15 x 10 celdas
JEAN, PICOT = (0x0B, 0x05), (0x0F, 0x07)                                # los colores de sus dos sprites (0x9FF9)


def guarda(l, c, n, peq=0, escala=1):
    from PIL import Image
    im = l.imagen() if isinstance(l, P.Lienzo) else l
    if escala > 1:
        im = im.resize((im.width * escala, im.height * escala), Image.NEAREST)
    im.save(os.path.join(c, n + ".png"), optimize=True)
    if peq:
        im.convert("RGB").resize((im.width // peq, im.height // peq), Image.BOX).save(os.path.join(c, n + "_peq.png"), optimize=True)
    print("%-26s %d x %d" % (n, im.width, im.height), flush=True)


def pega(l, x, y, pix, an=256, rec=None):
    """Un trozo de una pantalla en indices: rec = x, y, ancho y alto."""
    x0, y0, w, h = rec or (0, 0, an, len(pix) // an)
    for j in range(h):
        if 0 <= y + j < l.al:
            l.o[(y + j) * l.an + x:(y + j) * l.an + x + w] = pix[(y0 + j) * an + x0:(y0 + j) * an + x0 + w]


def bloque(l, x, y, dc):
    for i, d in enumerate(dc):
        l.caracter(x + 8 * (i % 2), y + 8 * (i // 2), d)


def dibujo(l, x, y, a):
    """16 x 16 puntos con sus colores (0x97AC)."""
    for i in range(4):
        l.caracter(x + 8 * (i % 2), y + 8 * (i // 2), (F.trozo(a + 8 * i, 8), F.trozo(a + 32 + 8 * i, 8)))


def cosa(l, x, y, n):
    bloque(l, x, y, F.bloque(F.BLOQUE[0x31 + min(n, 8)]))


def doble(l, x, y, a, colores, reves=False):
    """Un dibujo de Jean o de Picot: dos sprites uno encima del otro."""
    for k in (1, 0):
        s = F.spr(a + 32 * k)
        l.sprite(x, y, F.espejo(s) if reves else s, colores[k])


def marco(l, x, y, w, h, c):
    for i in range(w):
        l.punto(x + i, y, c)
        l.punto(x + i, y + h - 1, c)
    for j in range(h):
        l.punto(x, y + j, c)
        l.punto(x + w - 1, y + j, c)


def sala(l, x, y, s, visto=True, abierta=False):
    """La sala s con sus bichos donde salen. Con `visto`, la cosa y donde esta escondida, con un marco."""
    pega(l, x, y, P.pantalla(P.sala(s, abierta=abierta)), rec=(8, 32, AN, AL))
    for t, cx, cy in s.guardias:
        for dx, dy, d in P.dibujo_de_especie(t, 0):
            l.sprite(x + 16 * cx + dx, y + 16 * (cy - 1) + dy, d, F.COLORES[20 + t])
    if visto and s.piso is not None and s.caja:
        cx, cy = s.sitio
        a, b = x + 16 * cx, y + 16 * (cy - 1)
        if s.caja >= 7 and s.caja != 14:
            cosa(l, a, b - 16 if cy > 1 else b + 16, s.cosa)
            marco(l, a - 1, (b - 16 if cy > 1 else b + 16) - 1, 18, 18, 15)
        marco(l, a, b, 16, 16, 9 if s.caja < 7 else 15)


SALAS = {(s.piso, s.col): s for s in F.salas()}


def portada(c):
    guarda(P.imagen(P.pantalla(P.portada())), c, "portada", 0, 2)
    v = P.calle()
    P.marcador(v)
    pix = bytearray(P.pantalla(v))
    l = P.Lienzo(256, 192)
    l.o[:] = pix
    doble(l, 24, 176 - 16, 0xB08E, JEAN)
    doble(l, 8, 176 - 16, 0xB24E, PICOT)
    guarda(l, c, "calle", 0, 2)


def pisos(c):
    for p in range(F.PISOS):
        l = P.Lienzo(8 * (AN + 8) + 8, 2 * (AL + 24) + 4)
        for i in range(16):
            x, y = 8 + (i % 8) * (AN + 8), (i // 8) * (AL + 24)
            l.texto(x, y + 6, "%02d-%02d" % (p + 1, i), 11)
            s = SALAS[p, i]
            if s.caja:
                l.texto(x + 48, y + 6, NOMBRE[s.cosa] if s.caja >= 7 else "TRAMPA", 15 if s.caja >= 7 else 9)
            sala(l, x, y + 18, s)
        guarda(l, c, "piso_%02d" % (p + 1), 2)


NOMBRE = ["", "ESCUDO", "NO PERSIGUEN", "LENTOS", "VUELO", "FUERZA DE JEAN", "FUERZA DE PICOT", "MARIE"] + ["LLAVE ID"] * 8


def torre(c):
    """Los diez pisos, el 10 arriba, con su sala JX a la izquierda. La JX de cada piso esta tambien a la derecha de la sala 15."""
    l = P.Lienzo(17 * AN + 40, 11 * AL)
    ex = {s.col: s for s in F.ex()}
    for p in range(F.PISOS):
        y = (9 - p) * AL
        l.texto(4, y + 76, "%02d" % (p + 1), 11)
        sala(l, 32, y, ex[p + 2], abierta=True)
        for i in range(16):
            sala(l, 32 + AN * (i + 1), y, SALAS[p, i], visto=False)
    pega(l, 32, 10 * AL, P.pantalla(P.calle()), rec=(8, 32, AN, AL))
    guarda(l, c, "torre", 4)


def mapa_de_cosas(c):
    """Que hay en cada sala: 16 columnas por 10 pisos."""
    l = P.Lienzo(24 + 17 * 36 + 8, 24 + 10 * 24)
    l.texto(28, 8, "JX", 11)
    for i in range(16):
        l.texto(24 + 36 * (i + 1) + 8, 8, "%02d" % i, 11)
    for p in range(10):
        y = 24 + (9 - p) * 24
        l.texto(4, y + 6, "%02d" % (p + 1), 11)
        for i in range(-1, 16):
            x = 24 + 36 * (i + 1)
            marco(l, x, y, 34, 22, 14 if i >= 0 else 4)
            if i < 0:
                if p >= 8:
                    bloque(l, x + 9, y + 3, F.bloque(0x874A))
                continue
            s = SALAS[p, i]
            if s.caja >= 7:
                cosa(l, x + 9, y + 3, s.cosa)
            elif s.caja:
                l.sprite(x + 9, y + 3, F.dibujos_especie(s.cosa)[0], F.COLORES[20 + s.cosa])
    guarda(l, c, "mapa_de_cosas", 0, 2)


def salas_ex(c):
    q = [(2, False, "01-JX"), (5, False, "02-JX A 08-JX"), (10, False, "09-JX CERRADA"), (10, True, "09-JX ABIERTA"), (11, False, "10-JX CERRADA"), (11, True, "10-JX ABIERTA")]
    l = P.Lienzo(3 * (AN + 8) + 8, 2 * (AL + 24))
    ex = {s.col: s for s in F.ex()}
    for i, (n, a, t) in enumerate(q):
        x, y = 8 + (i % 3) * (AN + 8), (i // 3) * (AL + 24)
        l.texto(x, y + 6, t, 11)
        sala(l, x, y + 18, ex[n], abierta=a)
    guarda(l, c, "salas_jx", 0, 1)


def planos_sin_uso(c):
    usa = {s.plano for s in F.salas()}
    q = [n for n in range(112) if n not in usa]
    l = P.Lienzo(3 * (AN + 8) + 8, 2 * (AL + 24))
    for i, n in enumerate(q):
        s = F.Sala.__new__(F.Sala)
        s.piso, s.col, s.byte, s.plano, s.dir = 0, 0, 0, n, F.SALAS + 34 * n
        s.lee()
        x, y = 8 + (i % 3) * (AN + 8), (i // 3) * (AL + 24)
        l.texto(x, y + 6, "%04X" % s.dir, 11)
        sala(l, x, y + 18, s)
    guarda(l, c, "planos_sin_uso", 0, 1)


def cosas(c):
    l = P.Lienzo(8 * 40, 32, 1)
    for n in range(1, 9):
        cosa(l, 40 * (n - 1) + 12, 4, n)
        l.texto(40 * (n - 1) + 16, 23, "%d" % n, 11)
    guarda(l, c, "cosas", 0, 3)
    for n in range(1, 9):
        l = P.Lienzo(16, 16)
        cosa(l, 0, 0, n)
        guarda(l, c, "cosa_%d" % n, 0, 4)
    l = P.Lienzo(2 * 40, 24)
    for i, a in enumerate((F.BLOQUE[0x2D], F.BLOQUE[0x2E])):
        bloque(l, 40 * i + 12, 4, F.bloque(a))
    guarda(l, c, "cajas", 0, 3)
    l = P.Lienzo(40, 24)
    dibujo(l, 4, 4, 0x8A6D)
    dibujo(l, 20, 4, 0x8AAD)
    guarda(l, c, "tarjeta_id", 0, 6)


def especies(c):
    l = P.Lienzo(5 * 72, 3 * 52)
    for t in range(15):
        x, y = (t % 5) * 72 + 6, (t // 5) * 52 + 4
        l.texto(x, y, "%d" % t, 11)
        for p in range(3):
            for dx, dy, d in P.dibujo_de_especie(t, p):
                l.sprite(x + 10 + 18 * p, y + 28 + dy, d, F.COLORES[20 + t])
    guarda(l, c, "especies", 0, 2)


def chispas(c):
    l = P.Lienzo(5 * 72, 4 * 28)
    for k in range(20):
        x, y = (k % 5) * 72 + 4, (k // 5) * 28 + 6
        l.texto(x, y + 4, "%02X" % k, 11)
        bloque(l, x + 18, y, F.bloque(F.BLOQUE[k]))
        for p in range(2):
            l.sprite(x + 36 + 16 * p, y, P.sprite_de_bloque(k, p), F.COLORES[k])
    guarda(l, c, "chispas", 0, 2)


def bloques(c):
    n = list(range(0x14, 0x1F)) + [0x20, 0x21]
    l = P.Lienzo(len(n) * 24 + 8, 36)
    for i, k in enumerate(n):
        bloque(l, 24 * i + 8, 4, F.bloque(F.BLOQUE[k]))
        l.texto(24 * i + 8, 24, "%02X" % k, 11)
    guarda(l, c, "bloques", 0, 3)


def figuras(c):
    q = [0xABCE + 64 * i for i in range(26)] + [0x914F]
    l = P.Lienzo(14 * 22 + 4, 2 * 22 + 4, 1)
    for i, a in enumerate(q):
        doble(l, 4 + 22 * (i % 14), 4 + 22 * (i // 14), a, JEAN if a != 0x914F else PICOT)
    guarda(l, c, "jean", 0, 3)
    q = [0xB24E + 64 * i for i in range(37)] + [0x6EDE + 64 * i for i in range(5)] + [0xBF2E]
    l = P.Lienzo(15 * 22 + 4, 3 * 22 + 4, 1)
    for i, a in enumerate(q):
        doble(l, 4 + 22 * (i % 15), 4 + 22 * (i // 15), a, PICOT)
    guarda(l, c, "picot", 0, 3)
    l = P.Lienzo(4 * 48 + 8, 32, 1)
    for n in range(1, 5):
        doble(l, 48 * n - 28, 2, 0xB54E, (15, F.B(0x75E2 + n)))
        l.texto(48 * n - 24, 22, "%d" % n, 11)
    guarda(l, c, "niveles", 0, 3)
    l = P.Lienzo(24, 24, 1)
    l.sprite(4, 4, F.trozo(0x715E, 32), 15)
    guarda(l, c, "grito", 0, 6)


def letras(c):
    l = P.Lienzo(32 * 9 + 8, 4 * 12 + 4, 4)
    for i in range(0x20, 0x8B):
        k = i - 0x20
        d = F.letra(i)
        l.caracter(4 + 9 * (k % 32), 4 + 12 * (k // 32), (d, b"\xF1" * 8))
    guarda(l, c, "letras", 0, 3)


def main():
    c = sys.argv[1] if len(sys.argv) > 1 else "work/web"
    os.makedirs(c, exist_ok=True)
    for f in (portada, cosas, especies, chispas, bloques, figuras, letras, salas_ex, planos_sin_uso, mapa_de_cosas, pisos, torre):
        f(c)


if __name__ == "__main__":
    main()
