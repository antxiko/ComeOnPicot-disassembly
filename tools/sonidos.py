#!/usr/bin/env python3
"""Las dos musicas, la llamada y los seis sonidos, sacados ejecutando el motor del cartucho (0x9D74) paso a paso. El motor no va en la interrupcion:
da un paso por vuelta del juego, y una vuelta dura 4,7 interrupciones (medido con tools/maquina.py), asi que se sintetiza a ese ritmo.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
from bios import Msx  # noqa: E402

RITMO = 3579545 / (228 * 262) / 4.7                                     # pasos por segundo
SONIDOS = ["sonido_0_final", "sonido_1_jean_cae", "sonido_2_coge", "sonido_3_picot_choca", "sonido_4_golpe", "sonido_5_empuja"]
PEDIDOS, SUENA, CUAL, RESTO, RUEDA, LLAMA = 0xEB74, 0xED28, 0xED29, 0xED2D, 0xEC40, 0xEC2D


class Motor(Msx):
    def __init__(self):
        super().__init__(F.ROM, 0x4000)
        self.escr = []
        self.llama(0x9D03)

    def _bios(self):
        if self.pc == 0x0090:                                           # GICINI
            self.pc = self._pop()
            return
        if self.pc == 0x0093:
            self.escr.append((self.a & 15, self.e))
        super()._bios()

    def paso(self):
        self.escr = []
        self.llama(0x9D74)
        return self.escr


def musica(rueda):
    """Una pasada: hasta que se acaba la voz 0 y la musica vuelve a empezar."""
    m = Motor()
    m.mem[RUEDA] = rueda
    out = [m.paso()]
    while m.mem[CUAL] != 255:
        out.append(m.paso())
        assert len(out) < 5000
    return out


def sonido(n):
    """Las voces que pisa el sonido n: los sonidos 0 y 1, las tres; 2 y 3, la 1 y la 2; 4 y 5, solo la 2 (0x9DEC). Las otras siguen con la musica."""
    m = Motor()
    m.mem[CUAL] = 0
    m.mem[PEDIDOS] = 1 << n
    regs = [r for v in range(n >> 1, 3) for r in (2 * v, 2 * v + 1, 8 + v)]
    out = []
    while not out or any(m.mem[RESTO + i] != 255 for i in range(n >> 1, 3)):
        out.append([x for x in m.paso() if x[0] in regs])
        assert len(out) < 500
    return out


def llamada(pasos=40):
    """Solo la voz 1, que es la que se queda la llamada mientras se aprieta el boton."""
    m = Motor()
    m.mem[CUAL], m.mem[SUENA], m.mem[LLAMA] = 0, 7, 1
    out = []
    for _ in range(pasos):
        out.append([(r, v) for r, v in m.paso() if r in (2, 3, 9)])
    return out


CALLA = [(8, 0), (9, 0), (10, 0)]


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for n, c in [("musica_1_andando", musica(0)), ("musica_2_rodando", musica(1))]:
        assert not ps.sonido_mudo(c), n
        print("%-24s %4d pasos, %5.1f s, y vuelve a empezar" % (n, len(c), len(c) / RITMO), flush=True)
        c = c * max(2, int(30 * RITMO / len(c)))
        ps.a_mp3(ps.sintetiza(c + [CALLA], RITMO, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"), 5 * RITMO, RITMO)
    for n, c in [(SONIDOS[i], sonido(i)) for i in range(6)] + [("llamada", llamada())]:
        assert not ps.sonido_mudo(c), n
        print("%-24s %4d pasos, %5.1f s" % (n, len(c), len(c) / RITMO), flush=True)
        ps.a_mp3(ps.sintetiza(c + [CALLA] * 3, RITMO, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"))


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "work/web")
