#!/usr/bin/env python3
"""Coteja lo que dibuja tools/pinta.py desde la ROM con la VRAM del cartucho ejecutado: portada, calle, las 160 salas de los pisos y las diez salas JX.

Para ver cada sala sin recorrer la torre se escriben, justo antes de 0x4AED, el piso y la columna (0xE00D, 0xEB6E, 0xE00E) y las llaves (0xE043).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402
import pinta as P  # noqa: E402

CAMPO = slice(256 * 32, 256 * 192)


def en_la_puerta(m=None):
    """Una maquina parada en 0x4AED por primera vez, al salir de la calle."""
    m = m or M.Maquina()
    m.enciende()
    m.empieza()
    m.dir(3)
    assert m.hasta(M.TRANSICION) == M.TRANSICION
    m.pulsa()
    return m


def ve_a(m, e, s, llaves=0, estado=0, fila=None):
    """Desde el punto guardado `e`, entra en la sala s por la izquierda y para en la primera vuelta."""
    m.recupera(e)
    m.mem[M.HACIA] = 1
    m.mem[M.LLAVES] = llaves
    if s.piso is not None:                                             # a una altura donde quepa
        y = max([y for y in range(2, 10) if not (s.valor(0, y) or 0) & 0x80 and (s.valor(0, y + 1) or 0) & 0x80] or [9]) if fila is None else fila
        m.mem[M.Y] = m.mem[M.P_Y] = 4 * y
    if s.piso is None:
        m.mem[M.EX] = s.col
    else:
        m.mem[M.EX], m.mem[M.PISO], m.mem[M.COLUMNA] = 0, s.piso, s.col
        m.mem[M.SALAS + 16 * s.piso + s.col] = estado
    assert m.hasta(M.BUCLE) == M.BUCLE
    return m


def bichos(m):
    return [m.bicho(i) for i in range(m.mem[M.CUANTOS])]


def main():
    m = M.Maquina()
    m.enciende()
    n = sum(a != b for a, b in zip(m.indices(), P.pantalla(P.portada())))
    print("portada: %d puntos distintos" % n)
    malas = n > 0
    m.empieza()
    v = P.calle()
    P.marcador(v, 2, 0x20, 0x60)
    n = sum(a != b for a, b in zip(m.indices(False), P.pantalla(v)))
    print("calle y marcador: %d puntos distintos" % n)
    malas += n > 0
    m = en_la_puerta()
    e = m.guarda()
    ok = 0
    for s in F.salas() + [x for x in F.ex() if x.col > 1]:
        for llaves in ((0, 8) if s.piso is None and s.col >= 10 else (0,)):
            ve_a(m, e, s, llaves)
            n = sum(a != b for a, b in zip(m.indices(False)[CAMPO], P.pantalla(P.sala(s, abierta=llaves == 8))[CAMPO]))
            b = [(x[10], x[2] // 4, x[3] // 4) for x in bichos(m) if x[10] < 16]
            q = s.guardias
            celdas = [(m.mem[M.CELDAS + 16 * y + x] for x in range(15)) for y in range(1, 11)]
            if n or b != q:
                malas += 1
                print("sala", s.piso, s.col, llaves, n, "puntos", "" if b == q else "bichos %s y salen %s" % (q, b))
            else:
                ok += 1
            del celdas
    print("salas iguales: %d, distintas: %d" % (ok, malas))
    return malas


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
