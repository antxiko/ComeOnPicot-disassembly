#!/usr/bin/env python3
"""La partida entera, jugada solo con las teclas.

El jugador es un buscador: sala a sala, prueba en una copia de la maquina lo que pasaria con cada tecla y se queda con el camino que antes llega a lo que
toca (una salida, una caja, una llave). La copia lleva el cartucho parcheado para que no pinte ni espere: el juego cuenta en vueltas, asi que da lo mismo.
En las salas mas dificiles hubo que darle a mano los puntos por los que pasar (ANTES, PASOS, TREPA... son los que quedan aqui): `busca`, solo, no
llega al final. Lo que queda escrito (tools/partida_final.txt) son las teclas de cada vuelta del bucle de 0x436E: al repetirla se usa el cartucho sin tocar, no se busca
nada y no se toca la memoria.

    partida.py busca    la juega y la guarda
    partida.py repite   la repite y dice como acaba
"""
import ctypes as ct
import heapq
import os
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402

FICHERO = os.path.join(AQUI, "partida_final.txt")
# lo que solo pinta, suena o espera: un RET al principio, o un salto sin condicion en los dos bucles que corren la pantalla
RETS = (0x99E1, 0x9351, 0x940C, 0x9534, 0x94CD, 0x9916, 0x99A4, 0x97AC, 0xA333, 0xA2B5, 0xA1B7)
PARADAS = (M.BUCLE, M.TRANSICION, M.FIN, M.VICTORIA)


def rapida():
    r = bytearray(F.ROM)
    for a in RETS:
        r[a - 0x4000] = 0xC9
    r[0x0B92] = r[0x0966] = 0xC3
    return bytes(r)


# ------------------------------------------------------------------ el fichero de teclas
def guarda(ruta, teclas):
    """teclas: [(direccion, boton)], una por vuelta; se escriben por tandas iguales. Un 9 en la direccion es un cambio de sala."""
    o, i = [], 0
    while i < len(teclas):
        j = i
        while j < len(teclas) and teclas[j] == teclas[i]:
            j += 1
        o.append("%d%s%d" % (teclas[i][0], "b" if teclas[i][1] else ".", j - i))
        i = j
    with open(ruta, "w", encoding="utf-8", newline="\n") as f:
        f.write("# direccion del mando (0 quieto, 1 arriba, en el sentido del reloj), b con boton, y cuantas vueltas del bucle de 0x436E\n")
        for k in range(0, len(o), 24):
            f.write(" ".join(o[k:k + 24]) + "\n")


def lee(ruta=FICHERO):
    t = []
    with open(ruta, encoding="utf-8") as f:
        for ln in f:
            if not ln.startswith("#"):
                for x in ln.split():
                    t += [(int(x[0]), x[1] == "b")] * int(x[2:])
    return t


def una(m):
    """Hasta la vuelta siguiente. Devuelve donde se para: BUCLE, FIN o VICTORIA; los cambios de sala se pasan de largo."""
    return m.hasta(M.BUCLE, M.FIN, M.VICTORIA)


def repite(m, teclas, cada=None):
    for i, (d, b) in enumerate(teclas):
        if cada:
            cada(i, m)
        m.dir(d, b)
        p = una(m)
        if p != M.BUCLE:
            return p if i == len(teclas) - 1 else "se acaba en la vuelta %d (0x%04X)" % (i, p or 0)
    return M.BUCLE


# ------------------------------------------------------------------ el buscador
ACCIONES = [(3, False, 4), (7, False, 4), (2, False, 12), (8, False, 12), (1, False, 10), (0, False, 4), (5, False, 3), (0, True, 6), (3, True, 4), (7, True, 4),
            (2, True, 12), (8, True, 12), (3, False, 1), (7, False, 1), (0, True, 24), (1, True, 10), (1, True, 5), (0, True, 2)]
TREPAR = [(2, True, 12), (8, True, 12), (0, True, 8), (0, True, 2), (3, False, 1), (7, False, 1), (3, False, 4), (7, False, 4), (0, False, 4), (2, False, 12), (8, False, 12)]
LEJOS = 999


def distancias(m, metas):
    """Celdas hasta la meta mas cercana por celdas que no sean macizas."""
    g = [[m.mem[M.CELDAS + 16 * y + x] & 0x80 for x in range(15)] for y in range(12)]
    d = {p: 0 for p in metas}
    q = list(metas)
    for p in q:
        x, y = p
        for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= a < 15 and 1 <= b < 11 and (a, b) not in d and not g[b][a]:
                d[a, b] = d[p] + 1
                q.append((a, b))
    return d


def lejos(d, x, y):
    """La distancia desde una posicion en cuartos de celda."""
    cx, cy, rx, ry = x >> 2, y >> 2, x & 3, y & 3
    v = LEJOS
    for a, b, k in ((cx, cy, rx + ry), (cx + 1, cy, 4 - rx + ry), (cx, cy + 1, rx + 4 - ry), (cx + 1, cy + 1, 8 - rx - ry)):
        if (a, b) in d:
            v = min(v, 4 * d[a, b] + k)
    return v


def peligro(m):
    """Los bichos y las chispas que hay a menos de tres celdas de Jean, a bulto: para que esperar a que pasen cuente como otra situacion."""
    x, y, o = m.mem[M.X], m.mem[M.Y], []
    for i in range(m.mem[M.CUANTOS]):
        b = M.BICHOS + 20 * i
        if m.mem[b + 12] and (m.mem[b + 10] < 16 or m.mem[b + 12] == 1):
            dx, dy = m.mem[b] - x, m.mem[b + 1] - y
            if abs(dx) < 11 and abs(dy) < 13:
                o.append((dx >> 2, dy >> 2))
    return tuple(o[:3])


def suelto(m):
    """Lo lejos que anda Picot: hace falta debajo para subir."""
    return 0.25 * (abs(m.mem[M.X] - m.mem[M.P_X]) + max(0, m.mem[M.P_Y] - m.mem[M.Y] - 4))


class Jugador:
    def __init__(self, m, dice=print):
        self.m, self.t, self.dice, self.puede_morir, self.apura, self.apura_mata, self.cuida = m, [], dice, True, 1.5, 12, 1

    def corre(self, d, b, n):
        """n vueltas con eso apretado, o hasta que cambie algo: devuelve donde para y cuantas ha hecho."""
        m = self.m
        m.dir(d, b)
        p = m.vueltas(n, M.TRANSICION, M.FIN, M.VICTORIA)
        return p, n if p == M.BUCLE else n + 1 - m._veces.value

    def busca(self, llega, estima, tope=60, acciones=ACCIONES):
        """Primero cuidando la fuerza de los dos; si no sale, cuidandola menos."""
        for coste, peso, parte in ((0.3, 3, 0.4), (1, 1.8, 0.2), (0.1, 3, 0.2), (0.03, 5, 0.2)):
            r = self.busca_con(llega, estima, tope * parte, peso, coste, acciones)
            if r:
                return r
        return None

    def busca_con(self, llega, estima, tope, peso, coste, acciones=ACCIONES):
        """Busca hasta que llega(m, parada) sea cierto. estima(m): vueltas que faltan, mas o menos. Deja la maquina alli y apunta las teclas."""
        m, t0 = self.m, time.time()
        e = m.guarda_corto()
        nodos = [(e, None, None, 0)]
        cola, vistos, k, menor, fin = [(0, 0)], set(), 0, LEJOS, None
        while cola and time.time() - t0 < (tope if fin is None else min(tope, fin[2] + self.apura)):
            v, i = heapq.heappop(cola)
            if fin and v > fin[0]:
                break
            e, _, _, g = nodos[i]
            k += 1
            for a in acciones:
                m.recupera_corto(e)
                if m.mem[M.POSE] == 0 and a[2] in (12, 10, 5, 3, 1):        # a medio salto: solo esperar o empujar
                    continue
                vidas = m.mem[M.VIDAS]
                p, n = self.corre(*a)
                if p in (M.FIN, None) or m.w(M.P_FUERZA) < 8:
                    continue
                muere = p == M.TRANSICION and m.mem[M.VIDAS] < vidas
                if muere:                                               # sigue en la misma sala, con la barra llena
                    if not self.puede_morir or m.hasta(M.BUCLE) != M.BUCLE:
                        continue
                    p = M.BUCLE
                f = m.w(M.P_FUERZA)
                valor = g + n - coste * (14 * m.mem[M.FUERZA] + 5 * min(f, 130) + 0.8 * f + 1300 * m.mem[M.VIDAS])
                if not muere and m.mem[M.FUERZA] and (p != M.BUCLE or m.mem[M.ESTADO] not in (0x3B, 0x3C)) and llega(m, p):       # la primera que llega no es siempre la mejor: se mira un poco mas
                    nodos.append((m.guarda(), i, (a[0], a[1], n), g + n))
                    if fin is None or valor < fin[0]:
                        fin = (valor, len(nodos) - 1, fin[2] if fin else time.time() - t0)
                    continue
                if p != M.BUCLE:
                    continue
                vivos = sum((m.mem[M.BICHOS + 20 * q + 12] > 0) << q for q in range(min(12, m.mem[M.CUANTOS])))
                firma = (m.mem[M.X] >> 1, m.mem[M.Y] >> 1, m.mem[M.ESTADO], 0 if m.mem[M.POSE] else 1 + (m.mem[M.PASO] >> 2), m.mem[M.P_X] >> 2, m.mem[M.P_Y] >> 1, m.mem[M.P_ESTADO],
                         m.mem[M.RUEDA], m.mem[M.FUERZA] >> 3, f >> 5, vivos, m.mem[M.SALA], m.mem[M.VIDAS], peligro(m))
                if firma in vistos:
                    continue
                vistos.add(firma)
                h = estima(m)
                if h < menor:
                    menor, self.cerca = h, len(nodos)
                nodos.append((m.guarda_corto(), i, (a[0], a[1], n), g + n))
                heapq.heappush(cola, (valor + peso * h, len(nodos) - 1))
        if fin is None:
            self.nodos = nodos
            m.recupera_corto(nodos[0][0])
            self.dice("     no llega: %d nodos, lo mas cerca %d, %.0f s" % (k, menor, time.time() - t0))
            return None
        s, j = [], fin[1]
        m.recupera(nodos[j][0])
        while nodos[j][1] is not None:
            s.append(nodos[j][2])
            j = nodos[j][1]
        s = [(d, b) for d, b, q in reversed(s) for _ in range(q)]
        self.t += s
        return len(s), k, time.time() - t0

    # ---------------------------------------------------------------- lo que hay que hacer en cada sala
    def donde(self):
        m = self.m
        return "%2d vidas %2d %3d  llaves %d  %s" % (m.mem[M.VIDAS], m.mem[M.FUERZA], m.w(M.P_FUERZA), m.mem[M.LLAVES],
                                                    "JX %d" % (m.mem[M.EX] - 1) if m.mem[M.EX] else "%02d-%02d" % (m.mem[M.PISO] + 1, m.mem[M.COLUMNA]))

    def trepa(self, cols, y, tope=60):
        """Jean, apoyado en Picot o en algo, en la fila y o mas arriba y entre esas columnas."""
        a, b = cols
        def falta(m):
            x, jy = m.mem[M.X], m.mem[M.Y]
            return max(0, jy - 4 * y) + max(0, 4 * a - x, x - 4 * b) + abs(x - m.mem[M.P_X]) + 0.5 * max(0, m.mem[M.P_Y] - 4 * y - 4) + max(0, jy - m.mem[M.P_Y])
        r = self.busca(lambda m, p: p == M.BUCLE and m.mem[M.POSE] and m.mem[M.Y] <= 4 * y and 4 * a <= m.mem[M.X] <= 4 * b, falta, tope)
        assert r, "no trepa a la fila %d" % y
        self.dice("   trepa a la fila %d: %d vueltas (%d nodos, %.0f s)" % (y, *r))

    def mata(self, quedan, tope=60):
        """Con Picot, de uno en uno, hasta dejar esos bichos."""
        m = self.m

        def vivos(m):
            return [M.BICHOS + 20 * i for i in range(m.mem[M.CUANTOS]) if m.mem[M.BICHOS + 20 * i + 10] < 16 and m.mem[M.BICHOS + 20 * i + 12]]

        def falta(m):
            v = vivos(m)
            return min([6 * m.mem[b + 12] + abs(m.mem[b] - m.mem[M.P_X]) + abs(m.mem[b + 1] - m.mem[M.P_Y]) for b in v] or [0])
        while len(vivos(m)) > quedan:
            n = len(vivos(m))
            self.apura = self.apura_mata
            r = self.busca_con(lambda m, p: p == M.BUCLE and len(vivos(m)) < n, falta, tope, 1, self.cuida)
            self.apura = 1.5
            if not r:
                return
            self.dice("   queda uno menos de %d: %d vueltas (%d nodos, %.0f s)  fuerza %d %d" % (n, *r, m.mem[M.FUERZA], m.w(M.P_FUERZA)))

    def sale(self, por, tope=60, plano=None):
        """Sale de la sala: 1 derecha, 255 izquierda, 254 arriba. Con el plano del piso, por las filas que llevan a la meta."""
        m, de = self.m, self.donde()
        if not m.mem[M.EX]:
            for celdas in PASOS.get((m.mem[M.PISO], m.mem[M.COLUMNA], por), []):
                self.va(celdas, tope)
            for i, (cols, y) in enumerate(TREPA.get((m.mem[M.PISO], m.mem[M.COLUMNA], por), [])):
                if i == 0:
                    self.va([(x, y) for x in range(cols[0], cols[1] + 1)], tope)
                else:
                    self.trepa(cols, y, tope)
        borde = 14 if por == 1 else 0
        solo = not m.mem[M.EX] and (m.mem[M.PISO], m.mem[M.COLUMNA], por) in DELANTE
        if plano:
            c, d = m.mem[M.COLUMNA], {}
            for (x, y), v in plano.d.items():
                if x // 15 == c:
                    d[x % 15, y] = v
            fuera = 15 * c + borde + (1 if por == 1 else -1)
            if 0 <= fuera < 240:
                v = {y: plano.d[fuera, y] for y in range(2, 10) if (fuera, y) in plano.d and (borde, y) in d}
            else:
                v = {y: d[borde, y] for y in range(2, 10) if (borde, y) in d}
            menos = min(v.values())
            filas = [y for y in v if v[y] <= menos + 45]
            if (m.mem[M.PISO], c, por) in FILAS:
                filas = FILAS[m.mem[M.PISO], c, por]
            d = distancias(m, [(borde, y) for y in filas])
        else:
            filas = range(1, 11)
            metas = [(x, 1) for x in range(1, 14)] if por == 254 else [(borde, y) for y in filas]
            d = distancias(m, [p for p in metas if not m.mem[M.CELDAS + 16 * p[1] + p[0]] & 0x80])
        r = self.busca(lambda m, p: p == M.TRANSICION and m.mem[M.HACIA] == por and (por == 254 or m.mem[M.SALIDA_Y] >> 2 in filas)
                       and (not solo or m.mem[M.X] not in (0, 56)),
                       lambda m: lejos(d, m.mem[M.X], m.mem[M.Y]) + suelto(m) + (solo and lejos(d, m.mem[M.P_X], m.mem[M.P_Y]) * 1.5), tope)
        assert r, "no sale por %d de %s" % (por, de)
        assert m.hasta(M.BUCLE) == M.BUCLE
        self.dice("%s -> %-3d %4d vueltas (%d nodos, %.0f s)  %6d" % (de, por, r[0], r[1], r[2], len(self.t)))

    def va(self, celdas, tope):
        """Jean, de pie en una de esas celdas."""
        de = self.donde()
        if celdas[0] == "P":
            d = distancias(self.m, celdas[1:])
            r = self.busca(lambda m, p: p == M.BUCLE and lejos(d, m.mem[M.P_X], m.mem[M.P_Y]) < 2 and m.mem[M.P_ESTADO] in (0x34, 0x35, 0x36),
                           lambda m: lejos(d, m.mem[M.P_X], m.mem[M.P_Y]), tope)
            assert r, "Picot no llega a %s en %s" % (celdas, de)
            self.dice("%s Picot en su sitio: %d vueltas (%d nodos, %.0f s)" % (de, *r))
            return
        d = distancias(self.m, celdas)
        r = self.busca(lambda m, p: p == M.BUCLE and m.mem[M.POSE] and lejos(d, m.mem[M.X], m.mem[M.Y]) < 3 and m.mem[M.ESTADO] != 0x32, lambda m: lejos(d, m.mem[M.X], m.mem[M.Y]) + suelto(m), tope)
        assert r, "no llega a %s en %s" % (celdas, de)
        self.dice("%s en su sitio: %d vueltas (%d nodos, %.0f s)" % (de, *r))

    def coge(self, tope=120, abrir=False):
        """La cosa de la sala: Picot abre la caja, o mata al que la guarda, y Jean la recoge."""
        m, de = self.m, self.donde()
        if m.mem[M.SALA] & 0x80:
            return
        if not m.mem[M.SALA] & 0x40:
            for celdas in ANTES.get((m.mem[M.PISO], m.mem[M.COLUMNA]), []):
                self.va(celdas, tope)
            if m.mem[M.CAJA] == 15:
                g = (m.w(0xECE7) - M.BICHOS) // 20
                a = M.BICHOS + 20 * g

                def cerca(m):
                    return 1.2 * (abs(m.mem[M.P_X] - m.mem[a]) + abs(m.mem[M.P_Y] - m.mem[a + 1])) + 3 * m.mem[a + 12]
            else:
                x, y = m.mem[M.COSA_X] >> 2, m.mem[M.COSA_Y] >> 2
                d = distancias(m, [(x, y)])

                def cerca(m):
                    return lejos(d, m.mem[M.P_X], m.mem[M.P_Y]) + 0.1 * lejos(d, m.mem[M.X], m.mem[M.Y])
            r = m.mem[M.CAJA] == 15 and self.busca_con(lambda m, p: p == M.BUCLE and m.mem[M.SALA] & 0xC0, cerca, tope / 2, 2, 0.1)
            r = r or self.busca(lambda m, p: p == M.BUCLE and m.mem[M.SALA] & 0xC0, cerca, tope)
            assert r, "no abre la caja de %s" % de
            self.dice("%s abierta: %d vueltas (%d nodos, %.0f s)" % (de, *r))
            if abrir and m.mem[M.COSA] not in (4, 5, 6):                # solo estorbaba
                return
        x, y = m.mem[M.COSA_X] >> 2, m.mem[M.COSA_Y] >> 2
        d = distancias(m, [(x, y)])
        r = self.busca(lambda m, p: p == M.VICTORIA or p == M.BUCLE and m.mem[M.SALA] & 0x80, lambda m: lejos(d, m.mem[M.X], m.mem[M.Y]) + suelto(m), tope)
        assert r, "no coge la cosa de %s" % de
        self.dice("%s cogida: %d vueltas (%d nodos, %.0f s)  %6d" % (de, *r, len(self.t)))


# el camino, segun las llaves que se llevan: el piso, y la columna de la siguiente (o la de Marie)
CAMINO = [(0, 5), (1, 5), (3, 12), (4, 11), (5, 6), (6, 11), (7, 7), (8, 6), (9, 10)]
# donde tiene que ponerse Jean antes de abrir la caja, por orden; con una P delante, Picot
ANTES = {(3, 12): [[(x, 7) for x in (10, 11, 12)], [(x, 5) for x in (10, 11, 12)], ["P"] + [(x, 5) for x in (10, 11, 12)]]}
# y por donde ir pasando para salir, por orden
PASOS = {}
# pozos que hay que trepar antes de salir: columnas y filas por las que se va pasando. Se trepa saltando con el boton apretado: Picot sube debajo
TREPA = {(7, 5, 255): [((8, 10), 7), ((6, 10), 6), ((6, 10), 5)],
         (6, 13, 1): [((0, 1), 9), ((0, 3), 7), ((1, 4), 5), ((2, 5), 3), ((4, 7), 2)],
         (6, 13, 255): [((13, 14), 9), ((12, 14), 7), ((11, 14), 5), ((10, 13), 3), ((8, 11), 2)],
         (4, 12, 255): [((12, 14), y) for y in (9, 8, 7, 6, 5, 4, 3)]}
# salidas en las que hay que salir empujando a Picot: asi en la sala siguiente Picot va delante (0x4722, 0x42E4)
DELANTE = set()
# y salidas en las que solo vale una fila
FILAS = {(5, 15, 255): [2]}
MATA = {(5, 0): 2, (5, 12): 1}                                                     # salas donde conviene dejar solo unos pocos bichos antes de nada
POR_LA_DERECHA = set()                                                   # pisos de los que se sale por la derecha aunque este mas lejos
PUERTA = [y for y in range(2, 10) if not (F.ex()[1].valor(0, y) or 0) & 0x80]


class Plano:
    """El piso entero como una sola tira de 240 celdas: lo que falta de cada una hasta la meta, sin contar la gravedad. Una caja cerrada estorba, pero se
    puede abrir."""

    def __init__(self, m, piso, metas=None):
        self.d = {}
        libre, caro = set(), set()
        for c in range(16):
            s, e = F.Sala(piso, c), m.mem[M.SALAS + 16 * piso + c]
            if c == m.mem[M.COLUMNA] and m.mem[M.PISO] == piso and not m.mem[M.EX]:
                e = m.mem[M.SALA]
            for y in range(2, 10):
                for x in range(15):
                    if not (s.valor(x, y) or 0) & 0x80:
                        libre.add((15 * c + x, y))
            if 0 < s.caja < 14 and not e & 0xC0:
                caro.add((15 * c + s.sitio[0], s.sitio[1]))
        metas = metas or [(x, y) for x in ((239,) if piso in POR_LA_DERECHA else (0, 239)) for y in PUERTA if (x, y) in libre]
        self.metas, self.caro = metas, caro
        cola = [(0, q) for q in metas]
        while cola:
            v, q = heapq.heappop(cola)
            if q in self.d:
                continue
            self.d[q] = v
            x, y = q
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if n in libre and n not in self.d:
                    k = 15 if n in caro else 1
                    if n[1] > y:                                        # de n a q se sube: cuesta mas, y por un pozo de una celda casi no se puede
                        k += 1 + 150 * all((a, b) not in libre for a in (x - 1, x + 1) for b in (y,))
                    heapq.heappush(cola, (v + k, n))

    def sigue(self, c, x, y):
        """Desde la celda x, y de la sala c: por donde se sale (o None si la meta esta aqui), y la caja de esta sala que haya que abrir."""
        q = min(((15 * c + a, b) for a in (x, x + 1) for b in (y, y + 1) if a < 15 and (15 * c + a, b) in self.d), key=self.d.get, default=None)
        if q is None:
            return 0, None
        caja = None
        while q[0] // 15 == c and self.d[q]:
            if q in self.caro:
                caja = q
            q = min((n for n in ((q[0] + 1, q[1]), (q[0] - 1, q[1]), (q[0], q[1] + 1), (q[0], q[1] - 1)) if n in self.d), key=self.d.get)
        return (None if q[0] // 15 == c else 1 if q[0] // 15 > c else 255), caja


def juega(j, ruta):
    m, veces, mal = j.m, {}, set()
    while m.z.pc != M.VICTORIA:
        guarda(ruta, j.t)
        piso, col = CAMINO[m.mem[M.LLAVES]]
        c, ex = m.mem[M.COLUMNA], m.mem[M.EX]
        aqui = ex - 2 if ex else m.mem[M.PISO]
        q = (m.mem[M.LLAVES], ex, aqui, c)
        veces[q] = veces.get(q, 0) + 1
        assert veces[q] < 5, "da vueltas en %s" % (q,)
        if ex == 1:
            j.sale(1)
            continue
        if ex and aqui < piso:
            j.sale(254)
            continue
        x, y = m.mem[M.X] >> 2, m.mem[M.Y] >> 2
        s = F.Sala(piso, col)
        meta = [(15 * col + s.sitio[0], s.sitio[1])]
        if ex:                                                         # por el lado que quede mas cerca
            p = Plano(m, piso, meta)
            v = {por: min(p.d.get((x, y), LEJOS) for y in PUERTA) for por, x in ((1, 0), (255, 239))}
            j.dice("   al piso %d: por la izquierda %d celdas, por la derecha %d" % (piso + 1, v[1], v[255]))
            j.sale(min(v, key=v.get))
            continue
        if (aqui, c) in MATA:
            j.mata(MATA[aqui, c])
        elif aqui < 9 and len(F.Sala(aqui, c).guardias) > 2 and m.w(M.P_FUERZA) > 130 and not m.mem[M.VUELA]:
            j.mata(0, 20)                                              # con Picot fuerte, limpiar la sala da mas de lo que cuesta
        falta = {5: m.mem[M.FUERZA] < 46, 6: m.w(M.P_FUERZA) < 200, 4: True}.get(m.mem[M.COSA], False)
        if (aqui, c) not in mal and not m.mem[M.SALA] & 0x80 and m.mem[M.CAJA] and falta:
            try:                                                       # fuerza, de paso
                j.coge(120 if m.mem[M.COSA] == 4 else 40)
            except AssertionError as e:
                j.dice("  ", e)
                mal.add((aqui, c))
        p = Plano(m, aqui, meta if aqui == piso else None)
        por, caja = p.sigue(c, m.mem[M.X] >> 2, m.mem[M.Y] >> 2)
        if por is None and aqui != piso:                               # la puerta del piso
            por = 255 if c == 0 else 1
        if por is None:                                                # aqui esta
            j.coge(200)
            continue
        if caja:
            j.dice("   hay una caja en medio")
            j.coge(120, abrir=True)
            p = Plano(m, aqui, meta if aqui == piso else None)
            por, caja = p.sigue(c, m.mem[M.X] >> 2, m.mem[M.Y] >> 2)
            por = por or (255 if c == 0 else 1)
        assert por, "sin camino desde %s" % j.donde()
        j.sale(por, 75, p)


def prioridad():
    ct.windll.kernel32.SetPriorityClass(ct.windll.kernel32.GetCurrentProcess(), 0x8000)


def main():
    import functools
    di = functools.partial(print, flush=True)
    m = M.Maquina()
    m.enciende()
    m.empieza()
    if sys.argv[1:2] == ["busca"]:
        prioridad()
        ct.memmove(m.cartucho, rapida(), 0x8000)
        j = Jugador(m, di)
        ruta = os.path.join(M.RAIZ, "work", "busca.txt")
        if len(sys.argv) > 2:                                          # sigue una partida a medias
            j.t = lee(sys.argv[2])[:int(sys.argv[3]) if len(sys.argv) > 3 else None]
            repite(m, j.t)
            di("sigue:", j.donde())
        juega(j, ruta)
        guarda(ruta, j.t)
        di("acaba en 0x%04X" % (m.z.pc or 0), len(j.t), "vueltas", ruta)
        return
    r = repite(m, lee(sys.argv[2] if len(sys.argv) > 2 else FICHERO))
    print("acaba en", r if isinstance(r, str) else "0x%04X" % (r or 0), " puntos", m.puntos(), " vidas", m.mem[M.VIDAS], " llaves", m.mem[M.LLAVES], " cuadros", m.cuadro)
    sys.exit(0 if r == M.VICTORIA else 1)


if __name__ == "__main__":
    main()
