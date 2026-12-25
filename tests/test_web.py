"""La web, comprobada contra el listado: las cifras de la portada y de Por dentro, y el barrido de
nombres de otros juegos de la serie."""

import os
import re
import subprocess
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))

DOCS = os.path.join(RAIZ, "docs")
ASM = {"picot": os.path.join(RAIZ, "src", "picot.asm")}
FILA = re.compile(r"^\s+def(b|w)\s+([^;]+?)\s*;\s*([0-9a-f]{4})")

OTROS_JUEGOS = (
    "Butamaru", "Pantalon", "Dragon Attack", "Picture Puzzle", "Space Maze", "Super Snake", "Fruit Search",
    "Heavy Boxing", "Pitfall", "Temptations", "Stardust", "Ale Hop", "Colt 36", "Antarctic",
    "Athletic Land", "Monkey Academy", "F-1 Spirit", "Pippols", "Time Pilot", "Frogger", "Super Cobra",
    "Konami's Billiards", "Konami's Mahjong", "Hyper Rally", "Nemesis", "Demonia", "Cabbage", "Hole in One",
    "Casio World Open", "3D Golf", "Konami's Baseball", "Yie Ar Kung-Fu", "King's Valley", "Sky Jaguar", "Mopi Ranger",
    "Descubrimiento", "War in Middle Earth", "Ping Pong", "Konami's Soccer", "Road Fighter", "Hyper Sports", "Hyper Olympic",
    "Goonies", "Knightmare", "Twin Bee", "Penguin Adventure", "Bomber Man", "Circus Charlie", "Comic Bakery",
    "Magical Tree", "King Kong", "Vampire Killer", "Q*bert", "Qbert", "Quarth", "Metal Gear",
    "Space Manbow", "Salamander", "Parodius", "Usas", "Galious", "Goemon", "Hinotori",
    "Shalom", "Rastan", "Dunk Shot", "Pennant", "Game Master", "Synthesizer", "Majutsushi",
    "Sparkie", "Juno First", "Crazy Train", "Pooyan", "Ski Command", "Exciting Baseball", "Exciting Jockey",
    "Pachinko", "Car Fighter", "Ice World", "Shindobaddo", "Sindbad", "Simbad", "Eagle Fighter",
    "Exoide", "Iga Ninpouchou", "Ninpouchou", "Mangetsu", "Koneko", "Moai", "Kenja",
    "Stone of Wisdom", "Seal of Hades", "Hadesu", "Alcazar", "Lupin", "Cagliostro", "Babylon",
    "Malaya", "Higemaru", "Golvellius", "Snatcher", "Elevator", "Uranai", "Super Billiards",
    "Bosconian", "Barunba", "Pac-Man", "Pacman", "Zukkoke", "Yajikita", "Ninja Kun",
    "Ashura", "Koronis", "Rambo", "Psycho World", "Kid Wiz", "Gorby", "Puyo",
    "Eggerland", "XVM", "Disk NG", "SHM", "Douchuuki", "Vaxol", "Choro Q",
    "Trueno", "Crusader", "Tetris", "Mutan Zone", "Nuclear Bowls", "Nyancle", "Quinpl",
    "Uranai", "Mappy", "Rally-X", "Tank Battalion", "Dig Dug", "DigDug", "Druaga",
    "Warp & Warp", "Mini Golf", "Ishtar", "Xevious", "Pac-Mania", "Family Stadium", "Homerun",
    "Pooka", "Fygar", "Galaga", "Galaxian", "King & Balloon", "King &amp; Balloon",
)


def lee_texto(ruta):
    with open(ruta, encoding="utf-8") as f:
        return f.read()


def bytes_de_datos(v):
    """Cuantos bytes salen en filas defb/defw del listado: los DATOS."""
    n = 0
    for ln in lee_texto(ASM[v]).splitlines():
        m = FILA.match(ln)
        if m and int(m.group(3), 16) < 0x10000:
            toks = [t for t in m.group(2).split(",") if t.strip()]
            n += len(toks) * (1 if m.group(1) == "b" else 2)
    return n


def densidad(v):
    return subprocess.run([sys.executable, os.path.join(RAIZ, "tools", "densidad.py"), ASM[v]],
                          capture_output=True, text=True, check=True).stdout


class LasCifras(unittest.TestCase):
    def setUp(self):
        import contenido_web
        self.w = contenido_web

    def test_la_suma_de_bytes_da_el_chip(self):
        self.assertEqual(self.w.CODIGO + self.w.DATOS, self.w.TAM)

    def test_los_datos_de_la_portada_son_los_del_listado(self):
        self.assertEqual(self.w.DATOS, bytes_de_datos("picot"))

    def test_la_densidad_de_la_portada_es_la_del_listado(self):
        s = densidad("picot")
        m = re.search(r"(\d+) instrucciones, (\d+) comentarios", s)
        self.assertEqual((self.w.INSTRUCCIONES, self.w.COMENTARIOS), (int(m.group(1)), int(m.group(2))))
        m = re.search(r"por debajo del 10 %, de (\d+)", s)
        self.assertEqual(self.w.RUTINAS, int(m.group(1)))

    def test_por_dentro_dice_las_cifras(self):
        es = lee_texto(os.path.join(DOCS, "es", "POR-DENTRO.md"))
        en = lee_texto(os.path.join(DOCS, "UNDER-THE-HOOD.md"))
        mil = lambda n, s: f"{n:,}".replace(",", s)   # noqa: E731
        for v in ASM:
            datos = bytes_de_datos(v)
            m = re.search(r"(\d+) instrucciones, (\d+) comentarios, ([\d.]+) %", densidad(v))
            ins, com, pct = int(m.group(1)), int(m.group(2)), m.group(3)
            for n in (self.w.TAM - datos, datos, ins, com):
                self.assertIn(mil(n, "."), es, (v, n))
                self.assertIn(mil(n, ","), en, (v, n))
            self.assertIn(pct.replace(".", ",") + " %", es, v)
            self.assertIn(pct + "%", en, v)

    def test_la_ficha_dice_el_volcado(self):
        for idioma in ("es", "en"):
            ficha = " ".join(self.w.PORTADA[idioma]["ficha"])
            self.assertIn(self.w.SHA1[:8], ficha)


class SinNombresDeOtroJuego(unittest.TestCase):
    def _revisa(self, ruta):
        texto = re.sub(r"data:image/png;base64,[A-Za-z0-9+/=]+", "", lee_texto(ruta))     # una imagen no nombra a nadie
        for juego in OTROS_JUEGOS:
            self.assertNotIn(juego, texto, "%s nombra a %s" % (ruta, juego))

    def test_el_encabezado_de_los_listados(self):
        for v in ASM:
            cabeza = "\n".join(lee_texto(ASM[v]).splitlines()[:30])
            self.assertIn("Come On! Picot", cabeza)
            for juego in OTROS_JUEGOS:
                self.assertNotIn(juego, cabeza)

    def test_la_licencia_los_avisos_y_los_readme(self):
        for fn in ("LICENSE", "README.md", "README.es.md", "AVISO-LEGAL.md", "LEGAL-NOTICE.md", ".recomp.json"):
            self._revisa(os.path.join(RAIZ, fn))
            self.assertIn("Come On! Picot", lee_texto(os.path.join(RAIZ, fn)), fn)

    def test_las_herramientas_no_apuntan_a_otra_rom(self):
        for fn in os.listdir(os.path.join(RAIZ, "tools")):
            if fn.endswith((".py", ".sh", ".tcl")):
                texto = lee_texto(os.path.join(RAIZ, "tools", fn)).lower()
                for rom in re.findall(r"['\"/ ](?!self\.)(\w+)\.rom\b(?!\()", texto):     # F.Rom(v) es la clase de formatos.py
                    self.assertIn(rom, ("picot", "x", "g", "f", "c"), "%s: %s.rom" % (fn, rom))

    def test_la_web_no_nombra_otro_juego(self):
        for raiz, _, ficheros in os.walk(DOCS):
            if "_site" in raiz:
                continue
            for fn in ficheros:
                if fn.endswith((".md", ".html")):
                    self._revisa(os.path.join(raiz, fn))


IMG = re.compile(r"!\[[^\]]*\]\(([^)]+)\)|src=\"([^\"]+)\"")


def recursos(ruta):
    return {(a or b).split("/")[-1] for a, b in IMG.findall(lee_texto(ruta))
            if (a or b).endswith((".png", ".gif"))}


import contenido_web as _w  # noqa: E402
PARES = [(a.replace(".html", ".md"), b.replace(".html", ".md")) for bloque in _w.PAGINAS for a, b, *_ in bloque]


def enlazadas(ruta):
    """Las imagenes enlazadas (las de pinchar para verlas a tamano real)."""
    return {b.split("/")[-1] for _, b in re.findall(r"\]\((\.\./)?imagenes/([^)]+)\)", lee_texto(ruta))}


class LasImagenesYElSonido(unittest.TestCase):
    def test_estan_todas_las_imagenes_que_se_nombran(self):
        for en, es in PARES:
            for ruta in (os.path.join(DOCS, en), os.path.join(DOCS, "es", es)):
                for img in recursos(ruta) | enlazadas(ruta):
                    self.assertTrue(os.path.exists(os.path.join(DOCS, "imagenes", img)), "%s: %s" % (ruta, img))

    def test_los_dos_idiomas_tienen_las_mismas_imagenes(self):
        for en, es in PARES:
            self.assertEqual(recursos(os.path.join(DOCS, en)), recursos(os.path.join(DOCS, "es", es)), en)

    def test_los_mp3_estan_y_se_nombran_en_los_dos_idiomas(self):
        mp3 = sorted(f for f in os.listdir(os.path.join(DOCS, "audio")) if f.endswith(".mp3"))
        self.assertEqual(len(mp3), 9)
        for f in mp3:
            self.assertGreater(os.path.getsize(os.path.join(DOCS, "audio", f)), 1000, f)
            for p in (os.path.join(DOCS, "THE-SOUND.md"), os.path.join(DOCS, "es", "EL-SONIDO.md")):
                self.assertIn(f, lee_texto(p), (p, f))


class LaPortada(unittest.TestCase):
    def test_nada_de_msx1_en_la_portada(self):
        self.assertNotIn("MSX1", lee_texto(os.path.join(RAIZ, "tools", "contenido_web.py")))

    def test_ninguna_marca_sin_rellenar(self):
        for en, es in PARES:
            for ruta in (os.path.join(DOCS, en), os.path.join(DOCS, "es", es)):
                self.assertIsNone(re.search(r"@[A-Z0-9]+@|\{\{", lee_texto(ruta)), ruta)


ETIQUETA = re.compile(r"`([a-z][a-z0-9_]*)`,? \(?(0x[0-9A-F]{4})")


def etiquetas():
    """nombre -> direccion de cada etiqueta del listado (la de la primera instruccion de debajo)."""
    filas = lee_texto(ASM["picot"]).splitlines()
    out = {}
    for i, fila in enumerate(filas):
        m = re.match(r"^([a-z][a-z0-9_]*):", fila)
        if m:
            for sig in filas[i + 1:i + 6]:
                d = re.search(r";([0-9a-f]{4})\b", sig)
                if d and not sig.startswith(";"):
                    out[m.group(1)] = int(d.group(1), 16)
                    break
    return out


class LasDirecciones(unittest.TestCase):
    def test_cada_rutina_nombrada_esta_donde_dice_la_web(self):
        et = etiquetas()
        vistas = 0
        for raiz, _, ficheros in os.walk(DOCS):
            for fn in ficheros:
                if fn.endswith(".md"):
                    for nombre, dire in ETIQUETA.findall(lee_texto(os.path.join(raiz, fn))):
                        if nombre in et:
                            vistas += 1
                            self.assertEqual(et[nombre], int(dire, 16), "%s: %s %s" % (fn, nombre, dire))
        self.assertGreater(vistas, 0)


if __name__ == "__main__":
    unittest.main()
