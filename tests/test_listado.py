"""Lo que el reensamblado no puede cazar. Sin numpy ni PIL ni BIOS: solo la ROM y el listado."""
import collections
import hashlib
import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
import sonidos as S  # noqa: E402
from bios import Msx  # noqa: E402


def lee(*r):
    with open(os.path.join(RAIZ, *r), encoding="utf-8") as f:
        return f.read()


ASM, NOTAS = lee("src", "picot.asm"), lee("src", "picot.notes")
INS = [(int(m.group(2), 16), re.sub(r"\s+", " ", m.group(1).strip()), ";" in m.group(3))
       for m in re.finditer(r"^\t(?!def[bwms])([^;\n]+?)\s*;([0-9a-f]{4})(.*)$", ASM, re.M)]
DIR = {a: t for a, t, _ in INS}
DATOS = [(int(a, 16), int(b, 16)) for a, b in re.findall(r"^D 0x([0-9A-F]{4}) 0x([0-9A-F]{4})", NOTAS, re.M)]
SALAS = F.salas()


class Listado(unittest.TestCase):
    def test_la_rom(self):
        self.assertEqual(hashlib.sha256(F.ROM).hexdigest(), "ad253aaf161c554357a190e45148dc235e0817024a1f24a9ebb6f8df81239c4c")
        self.assertEqual((F.ROM[:2], F.W(0x4002), F.B(0x400F)), (b"AB", 0x4010, ord("Z")))

    def test_mitad_comentada(self):
        self.assertEqual(len(INS), 7954)
        self.assertGreaterEqual(sum(c for _, _, c in INS), len(INS) // 2)

    def test_las_llamadas_tienen_nombre(self):
        self.assertEqual(re.findall(r"call (?:n?[zcm],)?L_[0-9A-F]{4}", ASM), [])

    def test_notas_en_su_sitio(self):
        self.assertEqual([a for a in re.findall(r"^[CL] 0x([0-9A-F]{4})", NOTAS, re.M) if int(a, 16) not in DIR], [])

    def test_los_datos_no_se_pisan(self):
        d = sorted(DATOS)
        self.assertTrue(all(b <= c for (_, b), (c, _) in zip(d, d[1:])))
        self.assertFalse([a for a in DIR for x, y in d if x <= a < y])

    def test_ni_rastro_del_molde(self):
        ts = [ASM, NOTAS, lee("Makefile"), lee("LICENSE")] + [lee("tools", n) for n in os.listdir(os.path.join(RAIZ, "tools")) if n.endswith(".py")]
        for t in ts:
            self.assertIsNone(re.search(r"swing|butamaru|protector|hal lab|balgos|\bconsola\b", t, re.I))


class Datos(unittest.TestCase):
    def test_textos(self):
        self.assertEqual([F.texto(a) for a in (0x4542, 0x504D, 0x5052, 0x5057, 0x5155, 0x515C, 0x5165, 0x516E, 0x5174, 0x5182, 0x53C5, 0x53D7, 0x53E3, 0x5523, 0x5528, 0x56E6)],
                         ["COME ON!", "YOU ", "WIN!", "MARIE", "PONYCA", "ITEMS   ", "JEAN  up", "PICOT", "SCORE 0000000", "FLOOR   01-EX", "compuer design by",
                          "Satoru Miki", "Hiroyuki Fujiwara", "GAME", "OVER", "JX"])

    def test_las_160_salas(self):
        self.assertEqual(len(SALAS), 160)
        self.assertEqual(sum(s.plano < 80 for s in SALAS), 81)
        self.assertEqual(sorted(set(range(112)) - {s.plano for s in SALAS}), [0x56, 0x5B, 0x5D, 0x5E, 0x5F, 0x63])

    def test_las_ocho_llaves_y_marie(self):
        self.assertEqual([(s.piso + 1, s.col) for s in SALAS if s.caja and s.cosa >= 8], [(1, 5), (2, 5), (4, 12), (5, 11), (6, 6), (7, 11), (8, 7), (9, 6)])
        self.assertEqual(sorted(s.cosa for s in SALAS if s.caja and s.cosa >= 8), list(range(8, 16)))
        self.assertEqual([(s.piso + 1, s.col, s.caja) for s in SALAS if s.cosa == 7], [(10, 10, 10)])

    def test_una_sola_trampa(self):
        self.assertEqual([(s.piso + 1, s.col) for s in SALAS if 1 <= s.caja <= 6], [(3, 7)])

    def test_las_cosas(self):
        c = collections.Counter(min(s.cosa, 8) for s in SALAS if s.caja >= 7)
        self.assertEqual(c, {1: 11, 2: 2, 3: 2, 4: 7, 5: 24, 6: 22, 7: 1, 8: 8})

    def test_los_bichos(self):
        c = collections.Counter(t for s in SALAS for t, _, _ in s.guardias)
        self.assertEqual(sum(c.values()), 308)
        self.assertEqual([c[t] for t in range(15)], [47, 21, 36, 24, 23, 27, 33, 30, 52, 1, 5, 1, 1, 2, 5])

    def test_la_torre(self):
        """Cada piso da la vuelta por su sala EX, y las EX van en columna: la 1 es la calle."""
        self.assertEqual(F.PUERTAS, [(n, n) for n in range(2, 12)])
        self.assertEqual(F.CONEXION[1], (255, 0, 0, 0))
        for n in range(2, 12):
            self.assertEqual(F.CONEXION[n], (n - 2, n - 2, n + 1 if n < 11 else 0, n - 1 if n > 2 else 0))

    def test_la_demostracion_no_llega_al_final_de_la_lista(self):
        self.assertEqual((F.B(0xABCC), F.B(0xABCD)), (255, 0))
        self.assertEqual(sum(F.B(a) for a in range(0xA8F6, 0xABCE, 2)), 4593)


class Codigo(unittest.TestCase):
    def test_tabla_de_rumbos_sin_uso(self):
        """0x67BA solo se llama desde 0x6752, justo detras de un xor a."""
        self.assertEqual([a for a, t in DIR.items() if t == "call busca_a_jean"], [0x6752])
        self.assertEqual(DIR[0x6751], "xor a")
        self.assertEqual([a for a, t in DIR.items() if "067aah" in t], [0x6828])

    def test_ocho_bytes_que_nadie_lee(self):
        for a in range(0x75DA, 0x75E2):
            self.assertFalse([d for d, t in DIR.items() if "0%04xh" % a in t])

    def test_no_hay_azar(self):
        self.assertFalse([t for t in DIR.values() if t in ("ld a,r", "ld a,i")])

    def test_las_teclas_escondidas(self):
        """Fila 5 con S y V, y fila 3 con E y F, sin ninguna otra."""
        self.assertEqual([DIR[a] for a in (0x4417, 0x441C, 0x4421, 0x4442, 0x4447, 0x444C)],
                         ["ld a,005h", "cp 0f6h", "ld a,008h", "ld a,003h", "cp 0f3h", "ld a,040h"])
        self.assertEqual((0xFF & ~(1 << 0 | 1 << 3), 0xFF & ~(1 << 2 | 1 << 3)), (0xF6, 0xF3))

    def test_numeros(self):
        """0x9726: con ceros delante."""
        for n, q in ((0, "00000"), (12345, "12345"), (65535, "65535"), (7, "00007")):
            m = Msx(F.ROM, 0x4000)
            m.sp, m.hl, m.de, m.c = 0xF000, n, 0xE800, 5
            m.llama(0x9726)
            self.assertEqual(bytes(m.mem[0xE800:0xE806]), q.encode() + b"\0")

    def test_vidas_por_puntos(self):
        """0x5643: a los 200, a los 500 y luego cada 500 (en centenas)."""
        m = Msx(F.ROM, 0x4000)
        m.sp = 0xF000
        m.pw(0xE000, 200) if hasattr(m, "pw") else (m.mem.__setitem__(0xE000, 200), m.mem.__setitem__(0xE001, 0))
        m.mem[0xE008] = 2
        o = []
        for i in range(1, 1601):
            v = m.mem[0xE008]
            m.a = 1
            m.llama(0x5643)
            if m.mem[0xE008] > v:
                o.append(i)
        self.assertEqual(o, [201, 501, 1001, 1501])

    def test_musicas(self):
        self.assertEqual((len(S.musica(0)), len(S.musica(1))), (129, 25))
        self.assertEqual([len(S.sonido(n)) for n in range(6)], [52, 34, 3, 5, 4, 6])


if __name__ == "__main__":
    unittest.main()
