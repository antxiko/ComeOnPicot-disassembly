#!/usr/bin/env python3
"""EL CONTENIDO de la web de este juego: lo unico que es de este juego. Las cifras las comprueba tests/test_web.py."""

NOMBRE = 'Come On! Picot'
EDITOR = 'Pony Canyon'
ANIO = 1986
REPOSITORIO = 'https://github.com/antxiko/ComeOnPicot-disassembly'
SHA1 = '1cf39e12313ff3064353c136262f176a56ab20a6'
TAM = 32768
CODIGO = 15329
DATOS = 17439
RUTINAS = 732
INSTRUCCIONES = 7954
COMENTARIOS = 3999


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {'es': '<em>Come On! Picot</em> es un juego de Pony Canyon de 1986 para MSX. Todos los derechos sobre el juego siguen siendo de '
       'sus titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen del original no se '
       'distribuye.',
 'en': '<em>Come On! Picot</em> is a 1986 Pony Canyon game for the MSX. All rights in the game remain with their holders. This '
       'is preservation, study and documentation work, and the image of the original is not distributed.'}

PORTADA = {'es': {'titulo': 'Come On! Picot - desensamblado comentado',
        'claim': 'Un ni&ntilde;o, una torre de 160 salas y un bicho redondo que hace lo que quiere hasta que lo llamas. '
                 'Aqu&iacute; est&aacute; <b>la torre entera</b>, d&oacute;nde est&aacute; cada cosa, los quince enemigos y la '
                 'partida acabada. Y sus secretos: <b>dos teclas a la vez dan las ocho llaves</b>, una caja que no se ve, y '
                 '<b>qui&eacute;n era Picot</b>.',
        'ficha': ['&copy; <b>Pony, Inc.</b> 1986',
                  'de <b>Satoru Miki</b> y <b>Hiroyuki Fujiwara</b>',
                  '<b>32 KB</b>',
                  'Volcado <b>1cf39e12...</b>'],
        'aviso': '<b>Aqu&iacute; no hay capturas de otro emulador.</b> Cada imagen sale de <b>los datos de la ROM</b> o de '
                 '<b>ejecutarla</b> en un emulador nuestro. Donde hemos tocado algo para ense&ntilde;arlo, est&aacute; dicho.'},
 'en': {'titulo': 'Come On! Picot - commented disassembly',
        'claim': 'A boy, a tower of 160 rooms and a round creature that does as it pleases until you call it. Here is <b>the '
                 'whole tower</b>, where everything is, the fifteen enemies and the game finished. And its secrets: <b>two keys '
                 'pressed together give all eight keys</b>, a box you cannot see, and <b>who Picot was</b>.',
        'ficha': ['&copy; <b>Pony, Inc.</b> 1986',
                  'by <b>Satoru Miki</b> and <b>Hiroyuki Fujiwara</b>',
                  '<b>32 KB</b>',
                  'Dump <b>1cf39e12...</b>'],
        'aviso': "<b>There are no screenshots from another emulator here.</b> Every picture comes from <b>the ROM's own data</b> "
                 'or from <b>running it</b> on an emulator of ours. Where we changed something to show it, it says so.'}}

PAGINAS = [[('THE-GAME.html',
   'EL-JUEGO.html',
   'The game',
   'El juego',
   'Jean, the two bars and the controls',
   'Jean, las dos barras y los controles'),
  ('PICOT.html', 'PICOT.html', 'Picot', 'Picot', 'calling it, riding it, pushing it', 'llamarlo, montarlo, empujarlo'),
  ('THE-TOWER.html',
   'LA-TORRE.html',
   'The tower',
   'La torre',
   'all ten floors, drawn whole',
   'los diez pisos, dibujados enteros'),
  ('THE-ITEMS.html',
   'LAS-COSAS.html',
   'The items',
   'Las cosas',
   'the eight, and the boxes that hide them',
   'las ocho, y las cajas que las esconden'),
  ('THE-ENEMIES.html',
   'LOS-ENEMIGOS.html',
   'The enemies',
   'Los enemigos',
   'the fifteen, and the blocks that strike',
   'los quince, y los bloques que pegan'),
  ('THE-SOLUTION.html',
   'LA-SOLUCION.html',
   'The solution',
   'La soluci&oacute;n',
   'the whole game and the ending',
   'la partida entera y el final'),
  ('THE-PICTURES.html',
   'LOS-DIBUJOS.html',
   'Pictures and texts',
   'Dibujos y textos',
   'the title, Jean, Picot and every text',
   'la portada, Jean, Picot y todos los textos'),
  ('THE-SOUND.html',
   'EL-SONIDO.html',
   'The sound',
   'El sonido',
   'two tunes, six sounds and the call',
   'dos m&uacute;sicas, seis sonidos y la llamada')],
 [('SECRETS-AND-BUGS.html',
   'SECRETOS-Y-FALLOS.html',
   'Secrets and bugs',
   'Secretos y fallos',
   'the cheats, the invisible box and the unused rooms',
   'las trampas, la caja invisible y las salas sin usar')],
 [('UNDER-THE-HOOD.html',
   'POR-DENTRO.html',
   'Under the hood',
   'Por dentro',
   '160 rooms in 4 KB, the figures and the copies',
   '160 salas en 4 KB, las cifras y las copias')]]

VIEJAS = {}

LOGOTIPO = 'portada.png'
