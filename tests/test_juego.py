"""El juego ejecutado: hace falta la BIOS de un MSX1 (variable MSX_BIOS) y el Python con PIL. Sin ella, falla."""
import os
import subprocess
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402
import partida as J  # noqa: E402


def en_marcha():
    m = M.Maquina()
    m.enciende()
    m.empieza()
    return m


class Juego(unittest.TestCase):
    def test_lo_dibujado_es_lo_que_pinta_el_cartucho(self):
        """Portada, calle con marcador, 160 salas y 10 salas JX, con la reja de las dos ultimas: 0 puntos distintos."""
        r = subprocess.run([sys.executable, os.path.join(RAIZ, "tools", "coteja.py")], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout)
        self.assertIn("portada: 0 puntos distintos", r.stdout)
        self.assertIn("calle y marcador: 0 puntos distintos", r.stdout)
        self.assertIn("salas iguales: 172, distintas: 0", r.stdout)

    def test_empieza(self):
        m = en_marcha()
        self.assertEqual((m.mem[M.VIDAS], m.mem[M.FUERZA], m.w(M.P_FUERZA), m.mem[M.P_NIVEL], m.mem[M.EX]), (2, 32, 96, 2, 1))

    def test_e_y_f(self):
        m = en_marcha()
        m.pulsa("e", "f")
        m.vueltas(12)
        self.assertEqual((m.mem[M.VIDAS], m.mem[M.FUERZA], m.w(M.P_FUERZA)), (9, 63, 255))

    def test_s_y_v(self):
        m = en_marcha()
        m.pulsa("s", "v")
        m.vueltas(3)
        self.assertEqual(m.mem[M.LLAVES], 8)

    def test_s_mayuscula_cuesta_una_vida(self):
        m = en_marcha()
        m.dir(3)
        self.assertEqual(m.hasta(M.TRANSICION), M.TRANSICION)
        m.pulsa()
        m.hasta(M.BUCLE)
        m.pulsa("shift", "s")
        m.vueltas(4)
        self.assertIn(m.mem[M.ESTADO], (0x3B, 0x3C))
        m.pulsa()
        m.vueltas(60)
        self.assertEqual((m.mem[M.VIDAS], m.mem[M.FUERZA]), (1, 63))

    def test_pausa(self):
        m = en_marcha()
        m.pulsa("borra")
        m.cuadros(20)
        m.pulsa()
        self.assertIsNone(m.hasta(M.BUCLE, tope=600))
        m.pulsa("return")
        m.cuadros(5)
        m.pulsa()
        self.assertEqual(m.hasta(M.BUCLE, tope=600), M.BUCLE)

    def test_sin_picot_se_acaba_aunque_queden_vidas(self):
        m = en_marcha()
        m.pw(M.P_FUERZA, 0)
        self.assertEqual(m.hasta(M.FIN), M.FIN)
        self.assertEqual(m.mem[M.VIDAS], 2)

    def test_en_el_nivel_1_picot_no_hace_caso(self):
        for f, llama in ((63, 0), (64, 1)):
            m = en_marcha()
            m.dir(3)
            m.vueltas(24)
            m.pw(M.P_FUERZA, f)
            m.mem[M.P_NIVEL] = (f >> 6) + 1
            m.pulsa("espacio")
            m.vueltas(3)
            self.assertEqual(m.mem[M.LLAMA], llama)

    def test_la_demostracion(self):
        """Muere en la 08-07 en la vuelta 4.397, con la lista casi acabada."""
        m = M.Maquina()
        m.enciende()
        m.pulsa("espacio")
        m.cuadros(3)
        m.pulsa()
        n = 0
        while m.hasta(M.BUCLE, M.FIN) == M.BUCLE:
            n += 1
        self.assertEqual((n, m.mem[M.PISO] + 1, m.mem[M.COLUMNA], m.puntos()), (4397, 8, 7, 11400))

    def test_la_partida_llega_al_final(self):
        m = en_marcha()
        t = J.lee()
        self.assertEqual(J.repite(m, t), M.VICTORIA)
        self.assertEqual((m.mem[M.LLAVES], m.mem[M.PISO] + 1, m.mem[M.COLUMNA]), (8, 10, 10))

    def test_las_copias_del_juego_en_el_buscador_no_cambian_nada(self):
        """El cartucho parcheado del buscador da las mismas variables, vuelta a vuelta."""
        import ctypes as ct
        m = en_marcha()
        e, o = m.guarda(), []
        for k in range(2):
            m.recupera(e)
            ct.memmove(m.cartucho, F.ROM if k == 0 else J.rapida(), 0x8000)
            q = []
            for d, b in J.lee()[:900]:
                m.dir(d, b)
                J.una(m)
                q.append(bytes(m.mem[M.CELDAS:M.CELDAS + 0xC0]) + bytes(m.mem[M.X:M.Y + 1]) + bytes(m.mem[M.ESTADO:M.LLAMA + 1]) + bytes(m.mem[M.P_X:M.P_Y + 1]) + bytes(m.mem[M.PUNTOS:M.PUNTOS + 5]))
            o.append(q)
        ct.memmove(m.cartucho, F.ROM, 0x8000)
        self.assertEqual(o[0], o[1])


if __name__ == "__main__":
    unittest.main()
