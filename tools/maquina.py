#!/usr/bin/env python3
"""El cartucho ejecutado: un MSX1 (tools/maquina.c, compilado y manejado con ctypes) con la BIOS de un ordenador japones de verdad, 32 KB
que no se distribuyen (variable MSX_BIOS, o la de la carpeta de abajo).

    m = Maquina(); m.enciende()      hasta la portada, ya pintada; m.empieza() pulsa la barra dos veces y llega a la primera vuelta de la partida
"""
import ctypes as ct
import hashlib
import os
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402

FUENTE = os.path.join(AQUI, "maquina.c")
with open(FUENTE, "rb") as _f:                                         # una por version: puede haber otra en marcha
    DLL = os.path.join(RAIZ, "work", "maquina_%s.dll" % hashlib.md5(_f.read()).hexdigest()[:8])
GCC = r"C:\msys64\mingw64\bin\gcc.exe"
JAPONESA = "FERPECT/FERPECT MSX1/MSX MSX - Firmware/National Matsushita CF-3300 MSX BIOS + BASIC v1.0 (1984)(Matsushita Electric Industrial)(JP)[MSX1.rom].rom"
CICLOS_CUADRO = 228 * 262
TECLAS = {"shift": (6, 0), "ctrl": (6, 1), "graph": (6, 2), "caps": (6, 3), "code": (6, 4), "borra": (7, 5), "s": (5, 0), "v": (5, 3), "e": (3, 2), "f": (3, 3), "f1": (6, 5), "f2": (6, 6), "f3": (6, 7), "esc": (7, 2),
          "return": (7, 7), "espacio": (8, 0), "izquierda": (8, 4), "arriba": (8, 5), "abajo": (8, 6), "derecha": (8, 7)}
# las nueve direcciones del mando, 0 quieto y 1 arriba en el sentido del reloj, con los cursores
DIR = [(), ("arriba",), ("arriba", "derecha"), ("derecha",), ("abajo", "derecha"), ("abajo",), ("abajo", "izquierda"), ("izquierda",), ("arriba", "izquierda")]

PORTADA, BUCLE, TRANSICION, FIN, VICTORIA = 0x512B, 0x436E, 0x4AED, 0x552D, 0x505D     # esperando en la portada, cada vuelta, cambio de sala, GAME OVER, YOU WIN
# las variables que miran las pruebas
(PUNTOS_VIDA, SALIDA_X, SALIDA_Y, VIDAS, RELOJ_COSA, HACIA, PISO, EX, LLAVES, CUALES, CELDAS) = (
    0xE000, 0xE003, 0xE004, 0xE008, 0xE009, 0xE00C, 0xE00D, 0xE00E, 0xE043, 0xE044, 0xE06A)
MANDO, PUNTOS, COLUMNA, DEMO, FUERZA, COSA, CAJA, COSA_X, COSA_Y, SALAS = 0xEB6A, 0xEB6C, 0xEB6E, 0xEB6F, 0xEB70, 0xEB75, 0xEB76, 0xEB77, 0xEB78, 0xEB7B
SALA, VUELA, LENTOS, QUIETOS, ESCUDO = 0xEC1B, 0xEC1C, 0xEC1D, 0xEC1E, 0xEC1F
X, Y, ESTADO, PASO, POSE, MIRA, LLAMA = 0xEC25, 0xEC26, 0xEC29, 0xEC2A, 0xEC2B, 0xEC2C, 0xEC2D
P_X, P_Y, P_ESTADO, P_PASO, P_MIRA, RUEDA, P_NIVEL, P_FUERZA = 0xEC32, 0xEC33, 0xEC36, 0xEC37, 0xEC39, 0xEC40, 0xEC41, 0xEC43
BICHOS, CUANTOS = 0xEC45, 0xECF2

def bios():
    # bajo make, "~" puede ser otra carpeta: se busca tambien tres por encima del proyecto
    for r in (os.environ.get("MSX_BIOS"), os.path.join(os.path.expanduser("~/Documents"), JAPONESA), os.path.join(RAIZ, "..", "..", "..", JAPONESA)):
        if r and os.path.exists(r):
            with open(r, "rb") as f:
                return f.read()[:0x8000]
    return None


class Z(ct.Structure):
    _fields_ = [(n, ct.c_uint16) for n in ("pc", "sp", "ix", "iy")] + [(n, ct.c_uint8) for n in "a f b c d e h l a2 f2 b2 c2 d2 e2 h2 l2 iff im halt r".split()]
    hl = property(lambda s: s.h << 8 | s.l)
    de = property(lambda s: s.d << 8 | s.e)
    bc = property(lambda s: s.b << 8 | s.c)


class Maquina:
    def __init__(self, rom=None):
        if not os.path.exists(DLL):
            subprocess.check_call([GCC, "-O3", "-march=native", "-shared", "-o", DLL, FUENTE], env=dict(os.environ, PATH=os.path.dirname(GCC) + os.pathsep + os.environ["PATH"]))
        d = self.d = ct.CDLL(DLL)                                      # una maquina por proceso
        v = self._v = lambda n, t: t.in_dll(d, n)                      # noqa: E731
        self.mem, self.vram, self.vr = v("ram", ct.c_uint8 * 65536), v("vram", ct.c_uint8 * 16384), v("vr", ct.c_uint8 * 8)
        self.teclas, self.z, self.psg = v("teclas", ct.c_uint8 * 16), v("z", Z), v("psg", ct.c_uint8 * 16)
        self.visto, self.leido = v("visto", ct.c_uint8 * 65536), v("leido_de", ct.c_uint8 * 65536)
        self._son, self._sont, self._ns = v("sonido", ct.c_uint32 * (1 << 20)), v("sonido_t", ct.c_uint32 * (1 << 20)), v("n_sonido", ct.c_int)
        self._cuadro, self._reloj = v("cuadro", ct.c_int64), v("reloj", ct.c_int64)
        self._para, self._parado = v("para", ct.c_uint8 * 65536), v("parado", ct.c_int)
        self._veces = v("veces", ct.c_int)
        self.palanca = v("palanca", ct.c_uint8)
        b = bios()
        assert b, "hace falta la ROM de una BIOS japonesa de MSX1 (variable MSX_BIOS)"
        ct.memmove(v("bios", ct.c_uint8 * 0x8000), b, 0x8000)
        self.cartucho = v("cartucho", ct.c_uint8 * 0x8000)
        ct.memmove(self.cartucho, (rom or F.ROM)[:0x8000], 0x8000)
        d.prepara()
        self.palanca.value = 0x3F

    cuadro = property(lambda s: s._cuadro.value)
    reloj = property(lambda s: s._reloj.value)

    def w(self, a):
        return self.mem[a] | self.mem[a + 1] << 8

    def pw(self, a, v):
        self.mem[a], self.mem[a + 1] = v & 255, v >> 8 & 255

    def cuadros(self, n):
        self.d.corre(n)

    def hasta(self, *dirs, tope=20000):
        """Corre hasta que toque ejecutar una de esas direcciones (si ya esta en ella, hasta la proxima vez) y devuelve cual, o None."""
        for n in dirs:
            self._para[n] = 1
        self.d.corre(tope)
        for n in dirs:
            self._para[n] = 0
        return self._parado.value if self._parado.value >= 0 else None

    def vueltas(self, n, *finales, cual=BUCLE):
        """n vueltas de ese bucle, sin parar en medio. Devuelve `cual`, o la de `finales` por la que haya pasado."""
        self._veces.value = n
        self._para[cual] = 2
        for d in finales:
            self._para[d] = 1
        self.d.corre(20 * n + 200)
        self._para[cual] = 0
        for d in finales:
            self._para[d] = 0
        return self._parado.value if self._parado.value >= 0 else None

    # ------------------------------------------------------------ el teclado y el mando
    def pulsa(self, *que):
        """Esas teclas apretadas, y ninguna mas."""
        for i in range(16):
            self.teclas[i] = 0xFF
        for q in que:
            f, b = TECLAS[q]
            self.teclas[f] &= ~(1 << b) & 0xFF

    def mando(self, *que):
        """El mando del puerto 1."""
        self.palanca.value = 0x3F & ~sum(1 << ("arriba", "abajo", "izquierda", "derecha", "boton1", "boton2").index(q) for q in que)

    def dir(self, d, boton=False):
        """Direccion del mando (0 a 8) con los cursores, y la barra."""
        self.pulsa(*(DIR[d] + (("espacio",) if boton else ())))

    # ------------------------------------------------------------ arrancar
    def enciende(self):
        assert self.hasta(F.W(0x4002)) is not None                     # la BIOS encuentra el cartucho y salta a INIT
        ct.memset(self.leido, 0, 65536)                                # el arranque del MSX lee toda la memoria: no cuenta
        ct.memset(self.visto, 0, 65536)
        self._ns.value = 0
        assert self.hasta(PORTADA) is not None                         # la portada, ya pintada

    def empieza(self):
        """De la portada a la partida: la barra una vez salta la portada (sale la demostracion) y otra vez la corta."""
        self.pulsa("espacio")
        assert self.hasta(BUCLE) is not None
        self.pulsa()
        while self.mem[DEMO]:
            self.cuadros(4)
            self.pulsa("espacio")
            self.cuadros(8)
            self.pulsa()
            self.cuadros(4)
        assert self.hasta(BUCLE) is not None

    def guarda(self):
        """Todo lo que cambia, para volver a este punto."""
        b = (ct.c_uint8 * self.d.estado(None, 1))()
        self.d.estado(b, 1)
        return b

    def guarda_corto(self):
        b = (ct.c_uint8 * self.d.estado_corto(None, 1))()
        self.d.estado_corto(b, 1)
        return b

    def recupera_corto(self, e):
        self.d.estado_corto(e, 0)

    def recupera(self, e):
        self.d.estado(e, 0)

    # ------------------------------------------------------------ lo que se ve y lo que se oye
    def indices(self, sprites=True):
        b = (ct.c_uint8 * (256 * 192))()
        self.d.pantalla(b, int(sprites))
        return bytes(b)

    def puntos(self):
        return self.w(PUNTOS) * 100

    def bicho(self, i):
        return bytes(self.mem[BICHOS + 20 * i:BICHOS + 20 * i + 20])

    def donde(self):
        """Donde esta parada."""
        return self.z.pc

    def sonidos(self):
        """[(ciclo, registro, valor)] escritos en el PSG desde la ultima vez."""
        n = self._ns.value
        o = [(self._sont[i], self._son[i] >> 8, self._son[i] & 255) for i in range(n)]
        self._ns.value = 0
        return o


def imagen(indices, ancho=256):
    import vdp
    from PIL import Image
    im = Image.frombytes("P", (ancho, len(indices) // ancho), bytes(indices))
    im.putpalette([v for c in vdp.PALETA for v in c] + [0] * (768 - 48))
    return im
