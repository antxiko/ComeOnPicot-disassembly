# Come On! Picot - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Come On! Picot** (Pony Canyon, 1986) para MSX, un cartucho de 32 KB.

- **100 %** del binario explicado: 15.329 bytes de código y 17.439 de datos con nombre; ni un byte sin asignar.
- **50,3 %** de las instrucciones comentadas, 732 rutinas y etiquetas.
- El listado reensambla en el volcado **byte a byte** (`make verify`).
- La torre entera, sus 160 salas: [LA TORRE](docs/es/LA-TORRE.md). Dónde está cada cosa y el camino hasta el final: [LA SOLUCIÓN](docs/es/LA-SOLUCION.md).
- Las teclas que dan las ocho llaves, y las que dan fuerza y vidas: [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).
- Cada imagen y cada sonido sale de leer la ROM o de ejecutarla en un MSX emulado por nosotros.

La web: <https://antxiko.github.io/ComeOnPicot-disassembly/es/>
(en inglés: <https://antxiko.github.io/ComeOnPicot-disassembly/>).

## Rehacerlo

La imagen del original no se distribuye. Pon la tuya en la raíz como `picot.rom` (sha1 `1cf39e12...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de sus titulares. La licencia de `LICENSE` cubre solo las herramientas, los comentarios, el análisis y la documentación. Lee [AVISO-LEGAL.md](AVISO-LEGAL.md).
