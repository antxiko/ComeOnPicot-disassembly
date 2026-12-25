# Por dentro

## Rehacer la ROM

La imagen no se distribuye. Con la tuya en la raíz como `picot.rom` (32.768 bytes, sha1 `1cf39e12313ff3064353c136262f176a56ab20a6`):

    make comprueba    # el sha256 del volcado
    make              # el listado, el reensamblado byte a byte y las comprobaciones
    make test         # las pruebas (las del juego necesitan gcc y una BIOS de MSX)
    make web          # las páginas, con Jekyll

## Las cifras

| | |
|---|---|
| bytes | 32.768 |
| de ellos, código | 15.329 |
| y datos, con nombre | 17.439 |
| bytes sin identificar | 0 |
| instrucciones | 7.954 |
| instrucciones comentadas | 3.999 (50,3 %) |
| rutinas y etiquetas | 732 |

Parte de los comentarios los pone un programa nuestro, que dice qué variable toca cada instrucción.

La portada, la calle, las 160 salas y las de entre pisos, dibujadas desde la ROM y comparadas con el cartucho ejecutado: **0 puntos distintos en 174 pantallas**, y los 308 enemigos en su sitio. Todo está medido en nuestro emulador, no en un MSX.

## 160 salas en menos de 4 KB

Una sala es una cuadrícula de 15 por 10. Cada celda es una de cuatro cosas: hueco, ladrillo o uno de otros dos bloques que elige la sala. **Dos bits por celda**, 34 bytes por sala.

Hay 160 salas y solo 106 planos distintos: las demás son **el mismo plano visto en un espejo**, o uno que se repite con otro guardián. Un byte por sala dice cuál.

## La pantalla

- El MSX solo enseña cuatro sprites por línea. El juego tiene dos listas y las cambia en cada cuadro: se ven **ocho**, parpadeando.
- La espera entre vueltas descuenta algo por cada enemigo que se mueve. Así el juego va casi igual de deprisa con muchos que con pocos: unas trece vueltas por segundo.

## Primo de Alpha Roid

Las 300 primeras posiciones del programa son las mismas, byte a byte, que en Alpha Roid: el arranque, los mandos y la pantalla. También la tabla de notas. El motor de sonido es otro.

## Las copias

**Sammi** le cambió los nombres de la portada:

![la copia de Sammi](../imagenes/copia_sammi.png)

**Aiuto Pippo**, de dos revistas italianas, es el mismo juego con otro título. *Premi il fuoco per iniziare*, «pulsa fuego para empezar», y la portada no hace caso al mando:

![Aiuto Pippo](../imagenes/copia_aiuto_pippo.png)
