#!/usr/bin/env python3
"""Los GIF: el cartucho sin tocar, ejecutado en tools/maquina.py, foto a foto y a su ritmo (60 interrupciones por segundo). Cada foto junta las dos
tablas de sprites que el juego alterna, como las ve el ojo.

Uso: escenas.py <carpeta> [nombre...]

Las teclas de cada escena las encuentra el buscador de tools/partida.py en una copia de la maquina, y luego se aprietan aqui. Para no recorrer la torre
entera, en las escenas marcadas en ESCENAS se escribe en la memoria la sala en la que se entra (tools/coteja.py) y, cuando hace falta, la fuerza o las
llaves; se dice al lado de cada una.
"""
import ctypes as ct
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import coteja as C  # noqa: E402
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402
import partida as J  # noqa: E402

SALA = (8, 32, 248, 192)                                                # el campo, sin el marcador


def gif(t, ruta, corte=None, pausa=0, deprisa=1):
    """[(interrupcion, indices)] a un GIF: los tiempos, en centesimas acumuladas."""
    from PIL import Image
    ims, ini = [], []
    for c, ix in t:
        im = M.imagen(ix)
        if corte:
            im = im.crop(corte)
        if ims and ims[-1].tobytes() == im.tobytes():
            continue
        ims.append(im)
        ini.append(c)
    fin = t[-1][0] + 2
    cs = [round((c - ini[0]) * 100 / 60 / deprisa) for c in ini + [fin]]
    dur = [max(2, b - a) * 10 for a, b in zip(cs, cs[1:])]
    dur[-1] += pausa * 10
    ims[0].save(ruta, save_all=True, append_images=ims[1:], duration=dur, loop=0, optimize=False, disposal=1)
    print("%-34s %4d fotos %6.1f s %8d bytes" % (os.path.basename(ruta), len(ims), sum(dur) / 1000, os.path.getsize(ruta)), flush=True)


def ojo(m):
    """Lo que se ve en dos interrupciones seguidas: el juego alterna dos tablas de sprites (0x1B00 y 0x1B80), y aqui se juntan."""
    v, o = bytes(m.vram), []
    for r5, s in ((0x36, 0), (0x36, 1), (0x37, 1)):
        b = (ct.c_uint8 * (256 * 192))()
        r = bytearray(m.vr)
        r[5] = r5
        m.d.pantalla_de(b, v, bytes(r), s)
        o.append(bytes(b))
    f, a, b = o
    return a if a == b else bytes(y if x == z else x for x, y, z in zip(a, b, f))


class Toma:
    def __init__(self, m, cada=2):
        self.m, self.cada, self.t = m, cada, []

    def foto(self):
        self.t.append((self.m.cuadro, ojo(self.m)))

    def sigue(self, n):
        """n interrupciones, sin mirar donde esta."""
        for _ in range(0, n, self.cada):
            self.m.cuadros(self.cada)
            self.foto()

    def vuelta(self):
        """Hasta la vuelta siguiente del juego, con sus fotos."""
        for _ in range(4000):
            p = self.m.hasta(M.BUCLE, M.FIN, M.VICTORIA, tope=self.cada)
            if p is not None:
                return p
            self.foto()

    def teclas(self, t):
        for d, b in t:
            self.m.dir(d, b)
            p = self.vuelta()
            if p != M.BUCLE:
                return p
        return M.BUCLE


class Plato:
    """La maquina parada en la puerta de la torre, para empezar cada escena desde ahi."""

    def __init__(self):
        self.m = C.en_la_puerta()
        self.e = self.m.guarda()

    def entra(self, piso, col, llaves=0, fuerza=None, p_fuerza=None, fila=None):
        s = F.Sala(piso, col)
        C.ve_a(self.m, self.e, s, llaves, 0, fila)
        if fuerza is not None:
            self.m.mem[M.FUERZA] = fuerza
        if p_fuerza is not None:
            self.m.pw(M.P_FUERZA, p_fuerza)
            self.m.mem[M.P_NIVEL] = (p_fuerza >> 6) + 1
        return self.m

    def ensaya(self, llega, estima=lambda m: 0, tope=60, morir=False, danos=True):
        """Las teclas que llevan hasta llega(m), buscadas en una copia. La maquina queda como estaba."""
        m = self.m
        a = m.guarda()
        ct.memmove(m.cartucho, J.rapida(), 0x8000)
        j = J.Jugador(m)
        j.puede_morir = morir
        r = j.busca(lambda m, p: p == M.BUCLE and llega(m), estima, tope)
        ct.memmove(m.cartucho, F.ROM, 0x8000)
        m.recupera(a)
        assert r, "no sale la escena"
        return j.t


def junto_a(m, x, y):
    return abs(m.mem[M.X] - x) + abs(m.mem[M.Y] - y)


def e_portada(p, r):
    m = M.Maquina()
    assert m.hasta(F.W(0x4002)) is not None
    assert m.hasta(0x5401) is not None
    t = Toma(m)
    while m.hasta(M.PORTADA, tope=2) is None:
        t.foto()
    t.foto()
    gif(t.t, r, None, 200)


def e_llama(p, r):
    """01-04: Jean arriba de la escalera, Picot abajo: lo llama, flota hasta el y va a su lado."""
    m = p.entra(0, 4)
    k = p.ensaya(lambda m: m.mem[M.P_ESTADO] == 0x38 and m.mem[M.P_PASO] >= 2 and m.mem[M.Y] <= 24 and m.mem[M.LLAMA])
    t = Toma(m)
    t.teclas(k + [(0, True)] * 40 + [(0, False)] * 10)
    gif(t.t, r, None)


def e_monta(p, r):
    m = p.entra(0, 3)
    k = p.ensaya(lambda m: m.mem[M.ESTADO] == 0x30 and m.mem[M.PASO] > 2)
    t = Toma(m)
    t.teclas(k + [(0, False)] * 40)
    gif(t.t, r, SALA)


def e_empuja(p, r):
    m = p.entra(0, 3)
    k = p.ensaya(lambda m: m.mem[M.ESTADO] == 0x3A and m.mem[M.PASO] > 4)
    t = Toma(m)
    t.teclas(k + [(0, False)] * 40)
    gif(t.t, r, SALA)


def e_rueda(p, r):
    """Con la fuerza de Picot puesta a 200 (nivel 4)."""
    m = p.entra(0, 2, p_fuerza=200)
    k = p.ensaya(lambda m: m.mem[M.RUEDA] and m.mem[M.P_ESTADO] in (0x34, 0x36))
    t = Toma(m)
    t.teclas(k + [(0, False)] * 70)
    gif(t.t, r, SALA)


def e_vuela(p, r):
    """01-12: el frasco verde."""
    m = p.entra(0, 12)
    s = F.Sala(0, 12).sitio
    k = p.ensaya(lambda m: m.mem[M.VUELA], lambda m: junto_a(m, 4 * s[0], 4 * s[1]))
    t = Toma(m)
    t.teclas(k + [(0, True)] * 16 + [(3, True)] * 12 + [(3, False)] * 10 + [(3, True)] * 14 + [(7, True)] * 12 + [(0, False)] * 20)
    gif(t.t, r, None)


def e_trepa(p, r):
    """05-00: un pozo sin repisas. Saltando con el boton apretado, Picot sube debajo. Con la fuerza de Picot puesta a 220 (nivel 4)."""
    m = p.entra(4, 0, p_fuerza=220, fila=9)
    a = m.guarda()
    ct.memmove(m.cartucho, J.rapida(), 0x8000)
    j = J.Jugador(m)
    for y in (7, 6, 5, 4, 3):
        j.trepa((0, 5), y, 60)
    ct.memmove(m.cartucho, F.ROM, 0x8000)
    m.recupera(a)
    t = Toma(m)
    t.teclas(j.t + [(0, False)] * 12)
    gif(t.t, r, SALA)


def e_aplasta(p, r):
    m = p.entra(0, 4)
    k = p.ensaya(lambda m: m.mem[M.ESTADO] == 0x3F, lambda m: abs(m.mem[M.X] - m.mem[M.P_X]))
    t = Toma(m)
    t.teclas(k + [(0, False)] * 80)
    gif(t.t, r, None)


def e_golpe(p, r):
    m = p.entra(0, 1)
    k = p.ensaya(lambda m: m.mem[M.ESTADO] == 0x3D and m.mem[M.FUERZA] < 32)
    t = Toma(m)
    t.teclas(k + [(0, False)] * 45)
    gif(t.t, r, None)


def e_muere(p, r):
    """Con la fuerza de Jean puesta a 5."""
    m = p.entra(0, 1)
    k = p.ensaya(lambda m: m.mem[M.ESTADO] == 0x3D and m.mem[M.FUERZA] < 32)
    m.mem[M.FUERZA] = 5
    t = Toma(m)
    t.teclas(k + [(0, False)] * 60)
    gif(t.t, r, None)


def e_game_over(p, r):
    """Con la fuerza de Picot puesta a cero a las veinte vueltas."""
    m = p.entra(0, 1)
    t = Toma(m)
    t.teclas([(3, False)] * 10 + [(0, False)] * 10)
    m.pw(M.P_FUERZA, 0)
    assert t.vuelta() == M.FIN
    t.sigue(90)
    gif(t.t, r, None, 100)


def e_trampa(p, r):
    m = p.entra(2, 7, fila=3)
    x, y = m.mem[M.COSA_X], m.mem[M.COSA_Y]
    k = p.ensaya(lambda m: m.mem[M.SALA] & 0x80, lambda m: abs(m.mem[M.P_X] - x) + abs(m.mem[M.P_Y] - y) + 0.2 * junto_a(m, x, y), 90)
    t = Toma(m)
    t.teclas(k + [(0, False)] * 30)
    gif(t.t, r, SALA)


def e_caja(p, r):
    """08-15: una caja a la vista; Picot la abre y Jean coge el frasco."""
    m = p.entra(7, 15, fila=3)
    x, y = m.mem[M.COSA_X], m.mem[M.COSA_Y]
    k = p.ensaya(lambda m: m.mem[M.SALA] & 0x40, lambda m: abs(m.mem[M.P_X] - x) + abs(m.mem[M.P_Y] - y) + 0.2 * junto_a(m, x, y), 90)
    a = m.guarda()
    J.repite(m, k)
    k2 = p.ensaya(lambda m: m.mem[M.SALA] & 0x80, lambda m: junto_a(m, x, y))
    m.recupera(a)
    t = Toma(m)
    t.teclas(k + k2 + [(0, False)] * 10)
    gif(t.t, r, None)


def e_suelta(p, r):
    """01-06: la cosa la lleva un bicho y sale al matarlo."""
    m = p.entra(0, 6, p_fuerza=200)
    a = m.w(0xECE7)

    def cerca(m):
        return abs(m.mem[M.P_X] - m.mem[a]) + abs(m.mem[M.P_Y] - m.mem[a + 1]) + 4 * m.mem[a + 12]
    k = p.ensaya(lambda m: m.mem[M.SALA] & 0x40, cerca, 90)
    t = Toma(m)
    t.teclas(k + [(0, False)] * 20)
    gif(t.t, r, SALA)


def e_reja(p, r):
    """La sala JX del piso 10: cerrada, y con las ocho llaves puestas en la memoria."""
    t = []
    for n in (0, 8):
        C.ve_a(p.m, p.e, F.Sala(None, 11), n)
        t.append((90 * len(t), ojo(p.m)))
    gif(t, r, None, 150)


def especie(t):
    def f(p, r):
        ss = [s for s in F.salas() if any(g[0] == t for g in s.guardias) and not (s.piso == 2 and s.col == 7)]
        s = max(ss, key=lambda s: (min(4, len(s.guardias)), -s.piso))
        m = p.entra(s.piso, s.col)
        q = Toma(m)
        q.teclas([(0, False)] * 70)
        gif(q.t, r, SALA)
    return f


def chispa(k):
    def f(p, r):
        ss = [s for s in F.salas() if 0x80 | k in (s.segunda, s.tercera)]
        s = ss[0]
        m = p.entra(s.piso, s.col)
        for _ in range(60):                                             # lo que tardan en salir
            m.dir(0)
            m.hasta(M.BUCLE)
        q = Toma(m)
        q.teclas([(0, False)] * 70)
        gif(q.t, r, SALA)
    return f


def _jugada():
    return J.lee()


def e_final(p, r):
    """El final de tools/partida_final.txt, sin tocar la memoria."""
    m = M.Maquina()
    m.enciende()
    m.empieza()
    k = _jugada()
    assert J.repite(m, k[:-40]) == M.BUCLE
    t = Toma(m)
    assert t.teclas(k[-40:]) == M.VICTORIA
    m.pulsa()
    t.sigue(1500)
    gif(t.t, r, None)


def e_empieza(p, r):
    """El principio de la partida: la calle, 01-00 y 01-01."""
    m = M.Maquina()
    m.enciende()
    m.empieza()
    t = Toma(m, 3)
    t.teclas(_jugada()[:270])
    gif(t.t, r, None)


def e_llave(p, r):
    """La primera llave, en la partida."""
    m = M.Maquina()
    m.enciende()
    m.empieza()
    k = _jugada()
    for i, (d, b) in enumerate(k):
        m.dir(d, b)
        J.una(m)
        if m.mem[M.EX] == 0 and m.mem[M.COLUMNA] == 5:
            break
    t = Toma(m, 3)
    for d, b in k[i + 1:]:
        m.dir(d, b)
        t.vuelta()
        if m.mem[M.LLAVES]:
            break
    t.teclas([(0, False)] * 6)
    gif(t.t, r, None)


def e_partida(p, r):
    """La partida entera, una foto cada 12 vueltas."""
    m = M.Maquina()
    m.enciende()
    m.empieza()
    t = []

    def foto(i, m):
        if i % 12 == 0:
            t.append((len(t) * 6, ojo(m)))
    J.repite(m, _jugada(), foto)
    gif(t, r, None, 200)


def e_demostracion(p, r):
    """La demostracion que sale sola, los primeros 40 segundos."""
    m = M.Maquina()
    m.enciende()
    m.pulsa("espacio")
    m.cuadros(3)
    m.pulsa()
    assert m.hasta(M.BUCLE) == M.BUCLE and m.mem[M.DEMO]
    t = Toma(m, 3)
    t.sigue(2400)
    gif(t.t, r, None)


BLOQUES = sorted({b & 0x7F for s in F.salas() for b in (s.segunda, s.tercera) if 0x80 <= b < 0x94})
ESCENAS = dict([("portada_se_pinta", e_portada), ("empieza", e_empieza), ("llama_a_picot", e_llama), ("montado", e_monta), ("empuja", e_empuja), ("rueda", e_rueda),
                ("trepa", e_trepa), ("vuela", e_vuela), ("aplastado", e_aplasta), ("golpeado", e_golpe), ("muere", e_muere), ("game_over", e_game_over), ("trampa", e_trampa), ("reja", e_reja),
                ("caja", e_caja), ("la_suelta_un_bicho", e_suelta), ("llave", e_llave), ("final", e_final), ("demostracion", e_demostracion), ("partida_deprisa", e_partida)]
               + [("especie_%02d" % t, especie(t)) for t in range(15)] + [("chispa_%02x" % k, chispa(k)) for k in BLOQUES])


def main():
    c = sys.argv[1] if len(sys.argv) > 1 else "work/web"
    os.makedirs(c, exist_ok=True)
    p, mal = None, 0
    for n in sys.argv[2:] or ESCENAS:
        p = Plato()                                                     # una maquina por proceso: cada escena la vuelve a poner
        try:
            ESCENAS[n](p, os.path.join(c, n + ".gif"))
        except AssertionError as x:
            mal += 1
            print(n, "NO SALE:", x, flush=True)
    return mal


if __name__ == "__main__":
    sys.exit(main())
