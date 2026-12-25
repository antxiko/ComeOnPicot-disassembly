"""Los datos del cartucho, leidos de la ROM: salas, conexiones, especies, bloques, dibujos y textos. Solo biblioteca estandar."""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUTA = os.environ.get("PICOT_ROM") or os.path.join(RAIZ, "picot.rom")
with open(RUTA, "rb") as _f:
    ROM = _f.read()


def B(a):
    return ROM[a - 0x4000]


def W(a):
    return B(a) | B(a + 1) << 8


def trozo(a, n):
    return ROM[a - 0x4000:a - 0x4000 + n]


def texto(a):
    o = ""
    while B(a):
        o += chr(B(a))
        a += 1
    return o


# ---------------------------------------------------------------- las salas
PISOS, COLUMNAS = 10, 16
SALA_EX, LISTA_SALAS, SALAS = 0x75E8, 0x760A, 0x76AA
CELDA = {0: "hueco", 1: "ladrillo", 2: "segunda", 3: "tercera"}


class Sala:
    """Una sala de 15 x 8 celdas (filas 2 a 9), con el techo en la fila 1 y el suelo en la 10. `piso` None: sala JX numero `col`."""

    def __init__(self, piso, col):
        self.piso, self.col = piso, col
        if piso is None:
            self.byte, self.dir, self.plano = 0, SALA_EX, None
        else:
            k = self.byte = B(LISTA_SALAS + 16 * piso + col)
            if k & 0x40:                                                # 0x49BD: planos que se repiten
                i = (col & 5) + (piso if k & 15 == 15 else 0)
                self.plano = B(0x49AE + i) + (k >> 1 & 0x18) + 0x50
            else:
                self.plano = 8 * piso + (k & 7)
            self.dir = SALAS + 34 * self.plano
        self.lee()

    def lee(self):
        piso, col = self.piso, self.col
        self.espejo = bool(self.byte & 0x80)
        self.guardian = self.byte & 15 if self.byte & 0x40 and self.byte & 15 != 15 else None
        d = trozo(self.dir, 34)
        self.segunda, self.tercera = d[0], d[1]
        self.caja, self.cosa = d[2] >> 4, d[2] & 15
        x, y = d[3] & 15, d[3] >> 4
        self.sitio = (14 - x if self.espejo else x, y)
        g = self.celdas = [[0] * 15 for _ in range(12)]
        for x in range(15):
            w = d[4 + 2 * x] | d[5 + 2 * x] << 8
            for y in range(2, 10):
                g[y][14 - x if self.espejo else x] = w & 3
                w >>= 2
        self.techo, self.suelo = [1] * 15, [1] * 15                     # 0: hueco hacia arriba o hacia abajo
        if piso is None:
            e = trozo(0x46B3 + 4 * col, 4)
            if e[2]:
                self.techo = [0 if B(0x4695 + i) else 1 for i in range(15)]
            if e[3]:
                self.suelo = [0 if B(0x46A4 + i) else 1 for i in range(15)]
        self.guardias = []                                              # enemigos: (especie, x, y), por el orden de 0x4B5C
        for x in range(15):
            for y in range(2, 10):
                t = {2: self.segunda, 3: self.tercera}.get(g[y][x])
                if t is not None and not t & 0x80:
                    self.guardias.append((self.guardian if self.guardian is not None else t, x, y))
                elif self.guardian is not None and (x, y) == self.sitio:
                    self.guardias.append((self.guardian, x, y))

    def valor(self, x, y, visitada=False):
        """Lo que queda en 0xE06A: bit 7 si es macizo; None, vacio."""
        if y in (1, 10):
            return 0xA1 if (self.techo if y == 1 else self.suelo)[x] else None
        c = self.celdas[y][x]
        if c == 0:
            return None
        if any((x, y) == (a, b) for _, a, b in self.guardias):
            return None
        if c == 1:
            return 0xA0 if self.piso is not None else 0xA1
        t = self.segunda if c == 2 else self.tercera
        if c == 3 and t == 0x9E:
            return None if visitada else 0x1E
        return t


def salas():
    return [Sala(p, c) for p in range(PISOS) for c in range(COLUMNAS)]


def ex():
    return [Sala(None, n) for n in range(1, 12)]


CONEXION = [tuple(trozo(0x46B3 + 4 * i, 4)) for i in range(12)]          # izquierda, derecha, arriba y abajo
PUERTAS = [(B(0x46E3 + 2 * i), B(0x46E4 + 2 * i)) for i in range(10)]     # la sala JX a cada lado de cada piso

# ---------------------------------------------------------------- dibujos
BLOQUE = [W(0x721E + 2 * i) for i in range(61)]                          # 2 x 2 caracteres por numero de bloque


def bloque(a):
    """0xA3CC: cuatro caracteres [(dibujo, colores)]; un color solo si el byte 33 acaba en 0."""
    d = trozo(a, 32)
    c = trozo(a + 32, 32) if B(a + 32) & 15 else bytes([B(a + 32)]) * 32
    return [(d[8 * i:8 * i + 8], c[8 * i:8 * i + 8]) for i in range(4)]


def letra(ch):
    return trozo(0x6B86 + 8 * (ch - 32), 8)


def espejo(s):
    r = lambda b: int("{:08b}".format(b)[::-1], 2)                       # noqa: E731
    return bytes(r(b) for b in s[16:32]) + bytes(r(b) for b in s[:16])


# 0xA0FC: 40 dibujos dobles (64 bytes) copiados a RAM en espejo
ESPEJOS = {}
for _i in range(40):
    _o, _d = W(0x717E + 2 * _i), W(0x71CE + 2 * _i)
    ESPEJOS[_d] = espejo(trozo(_o, 32))
    ESPEJOS[_d + 32] = espejo(trozo(_o + 32, 32))


def spr(a):
    """32 bytes de sprite, de la ROM o de los espejos de la RAM."""
    return ESPEJOS[a] if a in ESPEJOS else trozo(a, 32)


COLORES = trozo(0xA194, 35)


def dibujos_especie(t):
    """0xA1B7 y 0xA130: los doce sprites de la especie t: seis y sus espejos."""
    d = [trozo(W(0x72E8 + 12 * t + 2 * i), 32) for i in range(6) if W(0x72E8 + 12 * t + 2 * i)]
    return d + [espejo(s) for s in d]


NOTAS = [W(0x9AA3 + 2 * i) for i in range(64)]
