; ==========================================================================
; Come On! Picot - ROM de 32 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; DATOS cabecera: "AB", INIT en 0x4010 y, en 0x400F, una "Z": la marca con la
;   que el arranque reconoce su propia ranura
;   0x4000..0x4010  (16 bytes)
DATA_cabecera:
	defb 041h,042h	; 4000
	defw 04010h	; 4002  -> arranque
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4004  ...........
	defb 05ah	; 400f

; ======================================================================
; CODIGO 0x4010..0x4178  (360 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ARRANQUE =====
; Come On! Picot, de Pony Canyon (1986). La portada lo firman SATORU MIKI y HIROYUKI FUJIWARA. Jean recorre una torre de diez pisos con Picot, un bicho al que hay que llamar ("COME ON!") para que lo lleve, abra las cajas y pegue a los enemigos.
; El programa sale de un compilador: parametros en A, E, C y HL, biblioteca al final (0xBF6E), saltos a la instruccion siguiente y variables con sitio fijo en 0xE000-0xED61. El arranque, de 0x4010 a 0x4138, es el de Alpha Roid byte a byte, menos la direccion de la interrupcion.
; ----------------------------------------------------------------------
arranque:		; INIT: la BIOS salta aqui
	di			;4010
	ld sp,0f370h		;4011   ; la pila, debajo de las variables de la BIOS
	jp prepara_y_empieza		;4014   ; un salto a la instruccion siguiente
prepara_y_empieza:
	call busca_cartucho		;4017   ; la segunda mitad del cartucho, a la vista
	jp juego		;401a   ; y al juego, que no vuelve
busca_cartucho:		; Busca la ranura del cartucho, la pone tambien de 0x8000 a 0xBFFF y engancha la interrupcion
	ld a,000h		;401d   ; desde la ranura 0
mira_ranura:
	ld e,a			;401f
	ld hl,0fcc1h		;4020   ; EXPTBL: que ranuras estan ampliadas
	ld c,a			;4023
	ld b,000h		;4024
	add hl,bc			;4026
	ld a,(hl)			;4027   ; bit 7: esta lo esta
	cp 080h		;4028
	ld a,e			;402a
	jr nz,ranura_sin_ampliar		;402b   ; si no, una sola lectura
	set 7,a		;402d   ; la marca de ranura ampliada, que piden RDSLT y ENASLT
mira_subranura:
	push af			;402f   ; guarda la ranura que se prueba
	ld hl,0400fh		;4030   ; el byte 0x400F de esa ranura
	call 0000ch		;4033   ; BIOS RDSLT - Reads the value of an address in another slot
	cp 05ah		;4036   ; "Z": la marca en 0x400F; la lleva tambien Alpha Roid
	jr z,cartucho_encontrado		;4038   ; encontrado
	pop af			;403a
	add a,004h		;403b   ; la subranura siguiente
	bit 4,a		;403d   ; hasta cuatro
	jr z,mira_subranura		;403f
	res 7,a		;4041   ; fuera la marca
	res 4,a		;4043   ; y la cuenta de subranuras
	jr ranura_siguiente		;4045
ranura_sin_ampliar:
	push af			;4047
	ld hl,0400fh		;4048   ; el mismo byte 0x400F
	call 0000ch		;404b   ; BIOS RDSLT - Reads the value of an address in another slot
	cp 05ah		;404e   ; la misma marca
	jr z,cartucho_encontrado		;4050
	pop af			;4052
ranura_siguiente:
	inc a			;4053
	bit 2,a		;4054   ; cuatro ranuras y se acabo
	jr z,mira_ranura		;4056
	ei			;4058   ; no ha aparecido: vuelve sin poner la segunda mitad ni enganchar la interrupcion, y el juego sigue igual
	ret			;4059
cartucho_encontrado:
	pop af			;405a
	push af			;405b
	ld hl,08000h		;405c   ; la pagina 2, de 0x8000 a 0xBFFF
	call 00024h		;405f   ; BIOS ENASLT - Switches to specified slot and page definitively | a la misma ranura del cartucho
	ld hl,0fd9fh		;4062   ; H.TIMI: el gancho de la interrupcion
	ld a,0f7h		;4065   ; el codigo de RST 30h: llamar a otra ranura
	di			;4067   ; sin que entre una interrupcion a medias
	ld (hl),a			;4068
	pop af			;4069
	inc hl			;406a   ; detras del RST 30h va la ranura
	ld (hl),a			;406b
	ld de,interrupcion		;406c   ; y la direccion: 0x4166
	inc hl			;406f
	ld (hl),e			;4070
	inc hl			;4071
	ld (hl),d			;4072
	inc hl			;4073
	ld a,0c9h		;4074   ; y un RET
	ld (hl),a			;4076
	ei			;4077
	ret			;4078

; ----------------------------------------------------------------------
; ===== BIBLIOTECA: PANTALLA Y MANDO =====
; ----------------------------------------------------------------------
espera_vdp:		; Unos ciclos para que el VDP coja la direccion
	ex (sp),hl			;4079   ; dos cambios que se anulan: solo gastan tiempo
	ex (sp),hl			;407a
	ret			;407b
pon_registro:		; El valor A, en el registro E del VDP
	di			;407c   ; que no se cruce la interrupcion
	ld b,a			;407d   ; WRTVDP quiere el valor en B y el registro en C
	ld c,e			;407e
	call 00047h		;407f   ; BIOS WRTVDP - Writes data in the VDP-register
	ei			;4082
	ret			;4083
pon_colores:		; Letra A, fondo E y borde C
	ld hl,0f3e9h		;4084
	ld (hl),a			;4087
	ld a,e			;4088
	ld hl,0f3eah		;4089
	ld (hl),a			;408c
	ld a,c			;408d
	ld hl,0f3ebh		;408e
	ld (hl),a			;4091
	ld a,002h		;4092   ; y los aplica, en SCREEN 2
	call 00062h		;4094   ; BIOS CHGCLR - Changes the screen colors
	call pon_screen2		;4097   ; SCREEN 2 en limpio
	ret			;409a
pon_screen2:		; SCREEN 2 en limpio
	ld hl,00000h		;409b   ; toda la VRAM
	ld de,04000h		;409e   ; 16 KB
	ld c,000h		;40a1   ; a cero
	call rellena_vram		;40a3   ; DE bytes de valor C desde HL
	call 0003bh		;40a6   ; BIOS INITIO - Initialises the device
	ld hl,0fcafh		;40a9
	ld a,002h		;40ac
	ld (hl),a			;40ae
	call 00069h		;40af   ; BIOS CLRSPR - Initialises all sprites
	ld a,002h		;40b2   ; SCREEN 2
	call 0005fh		;40b4   ; BIOS CHGMOD - Switches to given screen mode
	call 00072h		;40b7   ; BIOS INIGRP - Switches to SCREEN 2 (high resolution screen with 256*192 pixels) | y otra vez: tres rutinas de la BIOS para lo mismo
	call 0007eh		;40ba   ; BIOS SETGRP - Switches VDP to SCREEN 2 mode
	call 000c3h		;40bd   ; BIOS CLS - Clears the screen
	ret			;40c0
lee_vram:		; El byte HL de la VRAM, en A
	di			;40c1
	ld a,l			;40c2   ; la direccion, byte bajo primero
	out (099h),a		;40c3
	ld a,h			;40c5   ; y el alto, sin el bit 6: para leer
	out (099h),a		;40c6
	call espera_vdp		;40c8   ; unos ciclos para que el VDP coja la direccion
	in a,(098h)		;40cb
	ei			;40cd
	ret			;40ce
escribe_vram:		; E, en la direccion HL de la VRAM
	di			;40cf
	ld a,l			;40d0   ; byte bajo
	out (099h),a		;40d1
	ld a,h			;40d3
	add a,040h		;40d4   ; el bit 6: para escribir
	out (099h),a		;40d6
	call espera_vdp		;40d8   ; unos ciclos para que el VDP coja la direccion
	ld a,e			;40db
	out (098h),a		;40dc
	ei			;40de
	ret			;40df
rellena_vram:		; DE bytes de valor C desde HL
	di			;40e0
	ld a,l			;40e1
	out (099h),a		;40e2
	ld a,h			;40e4
	add a,040h		;40e5   ; para escribir
	out (099h),a		;40e7
	call espera_vdp		;40e9   ; unos ciclos para que el VDP coja la direccion
sigue_rellenando:
	ld a,c			;40ec
	out (098h),a		;40ed
	dec de			;40ef   ; hasta que DE llegue a cero
	ld a,d			;40f0
	or e			;40f1
	jp nz,sigue_rellenando		;40f2
	ei			;40f5
	ret			;40f6
copia_a_vram:		; BC bytes de HL (memoria) a DE (VRAM)
	di			;40f7
	ld a,e			;40f8
	out (099h),a		;40f9
	ld a,d			;40fb
	add a,040h		;40fc   ; para escribir
	out (099h),a		;40fe
	call espera_vdp		;4100   ; unos ciclos para que el VDP coja la direccion
sigue_copiando:
	ld a,(hl)			;4103
	out (098h),a		;4104
	inc hl			;4106
	dec bc			;4107   ; hasta que BC llegue a cero
	ld a,b			;4108
	or c			;4109
	jp nz,sigue_copiando		;410a
	ei			;410d
	ret			;410e
copia_de_vram:		; BC bytes de HL (VRAM) a DE (memoria)
	di			;410f
	ld a,l			;4110   ; sin el bit 6: para leer
	out (099h),a		;4111
	ld a,h			;4113
	out (099h),a		;4114
	call espera_vdp		;4116   ; unos ciclos para que el VDP coja la direccion
sigue_leyendo:
	in a,(098h)		;4119
	ld (de),a			;411b
	inc de			;411c   ; hasta que BC llegue a cero
	dec bc			;411d
	ld a,b			;411e
	or c			;411f
	jp nz,sigue_leyendo		;4120
	ei			;4123
	ret			;4124
lee_direccion:		; Hacia donde se empuja: mando 2, mando 1 o cursores; el primero que marque algo
	ld a,002h		;4125   ; el mando del puerto 2
	call 000d5h		;4127   ; BIOS GTSTCK - Returns the joystick status
	or a			;412a
	ret nz			;412b
	ld a,001h		;412c   ; el del puerto 1
	call 000d5h		;412e   ; BIOS GTSTCK - Returns the joystick status
	or a			;4131
	ret nz			;4132
	ld a,000h		;4133   ; los cursores
	call 000d5h		;4135   ; BIOS GTSTCK - Returns the joystick status
	ret			;4138
lee_boton:		; El boton: mando 2, mando 1 o la barra
	ld a,002h		;4139   ; el boton 1 del mando 2
	call 000d8h		;413b   ; BIOS GTTRIG - Returns current trigger status
	or a			;413e
	ret nz			;413f
	ld a,001h		;4140   ; el boton 1 del mando 1
	call 000d8h		;4142   ; BIOS GTTRIG - Returns current trigger status
	or a			;4145
	ret nz			;4146
	ld a,000h		;4147   ; la barra
	call 000d8h		;4149   ; BIOS GTTRIG - Returns current trigger status
	ret			;414c
calla_psg:		; El PSG, como al encender
	call 00090h		;414d   ; BIOS GICINI - Initialises PSG and sets initial value for the PLAY statement
	ret			;4150
escribe_psg:		; E, en el registro A del PSG
	call 00093h		;4151   ; BIOS WRTPSG - Writes data to PSG-register
	ret			;4154
lee_fila:		; La fila A del teclado
	call 00141h		;4155   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	ret			;4158
ultima_tecla:		; Vacia el almacen del teclado y se queda con la ultima tecla; 0 si no hay
	xor a			;4159
otra_tecla:
	ld e,a			;415a
	call 0009ch		;415b   ; BIOS CHSNS - Tests the status of the keyboard buffer | si queda alguna tecla
	ld a,e			;415e
	ret z			;415f
	call 0009fh		;4160   ; BIOS CHGET - One character input (waiting) | la saca
	jr otra_tecla		;4163
nada:		; Un RET suelto: el juego lo llama una vez, en 0x4195
	ret			;4165
interrupcion:		; Cincuenta o sesenta veces por segundo, llamada por H.TIMI
	di			;4166
	push af			;4167
	push bc			;4168
	push de			;4169
	push hl			;416a
	call cambia_la_tabla_de_sprites		;416b   ; cambia de tabla de sprites: asi se ven ocho por linea, parpadeando
	pop hl			;416e
	pop de			;416f
	pop bc			;4170
	pop af			;4171
	ei			;4172
	ret			;4173
abre_interrupciones:
	ei			;4174
	ret			;4175
cierra_interrupciones:
	di			;4176
	ret			;4177

; ----------------------------------------------------------------------
; DATOS cifras_del_mando: Lo que marca el mando (0 a 8), con la cifra que
;   ocupa esa direccion en un teclado numerico; las tres de abajo dan 5
;   0x4178..0x4181  (9 bytes)
DATA_cifras_del_mando:
	defb 000h,038h,039h,036h,035h,035h,035h,034h,037h	; 4178  .89655547

; ======================================================================
; CODIGO 0x4181..0x41f2  (113 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL JUEGO ENTERO =====
; ----------------------------------------------------------------------
juego:
	call limpia_la_pantalla		;4181   ; la pantalla, en limpio
	ld c,000h		;4184   ; toda la memoria del juego
	ld de,01000h		;4186   ; de 0xE000 a 0xEFFF
	ld hl,0e000h		;4189   ; a cero
	call rellena		;418c   ; DE bytes de valor C desde HL
	call portada		;418f   ; la portada
	call espera_una_tecla		;4192   ; y espera una tecla, o un rato largo
	call nada		;4195   ; un RET suelto: el juego lo llama una vez, en 0x4195
	ld a,001h		;4198   ; lo primero, la demostracion
	ld (0eb6fh),a		;419a   ; si corre la demostracion: 1
otra_partida:
	call limpia_la_pantalla		;419d
	ld e,001h		;41a0   ; el registro 1 del VDP
	ld a,0a2h		;41a2   ; con la pantalla apagada
	call pon_registro		;41a4   ; el valor A, en el registro E del VDP
	call carga_los_dibujos		;41a7   ; los dibujos y los sprites
	call partida_nueva		;41aa   ; las variables de una partida nueva
	call empieza_la_demostracion		;41ad   ; la lista de la demostracion
	call pinta_el_marcador		;41b0   ; el marcador
	call calla		;41b3   ; calla el sonido
	call pinta_la_calle		;41b6   ; la calle, delante de la torre
	ld e,001h		;41b9   ; el registro
	ld a,0e2h		;41bb   ; y a encenderla
	call pon_registro		;41bd   ; el valor A, en el registro E del VDP
otra_sala:
	call coloca_a_los_dos		;41c0   ; Jean y Picot, en la puerta por la que entran
	call juega		;41c3   ; juega hasta que pase algo: 3, cambio de sala; 4, sin vidas; 5, Marie; 6, corta la demostracion
	push af			;41c6
	call calla		;41c7   ; el PSG callado y los tres tonos abiertos
	xor a			;41ca   ; los bichos, fuera de la pantalla
	call pinta_o_quita_todos		;41cb   ; con A = 1 pinta todos los bichos
	pop af			;41ce
	cp 003h		;41cf   ; si no es un cambio de sala, se ha acabado
	jp nz,acaba_la_partida		;41d1
	call entra_en_la_sala		;41d4   ; corre la pantalla a la sala nueva
	ld a,(0e00eh)		;41d7   ; el numero de sala JX, o 0 en un piso
	or a			;41da   ; solo si es una sala JX
	jp z,otra_sala		;41db
	call pinta_la_reja		;41de   ; la reja de las JX 10 y 11
	jp otra_sala		;41e1   ; y otra vuelta
acaba_la_partida:
	cp 004h		;41e4   ; con 5 y con 6 no hay GAME OVER
	jp nz,otra_partida		;41e6
	call game_over		;41e9   ; GAME OVER y espera una tecla: 0 si se ha apretado, 1 si no
	ld (0eb6fh),a		;41ec   ; asi que, sin tecla, vuelve la demostracion; con tecla, otra partida, sin pasar por la portada
	jp otra_partida		;41ef   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS txt_borra: Diez espacios, en dos lineas: borran los letreros del
;   centro del marcador
;   0x41f2..0x41fc  (10 bytes)
DATA_txt_borra:
	defb 020h,020h,020h,020h,000h	; 41f2
	defb 020h,020h,020h,020h,000h	; 41f7

; ======================================================================
; CODIGO 0x41fc..0x4542  (838 bytes)
; ======================================================================


partida_nueva:
	ld a,0f1h		;41fc   ; blanco
	ld (0e002h),a		;41fe   ; el color de "COME ON!": 0xF1
	ld a,(0eb6fh)		;4201   ; si corre la demostracion
	or a			;4204   ; en la demostracion, sin vidas de reserva
	jp z,L_420E		;4205
	ld hl,00000h		;4208
	jp L_4211		;420b
L_420E:
	ld hl,00002h		;420e   ; jugando, dos
L_4211:
	ld a,l			;4211   ; 0 o 2: las vidas
	ld (0e008h),a		;4212   ; guarda las vidas de reserva de Jean
	ld hl,000c8h		;4215   ; la primera vida, a los 200 (20.000 en el marcador)
	ld (0e000h),hl		;4218   ; guarda los puntos de la proxima vida, en centenas
	ld a,020h		;421b   ; media barra de Jean
	ld (0eb70h),a		;421d   ; la fuerza de Jean, hasta 63: 0x20
	ld hl,00060h		;4220   ; 96: nivel 2
	ld (0ec43h),hl		;4223   ; guarda la fuerza de Picot, hasta 255
	ld a,024h		;4226   ; abajo del todo
	ld (0ec26h),a		;4228   ; la y de Jean, en cuartos de celda: 0x24
	ld a,004h		;422b   ; a un paso de la puerta
	ld (0ec25h),a		;422d   ; la x de Jean, en cuartos de celda: 4
	ld hl,00000h		;4230
	ld (0e009h),hl		;4233   ; guarda vueltas que le quedan a la cosa que esta en marcha
	ld a,l			;4236
	ld (0e010h),a		;4237   ; guarda el tercer bloque de la sala, o una especie
	ld (0e00fh),a		;423a   ; guarda el segundo bloque de la sala, o una especie
	ld (0ecf2h),a		;423d   ; guarda cuantos bichos hay en la sala
	ld l,a			;4240
	ld h,000h		;4241
	ld (0eb6ch),hl		;4243   ; guarda los puntos, en centenas
	ld a,l			;4246
	ld (0e043h),a		;4247   ; ninguna llave
	ld (0ec1ch),a		;424a   ; sin volar
	call acaba_la_cosa		;424d   ; el marcador, sin cosa
	ld a,001h		;4250   ; empieza en la sala JX 1, que es la calle (en el marcador, 01-EX)
	ld (0e00eh),a		;4252   ; el numero de sala JX, o 0 en un piso: 1
	ld l,a			;4255   ; el numero de sala JX
	ld h,000h		;4256
	add hl,hl			;4258   ; cuatro bytes por sala JX
	add hl,hl			;4259
	ld bc,046b3h		;425a   ; cuatro bytes por sala JX, de la 0 a la 11: el piso de la izquierda, el de la derecha, la sala JX de arriba y la de abajo
	add hl,bc			;425d
	ld (0e013h),hl		;425e   ; guarda las cuatro salidas de la sala JX
	ld a,080h		;4261   ; sin cosa
	ld (0ec1bh),a		;4263   ; el estado de la sala: 0x80
	ld a,001h		;4266   ; como si entrara por la izquierda
	ld (0e00ch),a		;4268   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba: 1
	ld c,000h		;426b   ; y las 160 salas, sin tocar
	ld de,000a0h		;426d
	ld hl,0eb7bh		;4270   ; 0xEB7B: el estado de cada una
	call rellena		;4273   ; DE bytes de valor C desde HL
	ld c,000h		;4276   ; con que
	ld de,00008h		;4278
	ld hl,0e044h		;427b   ; las ocho llaves
	call rellena		;427e   ; DE bytes de valor C desde HL
	ld c,0f1h		;4281   ; borra lo que quede de GAME OVER o YOU WIN
	push bc			;4283   ; el color, en la pila
	ld c,001h		;4284   ; la fila
	ld e,00dh		;4286   ; columna 13
	ld hl,041f2h		;4288   ; de paso, lo que quede en la fila 1
	call pinta_un_texto		;428b   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;428e   ; fuera los parametros de la pila
	ld c,0f1h		;428f
	push bc			;4291
	ld c,002h		;4292   ; la fila
	ld e,00dh		;4294   ; y en la 2
	ld hl,041f7h		;4296
	call pinta_un_texto		;4299   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;429c   ; fuera los parametros de la pila
	ret			;429d
coloca_a_los_dos:		; Jean y Picot, junto a la puerta por la que han entrado, segun 0xE00C
	ld a,(0e00ch)		;429e   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	inc a			;42a1
	cp 003h		;42a2   ; 0xFF, 0 o 1: por un lado
	jp c,coloca_por_un_lado		;42a4
	ld a,(0e00ch)		;42a7   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	dec a			;42aa
	cp 003h		;42ab   ; arriba o abajo
	jp nc,coloca_al_bajar		;42ad
	ld a,020h		;42b0   ; al bajar, Jean sale a la izquierda del hueco
	ld (0ec25h),a		;42b2   ; la x de Jean, en cuartos de celda: 0x20
	ld a,01ch		;42b5   ; y Picot al lado
	ld (0ec32h),a		;42b7   ; la x de Picot: 0x1C
	jp mira_de_los_dos		;42ba
coloca_al_bajar:
	ld a,014h		;42bd
	ld (0ec25h),a		;42bf   ; la x de Jean, en cuartos de celda: 0x14
	ld a,018h		;42c2
	ld (0ec32h),a		;42c4   ; la x de Picot: 0x18
	jp mira_de_los_dos		;42c7
coloca_por_un_lado:
	ld a,(0e00ch)		;42ca   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	dec a			;42cd
	jp nz,coloca_por_la_derecha		;42ce
	ld a,(0ec25h)		;42d1   ; Jean pegado a la pared: es que ha salido empujando a Picot, y Picot va delante; si no, va detras
	or a			;42d4
	jp z,picot_en_la_pared		;42d5
	xor a			;42d8
	jp guarda_picot_por_la_izquierda		;42d9
picot_en_la_pared:
	ld a,004h		;42dc
guarda_picot_por_la_izquierda:
	ld (0ec32h),a		;42de   ; la x de Picot: 4
	jp mira_de_los_dos		;42e1
coloca_por_la_derecha:
	ld a,(0ec25h)		;42e4   ; la x de Jean, en cuartos de celda
	cp 034h		;42e7   ; mira si es otra cosa que 0x34
	jp nz,picot_en_la_pared_derecha		;42e9
	ld a,038h		;42ec
	jp guarda_picot_por_la_derecha		;42ee
picot_en_la_pared_derecha:
	ld a,034h		;42f1
guarda_picot_por_la_derecha:
	ld (0ec32h),a		;42f3   ; la x de Picot: 0x34
mira_de_los_dos:
	ld a,(0e00ch)		;42f6   ; el bit 7: hacia la izquierda o hacia arriba
	and 080h		;42f9   ; el bit 7
	jp z,mira_a_la_derecha		;42fb
	ld a,034h		;42fe
	jp guarda_la_mira		;4300
mira_a_la_derecha:
	ld a,036h		;4303
guarda_la_mira:
	ld (0ec39h),a		;4305   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha: 0x36
	ld a,(0ec26h)		;4308   ; la y de Jean, en cuartos de celda
	ld (0ec33h),a		;430b   ; guarda la y de Picot
	ld hl,(07442h)		;430e   ; el primer dibujo de estar quieto
	ld (0ec23h),hl		;4311   ; guarda el dibujo de Jean
	ld a,032h		;4314   ; cayendo: si hay suelo, se queda de pie en la vuelta siguiente
	ld (0ec29h),a		;4316   ; el estado de Jean: 0x32
	ld a,034h		;4319
	ld (0ec2ch),a		;431b   ; hacia donde mira o cae Jean: 0x34
	ld a,001h		;431e
	ld (0ec2bh),a		;4320   ; si Jean puede cambiar de estado (0, no): 1
	ld a,032h		;4323   ; y Picot igual
	ld (0ec36h),a		;4325   ; el estado de Picot: 0x32
	ld hl,(074b4h)		;4328   ; el de Picot cayendo
	ld (0ec30h),hl		;432b   ; guarda el dibujo de Picot
	xor a			;432e
	ld (0ec3dh),a		;432f   ; si Jean acaba de caer encima de Picot: a cero
	ld (0ec3bh),a		;4332   ; vueltas que Picot anda por el empujon: a cero
	ld (0ec3ah),a		;4335   ; vueltas que Picot lleva esperando: a cero
	ld (0ec37h),a		;4338   ; el paso de Picot: a cero
	ld (0ec2dh),a		;433b   ; si esta llamando a Picot: a cero
	ld (0ec40h),a		;433e   ; si Picot rueda: a cero
	ld (0ec2ah),a		;4341   ; vueltas que lleva Jean en ese estado: a cero
	ret			;4344
acaba_la_cosa:		; Lo que hacia la cosa que estaba en marcha se acaba
	ld a,(0ec1ch)		;4345   ; si se estaba volando, hay que bajar
	or a			;4348
	jp z,apaga_la_cosa		;4349
	ld a,001h		;434c
	ld (0e006h),a		;434e   ; el vuelo se ha acabado: Jean baja en cuanto quepa encima de Picot: 1
apaga_la_cosa:
	ld a,0ffh		;4351   ; 0xFF: borra el dibujo del marcador
	call pinta_la_cosa		;4353   ; el dibujo de la cosa en "ITEMS"
	xor a			;4356
	ld (0ec1dh),a		;4357   ; los bichos, a la mitad de velocidad: a cero
	ld (0ec1fh),a		;435a   ; Jean, sin que le hagan nada los bichos: a cero
	ld (0ec1eh),a		;435d   ; los bichos, sin perseguir a Jean: a cero
	ret			;4360

; ----------------------------------------------------------------------
; ===== UNA VUELTA DEL JUEGO =====
; ----------------------------------------------------------------------
juega:		; Juega en una sala hasta que pase algo, y vuelve con que ha pasado: 3, 4, 5 o 6
	call pinta_a_jean		;4361   ; pinta a Jean
	call pinta_a_picot_y_bloques		;4364   ; y a Picot
	xor a			;4367
	ld (0e005h),a		;4368   ; el boton: a cero
	ld (0eb6ah),a		;436b   ; hacia donde se empuja, con la cifra del teclado numerico: a cero
vuelta:		; Una vuelta: relojes, Jean, Picot, la cosa, la puerta, los bichos, el teclado y el mando
	xor a			;436e
	ld (0eb6bh),a		;436f   ; una cuenta que nadie lee: a cero
	ld hl,(0e009h)		;4372   ; si hay alguna cosa en marcha
	ld a,l			;4375
	or h			;4376
	jp z,mira_el_vuelo		;4377
	ld hl,(0e009h)		;437a   ; vueltas que le quedan a la cosa que esta en marcha
	dec hl			;437d   ; una vuelta menos
	ld (0e009h),hl		;437e   ; guarda vueltas que le quedan a la cosa que esta en marcha
	ld a,l			;4381
	or h			;4382
	jp nz,mira_el_vuelo		;4383
	call acaba_la_cosa		;4386   ; se acaba
mira_el_vuelo:
	ld a,(0ec1ch)		;4389   ; si se vuela: 1 bajando, 2 subiendo
	or a			;438c   ; mira si es cero
	jp z,mira_a_picot		;438d
	ld a,(0e006h)		;4390   ; el vuelo se ha acabado: Jean baja en cuanto quepa encima de Picot
	or a			;4393   ; mira si es cero
	jp z,esconde_a_picot		;4394
	call monta		;4397   ; si Jean cabe encima de donde estaba Picot
	or a			;439a
	jp z,esconde_a_picot		;439b
	ld a,032h		;439e   ; a caer
	ld (0ec36h),a		;43a0   ; el estado de Picot: 0x32
	ld a,030h		;43a3   ; y montado
	ld (0ec2bh),a		;43a5   ; si Jean puede cambiar de estado (0, no): 0x30
	ld (0ec29h),a		;43a8   ; el estado de Jean: 0x30
	xor a			;43ab
	ld (0ec1ch),a		;43ac   ; si se vuela: 1 bajando, 2 subiendo: a cero
	jp mira_a_picot		;43af
esconde_a_picot:
	ld a,064h		;43b2   ; 0x64: fuera de la pantalla
	ld (0ec33h),a		;43b4   ; la y de Picot: 0x64
	ld (0ec32h),a		;43b7   ; la x de Picot: 0x64
mira_a_picot:
	ld hl,(0ec43h)		;43ba   ; la fuerza de Picot, hasta 255
	ld a,l			;43bd
	or h			;43be
	jp nz,mueve_a_jean		;43bf
	ld a,004h		;43c2   ; Picot sin fuerza: se acaba la partida, queden las vidas que queden
	ret			;43c4
mueve_a_jean:
	call mueve_a_jean_un_paso		;43c5   ; el estado de Jean; 0 si se ha muerto del todo
	or a			;43c8
	jp nz,sigue_la_vuelta		;43c9
	ld a,(0e008h)		;43cc   ; le quedan vidas?
	or a			;43cf
	jp nz,gasta_una_vida		;43d0
	ld a,004h		;43d3   ; no: GAME OVER
	ret			;43d5
gasta_una_vida:
	ld a,(0e003h)		;43d6   ; vuelve a la puerta por la que entro
	ld (0ec25h),a		;43d9   ; guarda la x de Jean, en cuartos de celda
	ld a,(0e004h)		;43dc   ; la y de Jean al entrar en la sala
	ld (0ec26h),a		;43df   ; guarda la y de Jean, en cuartos de celda
	ld hl,0e008h		;43e2   ; las vidas de reserva de Jean
	dec (hl)			;43e5   ; una vida menos
	ld a,03fh		;43e6   ; y la barra de Jean, llena
	call suma_a_jean		;43e8   ; A, con signo, a la fuerza de Jean
	ld a,003h		;43eb   ; como si entrara otra vez en la sala
	ret			;43ed
sigue_la_vuelta:
	call mueve_a_picot		;43ee   ; mueve a Picot y recoge los rombos
	call mira_la_cosa		;43f1   ; la cosa de la sala; 1 si era Marie
	or a			;43f4
	jp z,mira_la_puerta		;43f5
	ld a,005h		;43f8   ; 5: ha ganado
	ret			;43fa
mira_la_puerta:
	call mira_salida		;43fb   ; mira si sale de la sala
	or a			;43fe
	jp z,mueve_bichos_y_espera		;43ff
	ld a,(0ec25h)		;4402   ; se apunta por donde entra en la siguiente, para volver ahi si muere
	ld (0e003h),a		;4405   ; guarda la x de Jean al entrar en la sala
	ld a,(0ec26h)		;4408   ; la y de Jean, en cuartos de celda
	ld (0e004h),a		;440b   ; guarda la y de Jean al entrar en la sala
	ld a,003h		;440e   ; devuelve 3
	ret			;4410
mueve_bichos_y_espera:
	call mueve_los_bichos		;4411   ; los bichos y las chispas
	call sonido_y_espera		;4414   ; el sonido y la espera de la vuelta
	ld a,005h		;4417   ; la fila 5 del teclado: S, T, U, V, W, X, Y, Z
	call lee_fila		;4419   ; la fila A del teclado
	cp 0f6h		;441c   ; TRUCO: solo S y V apretadas
	jp nz,mira_la_s		;441e
	ld a,008h		;4421   ; y ya se llevan las ocho llaves
	ld (0e043h),a		;4423   ; las llaves que se llevan: 8
mira_la_s:
	ld a,(0e012h)		;4426   ; la ultima tecla
	push af			;4429
	cp 053h		;442a   ; "S", en mayuscula: rendirse
	jp nz,mira_e_y_f		;442c
	ld a,(0e00eh)		;442f   ; en la calle no vale
	dec a			;4432
	jp z,mira_e_y_f		;4433
	ld a,03bh		;4436   ; a caerse muerto
	ld (0ec29h),a		;4438   ; el estado de Jean: 0x3B
	xor a			;443b   ; sin fuerza
	ld (0eb70h),a		;443c   ; la fuerza de Jean, hasta 63: a cero
	ld (0ec2bh),a		;443f   ; si Jean puede cambiar de estado (0, no): a cero
mira_e_y_f:
	ld a,003h		;4442   ; la fila 3: C, D, E, F, G, H, I, J
	call lee_fila		;4444   ; la fila A del teclado
	cp 0f3h		;4447   ; TRUCO: solo E y F apretadas
	jp nz,mira_la_pausa		;4449
	ld a,040h		;444c   ; 64 de fuerza para Jean, que ademas gana una vida si ya le sobraba
	call suma_a_jean		;444e   ; A, con signo, a la fuerza de Jean
	ld a,040h		;4451   ; y 64 para Picot, en cada vuelta
	call suma_a_picot		;4453   ; A, con signo, a la fuerza de Picot
mira_la_pausa:
	pop af			;4456
	cp 008h		;4457   ; BS, la tecla de borrar: pausa
	jp nz,guarda_la_tecla		;4459
pausa:		; Hasta que se apriete una tecla
	call ultima_tecla		;445c   ; vacia el almacen del teclado y se queda con la ultima tecla
	ld (0e012h),a		;445f   ; guarda la ultima tecla
	or a			;4462
	jp nz,mira_la_demostracion		;4463
	jp pausa		;4466   ; y otra vuelta
guarda_la_tecla:
	call ultima_tecla		;4469   ; vacia el almacen del teclado y se queda con la ultima tecla
	ld (0e012h),a		;446c   ; guarda la ultima tecla
mira_la_demostracion:
	ld a,(0eb6fh)		;446f   ; si corre la demostracion
	or a			;4472   ; mira si es cero
	jp z,lee_el_mando		;4473
	ld a,(0e012h)		;4476   ; en la demostracion, una tecla
	or a			;4479
	jp nz,corta_la_demostracion		;447a
	call lee_direccion		;447d   ; o el mando
	or a			;4480
	jp z,sigue_la_demostracion		;4481
corta_la_demostracion:
	xor a			;4484
	ld (0eb6fh),a		;4485   ; si corre la demostracion: a cero
	ld a,006h		;4488   ; 6: fuera, y empieza una partida de verdad
	ret			;448a
sigue_la_demostracion:
	call paso_de_la_demostracion		;448b   ; las teclas salen de la lista
	jp cambia_de_estado		;448e
lee_el_mando:
	call lee_direccion		;4491   ; hacia donde se empuja: mando 2, mando 1 o cursores
	ld l,a			;4494
	ld h,000h		;4495
	ld bc,04178h		;4497   ; pasa la direccion a una cifra
	add hl,bc			;449a
	ld a,(hl)			;449b
	ld (0eb6ah),a		;449c   ; guarda hacia donde se empuja, con la cifra del teclado numerico
	call lee_boton		;449f   ; el boton: mando 2, mando 1 o la barra
	ld (0e005h),a		;44a2   ; guarda el boton
cambia_de_estado:
	ld a,(0eb6ah)		;44a5   ; hacia donde se empuja, con la cifra del teclado numerico
	or a			;44a8   ; mira si es cero
	jp z,mira_el_boton		;44a9
	ld a,(0ec2bh)		;44ac   ; Jean esta a medio salto o cayendo: no hace caso
	or a			;44af
	jp z,mira_el_boton		;44b0
	ld a,(0eb6ah)		;44b3   ; hacia donde se empuja, con la cifra del teclado numerico
	cp 037h		;44b6   ; "7", salto a la izquierda
	jp z,mira_el_techo		;44b8
	ld a,(0eb6ah)		;44bb   ; hacia donde se empuja, con la cifra del teclado numerico
	cp 039h		;44be   ; "9", salto a la derecha
	jp nz,pon_el_estado		;44c0
mira_el_techo:
	ld a,(0ec26h)		;44c3   ; la y de Jean, en cuartos de celda
	ld e,a			;44c6   ; la y
	ld a,(0ec25h)		;44c7   ; la x de Jean, en cuartos de celda
	call sin_techo		;44ca   ; si tiene techo encima
	or a			;44cd
	jp nz,pon_el_estado		;44ce   ; si
	ld a,(0eb6ah)		;44d1   ; hacia donde se empuja, con la cifra del teclado numerico
	sub 003h		;44d4   ; el salto se queda en andar: "7" pasa a "4" y "9" a "6"
	ld (0eb6ah),a		;44d6   ; guarda hacia donde se empuja, con la cifra del teclado numerico
pon_el_estado:
	ld hl,0eb6ah		;44d9   ; lo que se empuja es el estado nuevo de Jean
	ld a,(0ec29h)		;44dc   ; el estado de Jean
	cp (hl)			;44df   ; contra hacia donde se empuja, con la cifra del teclado numerico
	jp z,mira_el_boton		;44e0
	ld a,(0eb6ah)		;44e3   ; hacia donde se empuja, con la cifra del teclado numerico
	ld (0ec29h),a		;44e6   ; guarda el estado de Jean
	xor a			;44e9   ; y empieza desde el primer paso
	ld (0ec2ah),a		;44ea   ; vueltas que lleva Jean en ese estado: a cero
mira_el_boton:
	ld a,(0e005h)		;44ed   ; el boton
	or a			;44f0   ; mira si es cero
	jp z,no_llama		;44f1
	ld a,(0ec3bh)		;44f4   ; empujado hace un momento: no se le llama
	or a			;44f7
	jp nz,no_llama		;44f8
	call pegado_a_picot		;44fb   ; pegado a Picot no hace falta llamarlo
	or a			;44fe
	jp nz,no_llama		;44ff   ; si
	ld a,(0ec41h)		;4502   ; en el nivel 1 Picot no hace caso
	cp 002h		;4505   ; mira si es menos de 2
	jp c,no_llama		;4507
	ld a,(0ec40h)		;450a   ; si rueda, el boton lo para
	or a			;450d
	jp z,llama_a_picot		;450e
	xor a			;4511   ; deja de rodar
	ld (0ec40h),a		;4512   ; si Picot rueda: a cero
	ld (0ec37h),a		;4515   ; el paso de Picot: a cero
	ld a,(0ec36h)		;4518   ; a mitad de un salto rodando
	cp 031h		;451b   ; mira si es otra cosa que 0x31
	jp nz,vuelta		;451d
	ld a,(0ec39h)		;4520   ; si no, sigue andando hacia donde iba
	ld (0ec36h),a		;4523   ; guarda el estado de Picot
	jp vuelta		;4526   ; y otra vuelta
llama_a_picot:
	ld a,(0ec2dh)		;4529   ; si esta llamando a Picot
	or a			;452c   ; mira si es cero
	jp nz,vuelta		;452d
	call vuelve_a_picot		;4530   ; lo vuelve hacia Jean
	ld a,001h		;4533   ; "COME ON!"
	ld (0ec2dh),a		;4535   ; si esta llamando a Picot: 1
	jp vuelta		;4538   ; y otra vuelta
no_llama:
	xor a			;453b
	ld (0ec2dh),a		;453c   ; si esta llamando a Picot: a cero
	jp vuelta		;453f   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS txt_come_on: Lo que grita Jean, arriba a la izquierda
;   0x4542..0x454b  (9 bytes)
DATA_txt_come_on:
	defb 043h,04fh,04dh,045h,020h,04fh,04eh,021h,000h	; 4542  COME ON!.

; ======================================================================
; CODIGO 0x454b..0x4695  (330 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== PICOT Y LOS ROMBOS =====
; ----------------------------------------------------------------------
mueve_a_picot:		; Lo que hace Picot en una vuelta, y los rombos que pisa Jean
	ld a,(0ec1ch)		;454b   ; volando?
	or a			;454e
	jp z,anda_picot		;454f
	ld a,(0ec37h)		;4552   ; los dos dibujos del vuelo se turnan
	inc a			;4555
	ld (0ec37h),a		;4556   ; guarda el paso de Picot
	and 001h		;4559
	ld l,a			;455b
	ld h,000h		;455c
	add hl,hl			;455e   ; dos bytes por direccion
	ld bc,074fah		;455f   ; nada y el resplandor
	add hl,bc			;4562
	ld a,(hl)			;4563   ; los dos bytes de la tabla, en HL
	inc hl			;4564
	ld h,(hl)			;4565
	ld l,a			;4566
	ld (0ec30h),hl		;4567   ; guarda el dibujo de Picot
	ld a,(0ec25h)		;456a   ; volando, los dos estan en el mismo sitio
	ld (0ec32h),a		;456d   ; guarda la x de Picot
	ld a,(0ec26h)		;4570   ; la y de Jean, en cuartos de celda
	ld (0ec33h),a		;4573   ; guarda la y de Picot
	xor a			;4576
	ld (0ec2dh),a		;4577   ; si esta llamando a Picot: a cero
	ld a,(0e005h)		;457a   ; con el boton se sube
	or a			;457d
	jp z,baja_volando		;457e
	ld a,(0ec1ch)		;4581   ; si estaba bajando
	dec a			;4584
	jp z,sube_volando		;4585
	ld a,(0ec29h)		;4588   ; ni sube ni cae
	cp 032h		;458b   ; o cayendo
	jp nz,apunta_que_sube		;458d
sube_volando:
	ld a,033h		;4590   ; estado 0x33: hacia arriba
	ld (0ec29h),a		;4592   ; el estado de Jean: 0x33
apunta_que_sube:
	ld a,002h		;4595   ; esta subiendo
	ld (0ec1ch),a		;4597   ; si se vuela: 1 bajando, 2 subiendo: 2
	jp pinta_y_sigue		;459a
baja_volando:
	ld a,001h		;459d   ; esta bajando
	ld (0ec1ch),a		;459f   ; si se vuela: 1 bajando, 2 subiendo: 1
	ld a,(0ec29h)		;45a2   ; el estado de Jean
	cp 033h		;45a5   ; si subia
	jp nz,pinta_y_sigue		;45a7
	ld a,032h		;45aa   ; a caer
	ld (0ec29h),a		;45ac   ; el estado de Jean: 0x32
pinta_y_sigue:
	call pinta_a_picot_y_bloques		;45af   ; los dos sprites de Picot, sus dibujos y los bloques que se mueven
	jp mira_los_rombos		;45b2   ; y los rombos
anda_picot:
	ld a,(0ec2dh)		;45b5   ; si esta llamando a Picot
	or a			;45b8   ; mira si es cero
	jp z,letrero_quieto		;45b9
	ld a,(0e002h)		;45bc   ; el letrero parpadea: blanco y rojo
	xor 070h		;45bf   ; de 0xF1 a 0x81 y al reves
	ld (0e002h),a		;45c1   ; guarda el color de "COME ON!"
	call pegado_a_picot		;45c4   ; al llegar junto a Jean
	or a			;45c7
	jp z,pinta_el_letrero		;45c8   ; no
	xor a			;45cb   ; se acaba la llamada
	ld (0ec2dh),a		;45cc   ; si esta llamando a Picot: a cero
	ld (0ec3ah),a		;45cf   ; vueltas que Picot lleva esperando: a cero
	jp pinta_el_letrero		;45d2
letrero_quieto:
	ld a,0f1h		;45d5
	ld (0e002h),a		;45d7   ; el color de "COME ON!": 0xF1
pinta_el_letrero:
	ld a,(0e002h)		;45da   ; el color va en la pila: es el cuarto parametro
	ld c,a			;45dd
	push bc			;45de
	ld c,000h		;45df   ; arriba a la izquierda
	ld e,001h		;45e1   ; la columna
	ld hl,04542h		;45e3   ; lo que grita Jean, arriba a la izquierda
	call pinta_un_texto		;45e6   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;45e9   ; fuera los parametros de la pila
	ld a,(0ec29h)		;45ea   ; el estado de Jean
	cp 03ah		;45ed   ; Jean lo esta empujando: no se mueve solo
	jp nz,mira_el_empujon		;45ef
	call pinta_a_picot_y_bloques		;45f2   ; los dos sprites de Picot, sus dibujos y los bloques que se mueven
	xor a			;45f5
	ld (0ec3ah),a		;45f6   ; vueltas que Picot lleva esperando: a cero
	jp mira_los_rombos		;45f9
mira_el_empujon:
	ld a,(0ec3bh)		;45fc   ; vueltas que Picot anda por el empujon
	or a			;45ff   ; mira si es cero
	jp z,anda_suelto		;4600
	call paso_de_picot		;4603   ; un paso de Picot
	ld hl,0ec36h		;4606   ; el estado de Picot
	ld a,(0ec3ch)		;4609   ; hacia donde se le ha empujado
	cp (hl)			;460c   ; ha cambiado de direccion
	jp z,gasta_el_empujon		;460d
	xor a			;4610   ; sin aguante
	ld (0ec3bh),a		;4611   ; vueltas que Picot anda por el empujon: a cero
	jp sin_espera		;4614
gasta_el_empujon:
	ld a,(0ec3bh)		;4617   ; vueltas que Picot anda por el empujon
	or a			;461a   ; mira si es cero
	jp z,sin_espera		;461b
	ld hl,0ec3bh		;461e   ; vueltas que Picot anda por el empujon
	dec (hl)			;4621   ; uno menos
sin_espera:
	xor a			;4622
	ld (0ec3ah),a		;4623   ; vueltas que Picot lleva esperando: a cero
	jp mira_los_rombos		;4626
anda_suelto:
	ld a,(0ec3dh)		;4629   ; si Jean acaba de caer encima de Picot
	or a			;462c   ; mira si es cero
	jp nz,mira_los_rombos		;462d
	ld a,(0ec40h)		;4630   ; rodando no espera
	or a			;4633
	jp nz,da_un_paso		;4634
	ld a,(0ec41h)		;4637   ; cuanto espera entre paso y paso
	cp 004h		;463a   ; en el nivel 4 espera menos
	jp nc,sin_paso_de_mas		;463c
	ld hl,00001h		;463f   ; una vuelta mas en los demas
	jp compara_la_espera		;4642
sin_paso_de_mas:
	ld hl,00000h		;4645
compara_la_espera:
	inc hl			;4648
	ex de,hl			;4649   ; a DE, para comparar
	ld hl,0ec3ah		;464a   ; vueltas que Picot lleva esperando
	ld l,(hl)			;464d   ; lo que lleva esperando
	ld h,000h		;464e
	call compara_con_signo		;4650   ; le falta?
	jp c,espera_otra_vuelta		;4653
da_un_paso:
	call paso_de_picot		;4656   ; un paso
	xor a			;4659
	ld (0ec3ah),a		;465a   ; vueltas que Picot lleva esperando: a cero
	ld a,(0ec29h)		;465d   ; Jean va montado
	cp 030h		;4660   ; mira si es otra cosa que 0x30
	jp nz,mira_los_rombos		;4662
	call monta		;4665   ; lo lleva encima
	or a			;4668
	jp nz,mira_los_rombos		;4669
	ld a,035h		;466c   ; no cabe: se queda de pie
	ld (0ec29h),a		;466e   ; el estado de Jean: 0x35
	xor a			;4671
	ld (0ec2ah),a		;4672   ; vueltas que lleva Jean en ese estado: a cero
	jp mira_los_rombos		;4675
espera_otra_vuelta:
	ld hl,0ec3ah		;4678   ; vueltas que Picot lleva esperando
	inc (hl)			;467b   ; uno mas
mira_los_rombos:
	call coge_rombo		;467c   ; coge el rombo que pise Jean
	ret			;467f

; ----------------------------------------------------------------------
; ===== BIBLIOTECA =====
; ----------------------------------------------------------------------
rellena:		; DE bytes de valor C desde HL
	ld a,e			;4680
	or d			;4681
	ret z			;4682
	ld a,c			;4683
	ld (hl),a			;4684
	inc hl			;4685   ; hasta que DE llegue a cero
	dec de			;4686
	jp rellena		;4687   ; y otra vuelta
copia:		; BC bytes de HL a DE
	ld a,c			;468a
	or b			;468b
	ret z			;468c
	ld a,(hl)			;468d
	inc hl			;468e
	ld (de),a			;468f
	inc de			;4690
	dec bc			;4691   ; hasta que BC llegue a cero
	jp copia		;4692   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS hueco_de_arriba: Las quince celdas del techo de una sala JX: 1,
;   abierta. Son tres huecos: columnas 0 a 2, 5 a 7 y 12 a 14
;   0x4695..0x46a4  (15 bytes)
DATA_hueco_de_arriba:
	defb 001h,001h,001h,000h,000h,001h,001h,001h,000h,000h,000h,000h,001h,001h,001h	; 4695  ...............

; ----------------------------------------------------------------------
; DATOS hueco_de_abajo: Las quince del suelo: un hueco, columnas 7 a 10
;   0x46a4..0x46b3  (15 bytes)
DATA_hueco_de_abajo:
	defb 000h,000h,000h,000h,000h,000h,000h,001h,001h,001h,001h,000h,000h,000h,000h	; 46a4  ...............

; ----------------------------------------------------------------------
; DATOS salidas_ex: Cuatro bytes por sala JX, de la 0 a la 11: el piso de la
;   izquierda, el de la derecha, la sala JX de arriba y la de abajo. 255: no
;   se sale
;   0x46b3..0x46e3  (48 bytes)
DATA_salidas_ex:
	defb 000h,000h,000h,000h	; 46b3
	defb 0ffh,000h,000h,000h	; 46b7
	defb 000h,000h,003h,000h	; 46bb
	defb 001h,001h,004h,002h	; 46bf
	defb 002h,002h,005h,003h	; 46c3
	defb 003h,003h,006h,004h	; 46c7
	defb 004h,004h,007h,005h	; 46cb
	defb 005h,005h,008h,006h	; 46cf
	defb 006h,006h,009h,007h	; 46d3
	defb 007h,007h,00ah,008h	; 46d7
	defb 008h,008h,00bh,009h	; 46db
	defb 009h,009h,000h,00ah	; 46df

; ----------------------------------------------------------------------
; DATOS puertas_de_los_pisos: La sala JX que hay a la izquierda y a la derecha
;   de cada piso: la misma a los dos lados, asi que cada piso da la vuelta
;   0x46e3..0x46f7  (20 bytes)
DATA_puertas_de_los_pisos:
	defb 002h,002h	; 46e3
	defb 003h,003h	; 46e5
	defb 004h,004h	; 46e7
	defb 005h,005h	; 46e9
	defb 006h,006h	; 46eb
	defb 007h,007h	; 46ed
	defb 008h,008h	; 46ef
	defb 009h,009h	; 46f1
	defb 00ah,00ah	; 46f3
	defb 00bh,00bh	; 46f5

; ======================================================================
; CODIGO 0x46f7..0x49ae  (695 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== CAMBIO DE SALA =====
; ----------------------------------------------------------------------
mira_salida:		; Mira si Jean sale por un lado, por arriba o por abajo. 0, no; si no, deja en 0xE00C por donde y en 0xE00D-0xE00E a donde
	ld a,(0ec25h)		;46f7   ; la x de Jean, en cuartos de celda
	cp 038h		;46fa   ; la x del borde derecho
	jp nz,no_a_la_derecha		;46fc
	ld a,001h		;46ff
	jp prueba_los_lados		;4701
no_a_la_derecha:
	xor a			;4704
prueba_los_lados:
	ld e,a			;4705   ; E: 1 si esta en el borde derecho
	inc e			;4706   ; las dos sirven solo para mirar si E es cero
	dec e			;4707
	jp z,mira_la_izquierda		;4708
	ld a,(0eb6ah)		;470b   ; hacia donde se empuja, con la cifra del teclado numerico
	cp 036h		;470e   ; empujando hacia fuera
	jp z,sale_por_un_lado		;4710
mira_la_izquierda:
	ld a,(0ec25h)		;4713   ; la x de Jean, en cuartos de celda
	or a			;4716   ; en el borde izquierdo
	jp nz,mira_a_picot_en_el_borde		;4717
	ld a,(0eb6ah)		;471a   ; hacia donde se empuja, con la cifra del teclado numerico
	cp 034h		;471d   ; empujando hacia fuera
	jp z,sale_por_un_lado		;471f
mira_a_picot_en_el_borde:
	ld a,(0ec32h)		;4722   ; tambien se sale empujando a Picot hacia fuera
	cp 038h		;4725   ; mira si es otra cosa que 0x38
	jp nz,picot_no_a_la_derecha		;4727
	ld a,001h		;472a
	jp prueba_a_picot		;472c
picot_no_a_la_derecha:
	xor a			;472f
prueba_a_picot:
	ld e,a			;4730
	inc e			;4731
	dec e			;4732
	jp nz,mira_el_empujon_fuera		;4733
	ld a,(0ec32h)		;4736   ; en el borde izquierdo
	or a			;4739
	jp nz,mira_abajo		;473a
mira_el_empujon_fuera:
	ld a,(0ec29h)		;473d   ; el estado de Jean
	cp 03ah		;4740   ; empujandolo
	jp nz,mira_abajo		;4742
	ld a,(0ec2ah)		;4745   ; vueltas que lleva Jean en ese estado
	cp 002h		;4748   ; en el segundo paso del empujon
	jp nz,mira_abajo		;474a
sale_por_un_lado:
	ld a,e			;474d   ; 1 a la derecha, 255 a la izquierda
	add a,a			;474e
	dec a			;474f
	ld (0e00ch),a		;4750   ; guarda por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	ld a,(0e00eh)		;4753   ; el numero de sala JX, o 0 en un piso
	or a			;4756   ; desde un piso?
	jp z,sale_de_una_sala_del_piso		;4757
	ld c,e			;475a   ; sala JX: el piso de ese lado
	ld b,000h		;475b
	ld hl,(0e013h)		;475d   ; las cuatro salidas de la sala JX
	add hl,bc			;4760
	ld a,(hl)			;4761
	cp 0ffh		;4762   ; 255: la calle no tiene nada a la izquierda
	jp nz,entra_en_el_piso		;4764
	xor a			;4767   ; devuelve 0
	ret			;4768
entra_en_el_piso:
	ld (0e00dh),a		;4769   ; el piso, de 0 a 9: a cero
	xor a			;476c
	ld (0e00eh),a		;476d   ; el numero de sala JX, o 0 en un piso: a cero
	inc e			;4770   ; por la derecha se entra en la columna 0
	dec e			;4771
	jp z,entra_por_el_final		;4772
	xor a			;4775
	jp guarda_la_columna		;4776
entra_por_el_final:
	ld a,00fh		;4779   ; por la izquierda, en la 15
guarda_la_columna:
	ld (0eb6eh),a		;477b   ; la columna de la sala en el piso: 0x0F
	jp ha_salido		;477e
sale_de_una_sala_del_piso:
	ld a,(0eb6eh)		;4781   ; la columna de esta sala
	ld c,a			;4784
	ld b,000h		;4785
	ld hl,0e00dh		;4787   ; el piso, de 0 a 9
	ld l,(hl)			;478a   ; el piso
	ld h,000h		;478b
	add hl,hl			;478d   ; 16 salas por piso
	add hl,hl			;478e
	add hl,hl			;478f
	add hl,hl			;4790
	add hl,bc			;4791
	ld bc,0eb7bh		;4792   ; el estado de la sala que se deja
	add hl,bc			;4795
	ld a,(0ec1bh)		;4796   ; el estado de la sala
	ld (hl),a			;4799   ; se guarda: lo cogido no vuelve
	ld hl,0e00ch		;479a   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	ld a,(0eb6eh)		;479d   ; la columna de la sala en el piso
	add a,(hl)			;47a0   ; una columna mas o menos
	ld (0eb6eh),a		;47a1   ; guarda la columna de la sala en el piso
	cp 010h		;47a4   ; se acaba el piso: a la sala JX
	jp c,ha_salido		;47a6
	ld c,e			;47a9
	ld b,000h		;47aa
	ld hl,0e00dh		;47ac   ; el piso
	ld l,(hl)			;47af
	ld h,000h		;47b0
	add hl,hl			;47b2   ; dos bytes por piso
	add hl,bc			;47b3
	ld bc,046e3h		;47b4   ; la de ese lado
	add hl,bc			;47b7
	ld a,(hl)			;47b8
	ld (0e00eh),a		;47b9   ; guarda el numero de sala JX, o 0 en un piso
	jp ha_salido		;47bc
mira_abajo:
	ld a,(0ec26h)		;47bf   ; la y de Jean, en cuartos de celda
	cp 028h		;47c2   ; por debajo del suelo
	jp nz,mira_arriba		;47c4
	ld a,002h		;47c7   ; 2: hacia abajo
	ld (0e00ch),a		;47c9   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba: 2
	ld hl,(0e013h)		;47cc   ; las cuatro salidas de la sala JX
	inc hl			;47cf   ; el cuarto byte de las salidas
	inc hl			;47d0
	inc hl			;47d1
	ld a,(hl)			;47d2
	ld (0e00eh),a		;47d3   ; guarda el numero de sala JX, o 0 en un piso
	jp ha_salido		;47d6
mira_arriba:
	ld a,(0ec26h)		;47d9   ; la y de Jean, en cuartos de celda
	cp 004h		;47dc   ; por encima del techo
	jp nz,no_sale		;47de
	ld a,0feh		;47e1   ; 254: hacia arriba
	ld (0e00ch),a		;47e3   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba: 0xFE
	ld hl,(0e013h)		;47e6   ; las cuatro salidas de la sala JX
	inc hl			;47e9   ; el tercero
	inc hl			;47ea
	ld a,(hl)			;47eb
	ld (0e00eh),a		;47ec   ; guarda el numero de sala JX, o 0 en un piso
	jp ha_salido		;47ef
no_sale:
	xor a			;47f2   ; devuelve 0
	ret			;47f3
ha_salido:
	ld a,001h		;47f4   ; devuelve 1
	ret			;47f6
corre_en_vertical:		; Cambio entre dos salas JX: borra la que hay fila a fila mientras corre la pantalla
	ld hl,0ffe2h		;47f7   ; 30 bytes de pila, para una fila de caracteres
	add hl,sp			;47fa   ; en la pila
	ld sp,hl			;47fb
	ld a,(0e00ch)		;47fc   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	cp 002h		;47ff   ; hacia abajo o hacia arriba
	jp nz,prepara_hacia_arriba		;4801
	ld a,00ah		;4804   ; la fila 10
	ld (0e01bh),a		;4806   ; la fila donde empieza el cambio: 0x0A
	ld e,001h		;4809   ; hasta la 1
	ld hl,0e01ah		;480b   ; la fila donde acaba el cambio
	ld (hl),e			;480e
	ld a,008h		;480f   ; Jean, arriba
	ld (0ec26h),a		;4811   ; la y de Jean, en cuartos de celda: 8
	ld hl,01881h		;4814   ; la primera fila del campo
	ld (0e023h),hl		;4817   ; guarda la fila de caracteres a la que se copia
	ld bc,00040h		;481a   ; dos filas mas alla
	add hl,bc			;481d
	ld (0e021h),hl		;481e   ; guarda la fila de caracteres de la que se copia
	ld a,001h		;4821
	ld (0e01ch),a		;4823   ; de que fila a que fila se corre: 1
	ld hl,00020h		;4826   ; 32: la fila siguiente
	ld (0e029h),hl		;4829   ; guarda una fila de caracteres mas o menos
	jp vacia_las_rejas		;482c
prepara_hacia_arriba:
	ld a,001h		;482f
	ld (0e01bh),a		;4831   ; la fila donde empieza el cambio: 1
	ld e,00ah		;4834
	ld hl,0e01ah		;4836   ; la fila donde acaba el cambio
	ld (hl),e			;4839
	ld a,024h		;483a   ; Jean, abajo
	ld (0ec26h),a		;483c   ; la y de Jean, en cuartos de celda: 0x24
	ld hl,01ae1h		;483f   ; la ultima fila del campo
	ld (0e023h),hl		;4842   ; guarda la fila de caracteres a la que se copia
	ld bc,0ffc0h		;4845   ; dos filas antes
	add hl,bc			;4848
	ld (0e021h),hl		;4849   ; guarda la fila de caracteres de la que se copia
	ld a,0ffh		;484c
	ld (0e01ch),a		;484e   ; de que fila a que fila se corre: 0xFF
	ld hl,0ffe0h		;4851   ; menos 32
	ld (0e029h),hl		;4854   ; guarda una fila de caracteres mas o menos
vacia_las_rejas:		; Las cuatro celdas de las rejas, sin nada
	xor a			;4857
vacia_otra_reja:
	cp 004h		;4858
	jp nc,empieza_por_la_fila		;485a
	inc a			;485d
	push af			;485e
	dec a			;485f
	ld l,a			;4860
	ld h,000h		;4861
	ld bc,0a895h		;4863   ; las celdas de las rejas
	add hl,bc			;4866
	ld l,(hl)			;4867
	ld h,000h		;4868
	ld bc,0e06ah		;486a   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	add hl,bc			;486d   ; su celda en el mapa
	ld (hl),03ch		;486e   ; hueco
	pop af			;4870
	jp vacia_otra_reja		;4871   ; y otra vuelta
empieza_por_la_fila:
	ld a,e			;4874
	ld (0e018h),a		;4875   ; guarda la fila que se esta moviendo
corre_una_fila:		; Mueve una fila de celdas del mapa y pinta sus caracteres
	push af			;4878
	add a,a			;4879   ; 16 celdas por fila
	add a,a			;487a
	add a,a			;487b
	add a,a			;487c
	ld c,a			;487d
	ld b,000h		;487e
	ld hl,0e06ah		;4880   ; la fila que se rellena
	add hl,bc			;4883
	ld (0e01dh),hl		;4884   ; guarda donde se escribe en el mapa de celdas
	pop af			;4887
	push af			;4888
	ld hl,(0e01ah)		;4889   ; la fila donde acaba el cambio
	cp l			;488c   ; la ultima sale del hueco del techo o del suelo
	jp z,fila_del_borde		;488d
	ld hl,(0e01dh)		;4890   ; donde se escribe en el mapa de celdas
	jp empieza_la_fila		;4893
fila_del_borde:
	ld a,(0e01bh)		;4896   ; la fila donde empieza el cambio
	ld hl,(0e01ch)		;4899   ; de que fila a que fila se corre
	sub l			;489c   ; la de al lado
	add a,a			;489d   ; por 16
	add a,a			;489e
	add a,a			;489f
	add a,a			;48a0
	ld c,a			;48a1
	ld b,000h		;48a2
	ld hl,0e06ah		;48a4   ; y de ahi se copia
	add hl,bc			;48a7
empieza_la_fila:
	ld e,000h		;48a8
otra_celda_de_la_fila:
	ld a,e			;48aa
	cp 00fh		;48ab   ; quince columnas
	jp nc,corre_los_caracteres		;48ad
	ld a,e			;48b0
	ld (0e017h),a		;48b1   ; guarda la columna que se esta moviendo
	push de			;48b4
	ld (0e01fh),hl		;48b5   ; guarda de donde se lee en el mapa de celdas
	ld a,(0e018h)		;48b8   ; la fila que se esta moviendo
	ld hl,(0e01bh)		;48bb   ; la fila donde empieza el cambio
	ld h,l			;48be
	push hl			;48bf
	cp l			;48c0   ; es la fila del borde?
	jp nz,copia_la_celda		;48c1
	ld a,(0e00ch)		;48c4   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	cp 002h		;48c7   ; bajando, la salida de abajo
	jp nz,borde_por_arriba		;48c9
	ld hl,(0e013h)		;48cc   ; las cuatro salidas de la sala JX
	inc hl			;48cf   ; el cuarto byte: si hay sala debajo
	inc hl			;48d0
	inc hl			;48d1
	ld a,(hl)			;48d2
	or a			;48d3
	jp z,borde_macizo_abajo		;48d4
	ld l,e			;48d7
	ld h,000h		;48d8
	ld bc,046a4h		;48da   ; el hueco del suelo
	add hl,bc			;48dd
	ld a,(hl)			;48de
	or a			;48df
	jp z,borde_macizo_abajo		;48e0
	ld a,001h		;48e3   ; hueco
	jp pon_el_borde		;48e5
borde_macizo_abajo:
	xor a			;48e8
	jp pon_el_borde		;48e9
borde_por_arriba:
	ld hl,(0e013h)		;48ec   ; las cuatro salidas de la sala JX
	inc hl			;48ef   ; el tercero: si hay sala encima
	inc hl			;48f0
	ld a,(hl)			;48f1
	or a			;48f2
	jp z,borde_macizo_arriba		;48f3
	ld l,e			;48f6
	ld h,000h		;48f7
	ld bc,04695h		;48f9   ; los huecos del techo
	add hl,bc			;48fc
	ld a,(hl)			;48fd
	or a			;48fe
	jp z,borde_macizo_arriba		;48ff
	ld a,001h		;4902
	jp pon_el_borde		;4904
borde_macizo_arriba:
	xor a			;4907
pon_el_borde:
	or a			;4908   ; 1, hueco
	jp z,muro_del_borde		;4909
	ld a,03ch		;490c   ; 0x3C: hueco
	jp guarda_la_celda		;490e
muro_del_borde:
	ld a,0ach		;4911   ; el bit 7: macizo
	jp guarda_la_celda		;4913
copia_la_celda:
	ld hl,(0e01fh)		;4916   ; de donde se lee en el mapa de celdas
	ld a,(hl)			;4919
guarda_la_celda:
	ld hl,(0e01dh)		;491a   ; donde se escribe en el mapa de celdas
	ld (hl),a			;491d
	cp 03ch		;491e   ; mira si es otra cosa que 0x3C
	jp nz,celda_con_ladrillo		;4920
	ld a,0c0h		;4923   ; el caracter del hueco
	jp pinta_la_celda		;4925
celda_con_ladrillo:
	ld a,0c4h		;4928   ; el del ladrillo
pinta_la_celda:
	ld c,a			;492a
	ld (0e01dh),hl		;492b   ; guarda donde se escribe en el mapa de celdas
	pop af			;492e
	add a,a			;492f   ; dos caracteres por celda
	ld e,a			;4930   ; la fila
	ld a,(0e017h)		;4931   ; la columna que se esta moviendo
	add a,a			;4934
	call pinta_un_bloque		;4935   ; la pinta
	pop de			;4938
	inc e			;4939
	ld hl,(0e01dh)		;493a   ; donde se escribe en el mapa de celdas
	inc hl			;493d
	ld (0e01dh),hl		;493e   ; guarda donde se escribe en el mapa de celdas
	ld hl,(0e01fh)		;4941   ; de donde se lee en el mapa de celdas
	inc hl			;4944
	jp otra_celda_de_la_fila		;4945   ; y otra vuelta
corre_los_caracteres:		; Y, menos en la ultima fila, corre las filas de caracteres que quedan
	pop af			;4948
	ld hl,(0e01bh)		;4949   ; la fila donde empieza el cambio
	cp l			;494c
	jp z,acaba_de_correr		;494d
	ld a,013h		;4950   ; diecinueve, contando la que sobra
	ld (0e019h),a		;4952   ; las filas de caracteres que faltan por correr: 0x13
	ld hl,(0e021h)		;4955   ; la fila de caracteres de la que se copia
	ld (0e025h),hl		;4958   ; guarda la fila de caracteres que se esta leyendo
	ld hl,(0e023h)		;495b   ; la fila de caracteres a la que se copia
corre_otra_fila:
	ld a,(0e019h)		;495e   ; las filas de caracteres que faltan por correr
	dec a			;4961
	ld (0e019h),a		;4962   ; guarda las filas de caracteres que faltan por correr
	or a			;4965
	jp z,fila_de_celdas_siguiente		;4966   ; ninguna fila mas
	ld (0e027h),hl		;4969   ; guarda la fila de caracteres que se esta escribiendo
	push hl			;496c   ; se guardan las dos direcciones
	ld hl,(0e025h)		;496d   ; la fila de caracteres que se esta leyendo
	push hl			;4970
	ld hl,00004h		;4971
	add hl,sp			;4974   ; en la pila
	ex de,hl			;4975
	ld bc,0001eh		;4976   ; treinta caracteres
	pop hl			;4979
	push hl			;497a
	call copia_de_vram		;497b   ; la lee de la VRAM a la pila
	ld hl,(0e027h)		;497e   ; la fila de caracteres que se esta escribiendo
	ex de,hl			;4981
	ld bc,0001eh		;4982
	ld hl,00004h		;4985
	add hl,sp			;4988   ; en la pila
	call copia_a_vram		;4989   ; y la escribe en la de al lado
	pop hl			;498c
	ex de,hl			;498d
	ld hl,(0e029h)		;498e   ; una fila de caracteres mas o menos
	ex de,hl			;4991
	add hl,de			;4992
	ld (0e025h),hl		;4993   ; la fila siguiente, hacia arriba o hacia abajo
	pop hl			;4996
	add hl,de			;4997
	jp corre_otra_fila		;4998   ; y otra vuelta
fila_de_celdas_siguiente:
	ld a,(0e018h)		;499b   ; la fila que se esta moviendo
	ld hl,(0e01ch)		;499e   ; de que fila a que fila se corre
	add a,l			;49a1
	ld (0e018h),a		;49a2   ; guarda la fila que se esta moviendo
	jp corre_una_fila		;49a5   ; y otra vuelta
acaba_de_correr:
	ld hl,0001eh		;49a8   ; devuelve la pila
	add hl,sp			;49ab   ; en la pila
	ld sp,hl			;49ac
	ret			;49ad

; ----------------------------------------------------------------------
; DATOS planos_repetidos: Que plano comun toca: por la columna (bits 0 y 2),
;   mas el piso si la cifra baja del byte de la sala es 15
;   0x49ae..0x49bd  (15 bytes)
DATA_planos_repetidos:
	defb 000h,001h,002h,000h,001h,002h,003h,004h,005h,007h,006h,007h,006h,005h,004h	; 49ae  ...............

; ======================================================================
; CODIGO 0x49bd..0x504d  (1680 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LEE LA SALA =====
; ----------------------------------------------------------------------
busca_la_sala:		; El plano de la sala: 0xE015 la direccion, 0xE00B su byte y 0xEC1B su estado
	call cierra_interrupciones		;49bd
	call pinta_el_piso		;49c0   ; el numero de sala, en el marcador
	ld a,(0e00eh)		;49c3   ; el numero de sala JX, o 0 en un piso
	or a			;49c6   ; mira si es cero
	jp z,sala_de_un_piso		;49c7
	xor a			;49ca   ; las JX no se repiten ni se reflejan
	ld (0e00bh),a		;49cb   ; el byte de la sala en la lista: a cero
	ld hl,075e8h		;49ce   ; todas las JX usan el mismo plano
	ld (0e015h),hl		;49d1   ; guarda el plano de la sala
	ld a,021h		;49d4   ; el ladrillo gris
	ld (0e011h),a		;49d6   ; el bloque del suelo y del techo: 0x21
	ld (0ec20h),a		;49d9   ; el ladrillo de la sala: 0x21
	ld hl,0e00eh		;49dc   ; el numero de sala JX, o 0 en un piso
	ld l,(hl)			;49df
	ld h,000h		;49e0
	add hl,hl			;49e2   ; por 4
	add hl,hl			;49e3
	ld bc,046b3h		;49e4   ; cuatro bytes por sala JX, de la 0 a la 11: el piso de la izquierda, el de la derecha, la sala JX de arriba y la de abajo
	add hl,bc			;49e7
	ld (0e013h),hl		;49e8   ; guarda las cuatro salidas de la sala JX
	jp quita_los_bichos_viejos		;49eb   ; y sin bichos que quitar
sala_de_un_piso:
	ld a,(0eb6eh)		;49ee   ; la columna de la sala en el piso
	ld c,a			;49f1
	ld b,000h		;49f2
	ld hl,0e00dh		;49f4   ; el piso, de 0 a 9
	ld l,(hl)			;49f7
	ld h,000h		;49f8
	add hl,hl			;49fa   ; 16 por piso
	add hl,hl			;49fb
	add hl,hl			;49fc
	add hl,hl			;49fd
	add hl,bc			;49fe   ; mas la columna
	ld bc,0760ah		;49ff   ; la lista de las 160 salas
	add hl,bc			;4a02
	ld a,(hl)			;4a03   ; el byte de la sala
	ld (0e00bh),a		;4a04   ; guarda el byte de la sala en la lista
	ld a,(0e00bh)		;4a07   ; el byte de la sala en la lista
	and 040h		;4a0a   ; el bit 6: un plano de los repetidos
	jp z,plano_propio		;4a0c
	ld a,(0eb6eh)		;4a0f   ; la columna de la sala en el piso
	and 005h		;4a12   ; la columna, bits 0 y 2
	ld b,a			;4a14
	ld a,(0e00bh)		;4a15   ; el byte de la sala en la lista
	and 00fh		;4a18   ; los cuatro bits bajos: que bicho la guarda
	cp 00fh		;4a1a   ; 15, ninguno: y entonces el piso tambien cuenta
	jp z,suma_el_piso		;4a1c
	xor a			;4a1f
	jp busca_el_plano		;4a20
suma_el_piso:
	ld a,(0e00dh)		;4a23   ; el piso, de 0 a 9
busca_el_plano:
	add a,b			;4a26
	ld l,a			;4a27
	ld h,000h		;4a28
	ld bc,049aeh		;4a2a   ; que plano del grupo
	add hl,bc			;4a2d   ; a la tabla
	ld a,(0e00bh)		;4a2e   ; el byte de la sala en la lista
	rrca			;4a31   ; los bits 4 y 5: uno de cuatro grupos de ocho
	and 07fh		;4a32
	and 018h		;4a34
	add a,(hl)			;4a36   ; mas el plano del grupo
	add a,050h		;4a37   ; los repetidos van detras de los 80 propios
	jp direccion_del_plano		;4a39
plano_propio:
	ld a,(0e00bh)		;4a3c   ; el byte de la sala en la lista
	and 007h		;4a3f   ; los bits 0 a 2: cual de los ocho del piso
	ld b,a			;4a41
	ld a,(0e00dh)		;4a42   ; el piso, de 0 a 9
	add a,a			;4a45   ; ocho por piso
	add a,a			;4a46
	add a,a			;4a47
	add a,b			;4a48   ; mas el que toque
direccion_del_plano:
	ld l,a			;4a49   ; por 34 bytes
	ld h,000h		;4a4a
	add hl,hl			;4a4c
	ld c,l			;4a4d   ; por 2
	ld b,h			;4a4e
	add hl,hl			;4a4f   ; por 16
	add hl,hl			;4a50
	add hl,hl			;4a51
	add hl,hl			;4a52
	add hl,bc			;4a53   ; por 34
	ld bc,076aah		;4a54   ; donde empiezan
	add hl,bc			;4a57
	ld (0e015h),hl		;4a58   ; guarda el plano de la sala
	ld a,(0eb6eh)		;4a5b   ; la columna de la sala en el piso
	ld c,a			;4a5e
	ld b,000h		;4a5f
	ld hl,0e00dh		;4a61   ; el piso
	ld l,(hl)			;4a64
	ld h,000h		;4a65
	add hl,hl			;4a67   ; por 16
	add hl,hl			;4a68
	add hl,hl			;4a69
	add hl,hl			;4a6a
	add hl,bc			;4a6b   ; y la columna
	ld bc,0eb7bh		;4a6c   ; el estado de la sala
	add hl,bc			;4a6f
	ld a,(hl)			;4a70   ; su estado
	ld (0ec1bh),a		;4a71   ; guarda el estado de la sala
	ld a,020h		;4a74   ; el ladrillo de los pisos
	ld (0ec20h),a		;4a76   ; el ladrillo de la sala: 0x20
	ld a,021h		;4a79
	ld (0e011h),a		;4a7b   ; el bloque del suelo y del techo: 0x21
quita_los_bichos_viejos:
	xor a			;4a7e
	call pinta_o_quita_todos		;4a7f   ; y los que hubiera, fuera
	ret			;4a82
lee_la_ficha:		; Los cuatro primeros bytes del plano: los dos bloques, la cosa y su sitio
	ld hl,(0e015h)		;4a83   ; el plano de la sala
	ld a,(hl)			;4a86
	ld (0e00fh),a		;4a87   ; el segundo bloque, o una especie
	ld hl,(0e015h)		;4a8a   ; el plano de la sala
	inc hl			;4a8d
	ld a,(hl)			;4a8e
	ld (0e010h),a		;4a8f   ; el tercero
	ld hl,(0e015h)		;4a92   ; el plano de la sala
	inc hl			;4a95
	inc hl			;4a96
	inc hl			;4a97
	ld a,(hl)			;4a98
	and 00fh		;4a99   ; la columna de la cosa
	ld (0eb77h),a		;4a9b   ; guarda la x de la cosa
	ld a,(0e00bh)		;4a9e   ; el bit 7 del byte de la sala: reflejada
	and 080h		;4aa1   ; el bit 7
	jp z,fila_de_la_cosa		;4aa3
	ld hl,0eb77h		;4aa6   ; la x de la cosa
	ld a,00eh		;4aa9   ; catorce menos la columna
	sub (hl)			;4aab   ; menos la x de la cosa
	ld (0eb77h),a		;4aac   ; guarda la x de la cosa
fila_de_la_cosa:
	ld hl,(0e015h)		;4aaf   ; el plano de la sala
	inc hl			;4ab2
	inc hl			;4ab3
	inc hl			;4ab4
	ld a,(hl)			;4ab5
	rrca			;4ab6   ; entre 16
	rrca			;4ab7
	rrca			;4ab8
	rrca			;4ab9
	and 00fh		;4aba   ; la fila
	ld (0eb78h),a		;4abc   ; guarda la y de la cosa
	ld hl,0eb77h		;4abf   ; la x de la cosa
	ld a,(0eb78h)		;4ac2   ; la y de la cosa
	add a,a			;4ac5   ; 16 celdas por fila
	add a,a			;4ac6
	add a,a			;4ac7
	add a,a			;4ac8
	add a,(hl)			;4ac9
	ld (0eb79h),a		;4aca   ; guarda la celda de la cosa
	call carga_los_bloques		;4acd   ; los dibujos de los bloques
	ld a,(0e00bh)		;4ad0   ; el byte de la sala en la lista
	and 040h		;4ad3   ; una sala repetida
	jp z,sin_guardian		;4ad5
	ld a,(0eb79h)		;4ad8   ; la celda de la cosa
	or a			;4adb   ; sin sitio, no hay guardian
	jp z,sin_guardian		;4adc
	ld a,(0e00bh)		;4adf   ; el byte de la sala en la lista
	and 00fh		;4ae2   ; el bicho que la guarda
	jp guarda_el_guardian		;4ae4
sin_guardian:
	ld a,00fh		;4ae7
guarda_el_guardian:
	ld (0e007h),a		;4ae9   ; la especie del guardian de la sala, o 15 si no lo hay: 0x0F
	ret			;4aec
entra_en_la_sala:		; Corre la pantalla y monta la sala nueva
	ld hl,0ffe4h		;4aed   ; 28 bytes de pila, para una fila de caracteres
	add hl,sp			;4af0   ; en la pila
	ld sp,hl			;4af1
	call busca_la_sala		;4af2   ; busca el plano
	ld a,(0e00ch)		;4af5   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	dec a			;4af8   ; hacia la derecha?
	jp nz,mira_si_a_la_izquierda		;4af9
	xor a			;4afc
	ld (0e02bh),a		;4afd   ; la columna de la sala nueva que toca: a cero
	ld a,00eh		;4b00   ; la sala entra por la ultima columna
	ld (0e02dh),a		;4b02   ; la columna de la pantalla por donde entra: 0x0E
	ld hl,01883h		;4b05   ; la pantalla se corre a la izquierda
	ld (0e032h),hl		;4b08   ; guarda a donde se copia la pantalla
	dec hl			;4b0b   ; dos caracteres
	dec hl			;4b0c
	ld (0e034h),hl		;4b0d   ; guarda de donde se copia la pantalla
	jp monta_la_sala		;4b10
mira_si_a_la_izquierda:
	ld a,(0e00ch)		;4b13   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	inc a			;4b16   ; hacia la izquierda?
	jp nz,cambia_en_vertical		;4b17
	ld a,00eh		;4b1a   ; la sala entra por la primera columna
	ld (0e02bh),a		;4b1c   ; la columna de la sala nueva que toca: 0x0E
	xor a			;4b1f
	ld (0e02dh),a		;4b20   ; la columna de la pantalla por donde entra: a cero
	ld hl,01883h		;4b23
	ld (0e034h),hl		;4b26   ; guarda de donde se copia la pantalla
	dec hl			;4b29
	dec hl			;4b2a
	ld (0e032h),hl		;4b2b   ; guarda a donde se copia la pantalla
	jp monta_la_sala		;4b2e
cambia_en_vertical:
	call corre_en_vertical		;4b31   ; cambio entre dos salas JX: borra la que hay fila a fila mientras corre la pantalla
	jp devuelve_la_pila		;4b34
monta_la_sala:
	call lee_la_ficha		;4b37   ; los cuatro primeros bytes del plano: los dos bloques, la cosa y su sitio
	ld a,(0e00ch)		;4b3a   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	add a,a			;4b3d   ; cuatro cuartos de celda por columna
	add a,a			;4b3e
	ld l,a			;4b3f
	ld a,l			;4b40
	ld (0e02eh),a		;4b41   ; guarda cuanto se corren Jean y Picot con la pantalla
	ld a,(0ec25h)		;4b44   ; los dos van con la pantalla
	add a,l			;4b47
	ld (0ec25h),a		;4b48   ; guarda la x de Jean, en cuartos de celda
	ld a,(0ec32h)		;4b4b   ; la x de Picot
	add a,l			;4b4e
	ld (0ec32h),a		;4b4f   ; guarda la x de Picot
	xor a			;4b52
	ld (0ecf2h),a		;4b53   ; cuantos bichos hay en la sala: a cero
	ld hl,0ec45h		;4b56   ; los bichos, desde el primero
	ld (0ece5h),hl		;4b59   ; guarda el bicho que toca
otra_columna:		; Corre la pantalla una columna y pinta la que entra
	ld a,(0e00bh)		;4b5c   ; el byte de la sala en la lista
	and 080h		;4b5f   ; reflejada?
	jp z,columna_directa		;4b61
	ld a,00eh		;4b64   ; empieza por la otra punta
	ld hl,(0e02bh)		;4b66   ; la columna de la sala nueva que toca
	sub l			;4b69
	jp lee_la_columna		;4b6a
columna_directa:
	ld hl,(0e02bh)		;4b6d   ; la columna de la sala nueva que toca
	ld a,l			;4b70
lee_la_columna:
	push hl			;4b71
	ld l,a			;4b72
	ld h,000h		;4b73
	add hl,hl			;4b75
	ex de,hl			;4b76
	ld hl,(0e015h)		;4b77   ; detras de los cuatro bytes de la ficha
	inc hl			;4b7a
	inc hl			;4b7b
	inc hl			;4b7c
	inc hl			;4b7d
	add hl,de			;4b7e
	ld a,(hl)			;4b7f   ; los dieciseis bits de la columna: ocho celdas de dos bits
	inc hl			;4b80
	ld h,(hl)			;4b81
	ld l,a			;4b82
	ld (0e030h),hl		;4b83   ; guarda las dos cifras de cada celda que quedan de la columna
	xor a			;4b86
	ld hl,(0e032h)		;4b87   ; a donde se copia la pantalla
	ld (0e036h),hl		;4b8a   ; guarda la fila que se esta copiando
	ld hl,(0e034h)		;4b8d   ; de donde se copia la pantalla
corre_otra_linea:
	cp 014h		;4b90   ; veinte filas de caracteres
	jp nc,pinta_la_columna		;4b92
	push hl			;4b95
	push af			;4b96
	push hl			;4b97
	ld hl,(0e036h)		;4b98   ; la fila que se esta copiando
	push hl			;4b9b
	ld hl,0000ah		;4b9c
	add hl,sp			;4b9f   ; en la pila
	ex de,hl			;4ba0
	ld bc,0001ch		;4ba1   ; veintiocho caracteres
	pop hl			;4ba4
	ld (0e036h),hl		;4ba5   ; guarda la fila que se esta copiando
	call copia_de_vram		;4ba8   ; de la VRAM a la pila
	pop de			;4bab
	ld bc,0001ch		;4bac
	ld hl,00006h		;4baf
	add hl,sp			;4bb2   ; en la pila
	call copia_a_vram		;4bb3   ; y otra vez a la VRAM, dos mas alla
	pop af			;4bb6
	inc a			;4bb7
	ld hl,(0e036h)		;4bb8   ; la fila que se esta copiando
	ld bc,00020h		;4bbb   ; la fila siguiente
	add hl,bc			;4bbe
	ld (0e036h),hl		;4bbf   ; guarda la fila que se esta copiando
	pop de			;4bc2
	ld hl,00020h		;4bc3
	add hl,de			;4bc6   ; y la de origen
	jp corre_otra_linea		;4bc7   ; y otra vuelta
pinta_la_columna:		; Las diez celdas de la columna: techo, ocho del plano y suelo
	pop bc			;4bca
	ld b,000h		;4bcb
	ld hl,0e07ah		;4bcd   ; la segunda fila de celdas
	add hl,bc			;4bd0
	ld b,c			;4bd1
	push bc			;4bd2
	ld c,001h		;4bd3   ; por la fila 1
otra_celda:
	ld a,c			;4bd5
	cp 00bh		;4bd6   ; hasta la 10
	jp nc,acaba_la_columna		;4bd8   ; ya estan las diez
	ld a,(0e011h)		;4bdb   ; el techo y el suelo
	or 080h		;4bde   ; macizos
	ld (0e02fh),a		;4be0   ; guarda lo que se apunta en el mapa de celdas
	ld e,0f0h		;4be3   ; el caracter del techo
	ld a,c			;4be5
	push af			;4be6
	ld a,c			;4be7
	ld (0e02ch),a		;4be8   ; guarda la fila de celdas que se esta pintando
	pop af			;4beb
	push bc			;4bec
	push hl			;4bed
	dec a			;4bee   ; la 1 es el techo
	jp nz,mira_el_suelo		;4bef
	ld a,(0e00eh)		;4bf2   ; en los pisos no se abre
	or a			;4bf5
	jp z,pinta_la_celda_nueva		;4bf6
	ld hl,(0e013h)		;4bf9   ; la salida de arriba
	inc hl			;4bfc   ; la de arriba
	inc hl			;4bfd
	ld a,(hl)			;4bfe   ; hay sala JX encima?
	or a			;4bff
	jp z,pinta_la_celda_nueva		;4c00
	ld hl,(0e02bh)		;4c03   ; la columna de la sala nueva que toca
	ld h,000h		;4c06
	ld bc,04695h		;4c08   ; los huecos del techo
	add hl,bc			;4c0b
	ld a,(hl)			;4c0c
	or a			;4c0d
	jp z,pinta_la_celda_nueva		;4c0e
	ld a,03ch		;4c11   ; hueco
	ld (0e02fh),a		;4c13   ; lo que se apunta en el mapa de celdas: 0x3C
	ld e,0e0h		;4c16
	jp pinta_la_celda_nueva		;4c18
mira_el_suelo:
	ld a,c			;4c1b
	cp 00ah		;4c1c   ; la 10 es el suelo
	jp nz,celda_del_plano		;4c1e
	ld a,(0e00eh)		;4c21   ; el numero de sala JX, o 0 en un piso
	or a			;4c24   ; mira si es cero
	jp z,pinta_la_celda_nueva		;4c25
	ld hl,(0e013h)		;4c28   ; la salida de abajo
	inc hl			;4c2b   ; la de abajo
	inc hl			;4c2c
	inc hl			;4c2d
	ld a,(hl)			;4c2e   ; hay sala JX debajo?
	or a			;4c2f
	jp z,pinta_la_celda_nueva		;4c30
	ld hl,(0e02bh)		;4c33   ; la columna de la sala nueva que toca
	ld h,000h		;4c36
	ld bc,046a4h		;4c38   ; el hueco del suelo
	add hl,bc			;4c3b
	ld a,(hl)			;4c3c
	or a			;4c3d
	jp z,pinta_la_celda_nueva		;4c3e
	ld a,03ch		;4c41
	ld (0e02fh),a		;4c43   ; lo que se apunta en el mapa de celdas: 0x3C
	ld e,0e0h		;4c46
	jp pinta_la_celda_nueva		;4c48
celda_del_plano:
	ld hl,(0e030h)		;4c4b   ; los dos bits de abajo
	ld a,l			;4c4e
	and 003h		;4c4f   ; los dos bits bajos
	ld e,a			;4c51
	ld a,e			;4c52
	push hl			;4c53
	cp 002h		;4c54   ; un 2: el segundo bloque
	jp nz,mira_el_tercero		;4c56
	ld a,(0e00fh)		;4c59   ; el segundo bloque de la sala, o una especie
	and 080h		;4c5c   ; si no lleva el bit 7, es un bicho
	jp z,pon_un_bicho		;4c5e
mira_el_tercero:
	ld a,e			;4c61
	cp 003h		;4c62   ; un 3: el tercero
	jp nz,mira_el_guardian		;4c64
	ld a,(0e010h)		;4c67   ; el tercer bloque de la sala, o una especie
	and 080h		;4c6a   ; el bit 7
	jp z,pon_un_bicho		;4c6c
mira_el_guardian:
	ld a,(0e00bh)		;4c6f   ; en las salas repetidas
	and 040h		;4c72   ; el bit 6
	jp z,mira_que_bloque		;4c74
	ld a,(0e00bh)		;4c77   ; el byte de la sala en la lista
	and 00fh		;4c7a   ; si tienen guardian
	cp 00fh		;4c7c   ; mira si es 0x0F
	jp z,mira_que_bloque		;4c7e
	ld a,(0eb77h)		;4c81   ; y esta es su celda
	ld hl,(0e02bh)		;4c84   ; la columna de la sala nueva que toca
	cp l			;4c87
	jp nz,mira_que_bloque		;4c88
	ld a,(0eb78h)		;4c8b   ; la y de la cosa
	cp c			;4c8e
	jp nz,mira_que_bloque		;4c8f
pon_un_bicho:		; Un bicho en esta celda
	ld a,(0ecf2h)		;4c92   ; cuantos bichos hay en la sala
	and 001h		;4c95   ; uno a la derecha y otro a la izquierda
	add a,a			;4c97
	dec a			;4c98   ; menos uno
	ld hl,(0ece5h)		;4c99   ; el bicho que toca
	ld bc,00008h		;4c9c   ; hacia donde va
	add hl,bc			;4c9f
	ld (hl),a			;4ca0
	ld a,(0e007h)		;4ca1   ; la especie del guardian
	cp 00fh		;4ca4   ; el guardian va delante de lo que diga el plano
	jp z,especie_del_plano		;4ca6
	ld a,(0e007h)		;4ca9   ; la especie del guardian de la sala, o 15 si no lo hay
	jp guarda_el_bicho		;4cac
especie_del_plano:
	ld a,e			;4caf
	cp 002h		;4cb0
	jp nz,especie_del_tercero		;4cb2
	ld a,(0e00fh)		;4cb5   ; el segundo bloque de la sala, o una especie
	jp guarda_el_bicho		;4cb8
especie_del_tercero:
	ld a,(0e010h)		;4cbb   ; el tercer bloque de la sala, o una especie
guarda_el_bicho:
	ld hl,(0ece5h)		;4cbe   ; el bicho que toca
	ld bc,0000ah		;4cc1   ; la especie
	add hl,bc			;4cc4
	ld (hl),a			;4cc5
	ld a,(0e02bh)		;4cc6   ; la columna de la sala nueva que toca
	add a,a			;4cc9   ; cuatro cuartos de celda
	add a,a			;4cca
	ld hl,(0ece5h)		;4ccb   ; el bicho que toca
	ld (hl),a			;4cce
	ld a,(0e02ch)		;4ccf   ; la fila de celdas que se esta pintando
	add a,a			;4cd2   ; por 4
	add a,a			;4cd3
	ld hl,(0ece5h)		;4cd4   ; el bicho que toca
	inc hl			;4cd7
	ld (hl),a			;4cd8
	ld hl,(0ece5h)		;4cd9   ; el bicho que toca
	ld bc,00014h		;4cdc   ; 20 bytes por bicho
	add hl,bc			;4cdf
	ld (0ece5h),hl		;4ce0   ; guarda el bicho que toca
	ld hl,0ecf2h		;4ce3   ; cuantos bichos hay en la sala
	inc (hl)			;4ce6   ; uno mas
	ld e,03ch		;4ce7   ; la celda, vacia
	ld hl,0e02fh		;4ce9   ; lo que se apunta en el mapa de celdas
	ld (hl),e			;4cec   ; sin macizo
	ld e,0e0h		;4ced
	jp celda_siguiente		;4cef
mira_que_bloque:
	inc e			;4cf2   ; un 0: hueco
	dec e			;4cf3
	jp nz,mira_el_ladrillo		;4cf4
	ld e,03ch		;4cf7
	ld hl,0e02fh		;4cf9   ; lo que se apunta en el mapa de celdas
	ld (hl),e			;4cfc
	ld e,0e0h		;4cfd
	jp celda_siguiente		;4cff
mira_el_ladrillo:
	ld a,e			;4d02   ; un 1: ladrillo
	dec a			;4d03
	jp nz,mira_el_segundo		;4d04
	ld a,(0ec20h)		;4d07   ; el ladrillo de la sala
	or 080h		;4d0a   ; macizo
	ld (0e02fh),a		;4d0c   ; guarda lo que se apunta en el mapa de celdas
	ld e,0e4h		;4d0f
	jp celda_siguiente		;4d11
mira_el_segundo:
	ld a,e			;4d14   ; un 2
	cp 002h		;4d15
	jp nz,pon_el_tercero		;4d17
	ld a,(0e00fh)		;4d1a   ; el segundo bloque de la sala, o una especie
	ld (0e02fh),a		;4d1d   ; guarda lo que se apunta en el mapa de celdas
	ld e,0e8h		;4d20
	jp celda_siguiente		;4d22
pon_el_tercero:
	ld e,0ech		;4d25
	ld a,(0e010h)		;4d27   ; el tercer bloque de la sala, o una especie
	ld (0e02fh),a		;4d2a   ; guarda lo que se apunta en el mapa de celdas
	cp 09eh		;4d2d   ; 0x9E: los rombos
	jp nz,celda_siguiente		;4d2f
	ld a,(0ec1bh)		;4d32   ; ya se han cogido en esta sala
	and 001h		;4d35
	jp z,quedan_rombos		;4d37
	ld a,03ch		;4d3a   ; hueco
	ld (0e02fh),a		;4d3c   ; lo que se apunta en el mapa de celdas: 0x3C
	ld e,0e0h		;4d3f
	jp celda_siguiente		;4d41
quedan_rombos:
	ld a,(0e02fh)		;4d44   ; lo que se apunta en el mapa de celdas
	and 07fh		;4d47   ; sin el bit 7: se pasa por encima
	ld (0e02fh),a		;4d49   ; guarda lo que se apunta en el mapa de celdas
celda_siguiente:
	pop hl			;4d4c
	ld b,002h		;4d4d
	call corre_hl		;4d4f   ; los dos bits siguientes
	ld (0e030h),hl		;4d52   ; guarda las dos cifras de cada celda que quedan de la columna
pinta_la_celda_nueva:
	ld c,e			;4d55   ; el caracter
	ld a,(0e02ch)		;4d56   ; la fila de celdas que se esta pintando
	add a,a			;4d59
	ld e,a			;4d5a   ; en caracteres
	ld a,(0e02dh)		;4d5b   ; la columna de la pantalla por donde entra
	add a,a			;4d5e
	call pinta_un_bloque		;4d5f   ; la pinta
	ld a,(0e02fh)		;4d62   ; y la apunta en el mapa
	pop hl			;4d65
	ld (hl),a			;4d66
	pop bc			;4d67
	inc c			;4d68
	push bc			;4d69
	ld bc,00010h		;4d6a   ; 16: la fila siguiente
	add hl,bc			;4d6d   ; la celda de debajo
	pop bc			;4d6e
	jp otra_celda		;4d6f   ; y otra vuelta
acaba_la_columna:
	pop af			;4d72
	ld hl,(0e02dh)		;4d73   ; era la ultima?
	cp l			;4d76   ; la ultima columna
	jp z,sala_montada		;4d77
	ld a,(0ec25h)		;4d7a   ; Jean se corre con la pantalla
	ld hl,(0e02eh)		;4d7d   ; cuanto se corren Jean y Picot con la pantalla
	sub l			;4d80
	ld (0ec25h),a		;4d81   ; guarda la x de Jean, en cuartos de celda
	push hl			;4d84
	call pinta_a_jean		;4d85   ; sus dos sprites, el del grito y sus dibujos, en las dos tablas
	ld a,(0ec32h)		;4d88   ; y Picot
	pop hl			;4d8b
	sub l			;4d8c
	ld (0ec32h),a		;4d8d   ; guarda la x de Picot
	call pinta_a_picot_y_bloques		;4d90   ; los dos sprites de Picot, sus dibujos y los bloques que se mueven
	ld a,(0e00ch)		;4d93   ; por donde se sale: 1 derecha, 255 izquierda, 2 abajo, 254 arriba
	ld hl,(0e02bh)		;4d96   ; la columna siguiente
	add a,l			;4d99
	ld (0e02bh),a		;4d9a   ; guarda la columna de la sala nueva que toca
	jp otra_columna		;4d9d
sala_montada:
	call cambia_de_juego		;4da0   ; los dibujos nuevos, a su sitio
	call pon_las_chispas		;4da3   ; las chispas, la cosa y los bichos
devuelve_la_pila:
	ld hl,0001ch		;4da6
	add hl,sp			;4da9   ; en la pila
	ld sp,hl			;4daa
	ret			;4dab

; ----------------------------------------------------------------------
; ===== LO QUE HAY EN LA SALA =====
; ----------------------------------------------------------------------
pon_las_chispas:		; Un bloque de 0x80 a 0x93 suelta una chispa: se busca cada uno y se apunta como un bicho mas
	ld e,002h		;4dac   ; desde la fila 2
otra_fila_de_bloques:
	ld a,e			;4dae
	cp 00ah		;4daf   ; hasta la 9
	jp nc,quita_las_marcas		;4db1
	ld l,000h		;4db4
	ld a,l			;4db6
	ld (0e038h),a		;4db7   ; guarda la columna que se mira
otro_bloque:
	ld a,l			;4dba
	cp 00fh		;4dbb   ; quince columnas
	jp nc,fila_siguiente_de_bloques		;4dbd
	ld a,e			;4dc0
	add a,a			;4dc1   ; por 16
	add a,a			;4dc2
	add a,a			;4dc3
	add a,a			;4dc4
	add a,l			;4dc5   ; mas la columna
	ld c,a			;4dc6
	ld b,000h		;4dc7
	ld hl,0e06ah		;4dc9   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	add hl,bc			;4dcc   ; su celda
	ld (0e03ah),hl		;4dcd   ; guarda la celda que se mira
	ld a,(hl)			;4dd0   ; el bloque
	and 07fh		;4dd1
	push de			;4dd3
	cp 014h		;4dd4   ; 0x14 en adelante no sueltan nada
	jp nc,bloque_siguiente		;4dd6
	ld (0e039h),a		;4dd9   ; guarda el numero de bloque que hay en la celda
	push af			;4ddc
	add a,010h		;4ddd   ; su especie: 0x10 mas el bloque
	ld hl,(0ece5h)		;4ddf   ; el bicho que toca
	ld bc,0000ah		;4de2   ; la especie
	add hl,bc			;4de5
	ld (hl),a			;4de6
	ld a,e			;4de7   ; la fila, por 4
	add a,a			;4de8   ; por 4
	add a,a			;4de9
	ld d,a			;4dea
	ld hl,(0ece5h)		;4deb   ; el bicho que toca
	inc hl			;4dee
	ld (hl),d			;4def
	ld hl,(0e039h)		;4df0   ; el numero de bloque que hay en la celda
	ld h,000h		;4df3
	push hl			;4df5
	ld bc,075c6h		;4df6   ; hacia donde sale en y
	add hl,bc			;4df9
	ld a,(hl)			;4dfa   ; cuanto en y
	add a,a			;4dfb
	add a,d			;4dfc
	ld e,a			;4dfd
	pop hl			;4dfe
	ld h,000h		;4dff
	ld bc,075b2h		;4e01   ; y en x
	add hl,bc			;4e04
	ld a,(hl)			;4e05   ; cuanto en x
	add a,a			;4e06   ; por 4
	add a,a			;4e07
	ld b,a			;4e08
	ld hl,(0e038h)		;4e09   ; la columna que se mira
	ld a,l			;4e0c   ; la columna, por 4
	add a,a			;4e0d   ; por 4
	add a,a			;4e0e
	ld hl,(0ece5h)		;4e0f   ; el bicho que toca
	ld (hl),a			;4e12
	add a,b			;4e13   ; la x de al lado
	call choca_con_la_sala		;4e14   ; si lo de al lado esta macizo
	or a			;4e17
	jp z,junta_los_seguidos		;4e18   ; no
	ld hl,(0ece5h)		;4e1b   ; el bicho que toca
	ld bc,0000ah		;4e1e   ; la especie
	add hl,bc			;4e21
	ld a,(hl)			;4e22
	xor 001h		;4e23   ; usa la especie de al lado: sale por el otro
	ld (hl),a			;4e25
junta_los_seguidos:
	pop de			;4e26
	ld e,d			;4e27
	ld a,e			;4e28
	cp 00ch		;4e29   ; de 0x0C en adelante, los bloques seguidos forman una fila
	jp c,apunta_la_chispa		;4e2b
	ld hl,(0ece5h)		;4e2e   ; el bicho que toca
	ld bc,0000bh		;4e31   ; cuantos bloques seguidos
	add hl,bc			;4e34
	ld (hl),000h		;4e35   ; cuantos hay detras
mira_el_que_sigue:
	ld a,e			;4e37
	cp 010h		;4e38   ; 0x10 en adelante, hacia abajo
	jp nc,uno_hacia_abajo		;4e3a
	ld a,(0e038h)		;4e3d   ; la columna que se mira
	inc a			;4e40   ; una columna mas
	ld (0e038h),a		;4e41   ; guarda la columna que se mira
	cp 00fh		;4e44   ; mira si es 0x0F o mas
	jp nc,apunta_la_chispa		;4e46
	ld hl,(0e03ah)		;4e49   ; la celda que se mira
	inc hl			;4e4c
	ld (0e03ah),hl		;4e4d   ; guarda la celda que se mira
	jp mira_si_es_igual		;4e50
uno_hacia_abajo:
	push de			;4e53
	ld hl,(0e03ah)		;4e54   ; la celda que se mira
	ex de,hl			;4e57
	ld hl,00010h		;4e58   ; la celda de abajo
	add hl,de			;4e5b
	ld (0e03ah),hl		;4e5c   ; guarda la celda que se mira
	pop de			;4e5f
mira_si_es_igual:
	ld a,e			;4e60
	or 080h		;4e61   ; el mismo bloque, macizo
	cp (hl)			;4e63
	jp nz,apunta_la_chispa		;4e64
	push hl			;4e67
	ld hl,(0ece5h)		;4e68   ; el bicho que toca
	ld bc,0000bh		;4e6b   ; cuantos bloques seguidos
	add hl,bc			;4e6e
	inc (hl)			;4e6f   ; dos pasos mas de recorrido
	inc (hl)			;4e70
	pop hl			;4e71
	ld a,(hl)			;4e72
	or 040h		;4e73   ; el bit 6: ya esta contado
	ld (hl),a			;4e75
	jp mira_el_que_sigue		;4e76   ; y otra vuelta
apunta_la_chispa:
	ld hl,(0ece5h)		;4e79   ; el bicho que toca
	ld bc,00014h		;4e7c   ; 20 bytes por bicho
	add hl,bc			;4e7f
	ld (0ece5h),hl		;4e80   ; guarda el bicho que toca
	ld hl,0ecf2h		;4e83   ; cuantos bichos hay en la sala
	inc (hl)			;4e86   ; uno mas
bloque_siguiente:
	ld hl,(0e038h)		;4e87   ; la columna que se mira
	inc l			;4e8a
	ld a,l			;4e8b
	ld (0e038h),a		;4e8c   ; guarda la columna que se mira
	pop de			;4e8f
	jp otro_bloque		;4e90   ; y otra vuelta
fila_siguiente_de_bloques:
	inc e			;4e93
	jp otra_fila_de_bloques		;4e94   ; y otra vuelta
quita_las_marcas:		; El bit 6, fuera de todas las celdas
	ld a,020h		;4e97
quita_otra_marca:
	cp 0a0h		;4e99
	jp nc,pon_la_cosa		;4e9b
	inc a			;4e9e
	push af			;4e9f
	dec a			;4ea0
	ld l,a			;4ea1
	ld h,000h		;4ea2
	ld bc,0e06ah		;4ea4   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	add hl,bc			;4ea7   ; su celda en el mapa
	ld a,(hl)			;4ea8
	and 0bfh		;4ea9
	ld (hl),a			;4eab
	pop af			;4eac
	jp quita_otra_marca		;4ead   ; y otra vuelta
pon_la_cosa:		; Donde esta la cosa de la sala, y con que aspecto
	ld hl,(0e015h)		;4eb0   ; el plano de la sala
	inc hl			;4eb3   ; la ficha: caja y cosa
	inc hl			;4eb4
	ld a,(hl)			;4eb5
	rrca			;4eb6   ; entre 16
	rrca			;4eb7
	rrca			;4eb8
	rrca			;4eb9
	and 00fh		;4eba   ; los cuatro bits bajos
	ld (0eb76h),a		;4ebc   ; de donde sale: el nibble alto
	or a			;4ebf   ; no hay
	jp z,sin_cosa		;4ec0
	ld a,(0ec1bh)		;4ec3   ; el estado de la sala
	and 080h		;4ec6   ; ya se ha cogido
	jp nz,sin_cosa		;4ec8
	ld hl,(0e015h)		;4ecb   ; la misma ficha
	inc hl			;4ece
	inc hl			;4ecf
	ld a,(hl)			;4ed0
	and 00fh		;4ed1   ; los cuatro bits bajos
	ld (0eb75h),a		;4ed3   ; que cosa es
	ld a,(0eb77h)		;4ed6   ; la x de la cosa
	add a,a			;4ed9   ; a cuartos de celda
	add a,a			;4eda
	ld (0eb77h),a		;4edb   ; guarda la x de la cosa
	ld a,(0eb78h)		;4ede   ; la y de la cosa
	add a,a			;4ee1   ; por 4
	add a,a			;4ee2
	ld (0eb78h),a		;4ee3   ; guarda la y de la cosa
	ld a,(0eb76h)		;4ee6   ; donde esta la cosa: 0 no hay, 1 a 6 trampa, 7 a 13 caja, 14 a la vista, 15 la suelta un bicho
	cp 00fh		;4ee9   ; 15: la suelta un bicho
	jp z,prepara_los_bichos		;4eeb
	ld a,(0eb76h)		;4eee   ; donde esta la cosa: 0 no hay, 1 a 6 trampa, 7 a 13 caja, 14 a la vista, 15 la suelta un bicho
	cp 00eh		;4ef1   ; 14: esta a la vista
	jp z,la_cosa_a_la_vista		;4ef3
	ld a,(0ec1bh)		;4ef6   ; el estado de la sala
	and 040h		;4ef9   ; la caja ya se abrio
	jp z,una_caja		;4efb
la_cosa_a_la_vista:
	call ensena_la_cosa		;4efe   ; la pone a la vista: Jean ya puede cogerla
	jp maciza		;4f01
una_caja:
	ld a,(0eb76h)		;4f04   ; donde esta la cosa: 0 no hay, 1 a 6 trampa, 7 a 13 caja, 14 a la vista, 15 la suelta un bicho
	dec a			;4f07
	ld b,006h		;4f08   ; seis aspectos: las trampas (1 a 6) y las cajas (7 a 13) no se distinguen
	call divide_8		;4f0a   ; A entre B: el cociente en A y el resto en B
	ld a,b			;4f0d   ; el resto: el aspecto
	ld (0eb7ah),a		;4f0e   ; guarda que dibujo lleva la cosa
	call pinta_la_caja		;4f11
maciza:
	ld a,(0eb7ah)		;4f14   ; que dibujo lleva la cosa
	sub 080h		;4f17   ; macizo: hay que tocarlo de lado
	ld hl,0eb79h		;4f19   ; la celda de la cosa
	ld c,(hl)			;4f1c   ; su celda
	ld b,000h		;4f1d
	ld hl,0e06ah		;4f1f   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	add hl,bc			;4f22
	ld (hl),a			;4f23
	jp prepara_los_bichos		;4f24
sin_cosa:
	ld a,(0ec1bh)		;4f27   ; el estado de la sala
	or 080h		;4f2a
	ld (0ec1bh),a		;4f2c   ; guarda el estado de la sala
	ld a,064h		;4f2f   ; fuera de la pantalla
	ld (0eb78h),a		;4f31   ; la y de la cosa: 0x64
	ld (0eb77h),a		;4f34   ; la x de la cosa: 0x64
prepara_los_bichos:
	ld hl,00000h		;4f37
	ld (0ece7h),hl		;4f3a   ; guarda el bicho que guarda la cosa, o 0
	ld a,(0ecf2h)		;4f3d   ; cuantos bichos hay en la sala
	ld e,a			;4f40
otro_bicho:		; Los campos de cada bicho que no salen del plano
	dec e			;4f41
	ld hl,0e038h		;4f42   ; la columna que se mira
	ld (hl),e			;4f45
	ld a,e			;4f46
	inc a			;4f47
	jp z,ultimos_dibujos		;4f48   ; el ultimo ya esta
	ld hl,(0ece5h)		;4f4b   ; el bicho que toca
	ld bc,0ffech		;4f4e   ; menos 20: el bicho anterior
	add hl,bc			;4f51
	ld (0ece5h),hl		;4f52   ; guarda el bicho que toca
	ld bc,0000ah		;4f55   ; la especie
	add hl,bc			;4f58
	push de			;4f59
	ld e,(hl)			;4f5a
	ld l,e			;4f5b
	ld h,000h		;4f5c
	ld bc,07546h		;4f5e   ; la fuerza de su especie
	add hl,bc			;4f61
	ld a,(hl)			;4f62
	ld hl,(0ece5h)		;4f63   ; el bicho que toca
	ld bc,0000ch		;4f66   ; la fuerza
	add hl,bc			;4f69
	ld (hl),a			;4f6a
	ld a,e			;4f6b
	cp 010h		;4f6c   ; las chispas
	jp c,reparte_el_paso		;4f6e
	ld hl,0e038h		;4f71   ; la columna que se mira
	ld e,(hl)			;4f74
	ld a,e			;4f75
	inc a			;4f76
	ld b,a			;4f77   ; cada una espera distinto: tres vueltas por cada una que va delante
	add a,a			;4f78
	add a,b			;4f79   ; por tres
	ld hl,(0ece5h)		;4f7a   ; el bicho que toca
	ld bc,0000ch		;4f7d   ; la fuerza
	add hl,bc			;4f80
	ld (hl),a			;4f81
reparte_el_paso:
	pop de			;4f82
	ld a,e			;4f83   ; lo que se parte
	ld b,003h		;4f84   ; para que no se muevan todos en la misma vuelta
	push de			;4f86
	call divide_8		;4f87   ; A entre B: el cociente en A y el resto en B
	ld a,b			;4f8a   ; el resto de partir entre tres
	ld hl,(0ece5h)		;4f8b   ; el bicho que toca
	ld bc,00009h		;4f8e   ; vueltas hasta que se mueve
	add hl,bc			;4f91
	ld (hl),a			;4f92
	ld hl,(0ece5h)		;4f93   ; el bicho que toca
	ld bc,00007h		;4f96   ; el paso
	add hl,bc			;4f99
	ld (hl),000h		;4f9a   ; paso 0
	ld hl,(0ece5h)		;4f9c   ; el bicho que toca
	ld bc,0000dh		;4f9f   ; vueltas aturdido
	add hl,bc			;4fa2
	ld (hl),000h		;4fa3   ; sin aturdir
	ld hl,(0ece5h)		;4fa5   ; el bicho que toca
	ld a,(hl)			;4fa8
	ld hl,(0ece5h)		;4fa9   ; el bicho que toca
	inc hl			;4fac
	inc hl			;4fad
	inc hl			;4fae
	inc hl			;4faf
	ld (hl),a			;4fb0   ; la x pintada
	ld hl,(0ece5h)		;4fb1   ; el bicho que toca
	inc hl			;4fb4
	inc hl			;4fb5
	ld (hl),a			;4fb6   ; la x de donde sale
	ld hl,(0ece5h)		;4fb7   ; el bicho que toca
	inc hl			;4fba
	ld a,(hl)			;4fbb
	ld hl,(0ece5h)		;4fbc   ; el bicho que toca
	ld bc,00005h		;4fbf   ; la y donde esta pintado
	add hl,bc			;4fc2
	ld (hl),a			;4fc3   ; la y pintada
	ld hl,(0ece5h)		;4fc4   ; el bicho que toca
	inc hl			;4fc7
	inc hl			;4fc8
	inc hl			;4fc9
	ld (hl),a			;4fca   ; la y de donde sale
	ld hl,(0ece5h)		;4fcb   ; el bicho que toca
	ld bc,00006h		;4fce   ; el rumbo
	add hl,bc			;4fd1
	ld (hl),002h		;4fd2   ; rumbo 2
	ld hl,(0ece5h)		;4fd4   ; si este bicho esta donde la cosa
	ld a,(0eb77h)		;4fd7   ; la x de la cosa
	cp (hl)			;4fda
	jp nz,bicho_anterior		;4fdb   ; no es el
	ld hl,(0ece5h)		;4fde   ; el bicho que toca
	inc hl			;4fe1
	ld a,(0eb78h)		;4fe2   ; la y de la cosa
	cp (hl)			;4fe5
	jp nz,bicho_anterior		;4fe6
	ld hl,(0ece5h)		;4fe9   ; es el que la guarda
	ld (0ece7h),hl		;4fec   ; guarda el bicho que guarda la cosa, o 0
	ld a,(0eb76h)		;4fef   ; donde esta la cosa: 0 no hay, 1 a 6 trampa, 7 a 13 caja, 14 a la vista, 15 la suelta un bicho
	cp 007h		;4ff2   ; 1 a 6: una trampa
	jp nc,la_suelta_al_morir		;4ff4
	ld hl,(0ece5h)		;4ff7   ; su fuerza
	ld bc,0000ch		;4ffa   ; la fuerza
	add hl,bc			;4ffd
	ld (hl),000h		;4ffe   ; el bicho no esta: saldra al tocarla
	jp bicho_anterior		;5000   ; a cero: todavia no esta
la_suelta_al_morir:
	ld a,064h		;5003
	ld (0eb78h),a		;5005   ; la y de la cosa: 0x64
	ld (0eb77h),a		;5008   ; la x de la cosa: 0x64
bicho_anterior:
	pop de			;500b
	jp otro_bicho		;500c   ; y otra vuelta
ultimos_dibujos:
	call carga_los_bichos		;500f   ; los dibujos de los bichos
	call abre_interrupciones		;5012
	ret			;5015

; ----------------------------------------------------------------------
; ===== DEMOSTRACION, FINAL Y MARCADOR =====
; ----------------------------------------------------------------------
empieza_la_demostracion:
	ld bc,0a8f6h		;5016   ; dos bytes por paso: vueltas, y direccion (con el bit 7, el boton)
	ld hl,0e03ch		;5019   ; por donde va la demostracion
	ld (hl),c			;501c
	inc hl			;501d
	ld (hl),b			;501e
	ld a,(bc)			;501f
	ld (0e03eh),a		;5020   ; guarda vueltas que le quedan al paso de la demostracion
	ret			;5023
paso_de_la_demostracion:		; Dos bytes por paso: vueltas, y la cifra de la direccion con el boton en el bit 7
	ld a,(0e03eh)		;5024   ; mientras duren las vueltas de este paso
	or a			;5027
	jp nz,sigue_el_paso		;5028
	ld hl,(0e03ch)		;502b   ; por donde va la demostracion
	inc hl			;502e   ; el paso siguiente
	inc hl			;502f
	ld (0e03ch),hl		;5030   ; guarda por donde va la demostracion
	ld a,(hl)			;5033
	ld (0e03eh),a		;5034   ; guarda vueltas que le quedan al paso de la demostracion
sigue_el_paso:
	ld hl,0e03eh		;5037   ; vueltas que le quedan al paso de la demostracion
	dec (hl)			;503a   ; uno menos
	ld hl,(0e03ch)		;503b   ; por donde va la demostracion
	inc hl			;503e
	ld a,(hl)			;503f
	push af			;5040
	and 07fh		;5041   ; la direccion
	ld (0eb6ah),a		;5043   ; guarda hacia donde se empuja, con la cifra del teclado numerico
	pop af			;5046
	and 080h		;5047   ; el boton
	ld (0e005h),a		;5049   ; guarda el boton
	ret			;504c

; ----------------------------------------------------------------------
; DATOS txt_you_win: "YOU ", "WIN!" y "MARIE"
;   0x504d..0x505d  (16 bytes)
DATA_txt_you_win:
	defb 059h,04fh,055h,020h,000h	; 504d
	defb 057h,049h,04eh,021h,000h	; 5052
	defb 04dh,041h,052h,049h,045h,000h	; 5057

; ======================================================================
; CODIGO 0x505d..0x514c  (239 bytes)
; ======================================================================


escena_final:		; Picot se convierte en Marie, y sigue hasta que se apriete una tecla
	ld a,001h		;505d   ; el sonido 0
	ld (0eb74h),a		;505f   ; los sonidos pedidos, uno por bit: 1
	xor a			;5062
	ld (0e03fh),a		;5063   ; vueltas que lleva la escena final: a cero
	ld (0eb6ah),a		;5066   ; hacia donde se empuja, con la cifra del teclado numerico: a cero
	ld (0ec2dh),a		;5069   ; si esta llamando a Picot: a cero
	ld (0ec37h),a		;506c   ; el paso de Picot: a cero
	ld a,0f1h		;506f
	ld (0e040h),a		;5071   ; el color del letrero final: 0xF1
otra_vuelta_del_final:
	ld c,a			;5074   ; el color, en la pila
	push af			;5075
	push bc			;5076
	ld c,001h		;5077   ; "YOU "
	ld e,00dh		;5079   ; la columna
	ld hl,0504dh		;507b   ; "YOU ", "WIN!" y "MARIE"
	call pinta_un_texto		;507e   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;5081   ; fuera los parametros de la pila
	pop bc			;5082
	ld c,b			;5083
	push bc			;5084
	ld c,002h		;5085   ; "WIN!"
	ld e,00dh		;5087   ; la columna
	ld hl,05052h		;5089
	call pinta_un_texto		;508c   ; tambien con el color de la vuelta
	pop bc			;508f   ; fuera los parametros de la pila
	xor a			;5090
	ld (0eb6bh),a		;5091   ; una cuenta que nadie lee: a cero
	call mueve_a_jean_un_paso		;5094   ; Jean, como en el juego
	ld hl,00100h		;5097   ; 256: sale el nivel 5, que da el color de la escena; la barra solo mira el byte bajo y se queda vacia
	ld (0ec43h),hl		;509a   ; guarda la fuerza de Picot, hasta 255
	call pinta_a_picot_en_el_marcador		;509d   ; su barra, su nivel y su color
	ld a,(0e03fh)		;50a0   ; las primeras 0x30 vueltas
	cp 030h		;50a3   ; Picot da vueltas sobre si mismo
	jp nc,se_transforma		;50a5
	ld b,003h		;50a8   ; un dibujo nuevo cada tres vueltas
	call divide_8		;50aa   ; A entre B: el cociente en A y el resto en B
	inc b			;50ad   ; si el resto no es cero, el mismo dibujo
	dec b			;50ae
	jp nz,sigue_el_final		;50af
	ld a,(0ec37h)		;50b2   ; el paso de Picot
	and 003h		;50b5   ; uno de cuatro
	ld l,a			;50b7
	ld h,000h		;50b8
	add hl,hl			;50ba   ; dos bytes por direccion
	ld bc,074ech		;50bb   ; cuatro dibujos
	add hl,bc			;50be
	ld a,(hl)			;50bf   ; los dos bytes de la tabla, en HL
	inc hl			;50c0
	ld h,(hl)			;50c1   ; su direccion
	ld l,a			;50c2
	ld (0ec30h),hl		;50c3   ; guarda el dibujo de Picot
	jp pinta_el_final		;50c6
se_transforma:
	push af			;50c9
	and 001h		;50ca
	ld b,a			;50cc
	pop af			;50cd   ; de 0x30 a 0x5A, Picot y el resplandor
	cp 05bh		;50ce
	jp c,todavia_picot		;50d0
	ld a,001h		;50d3   ; desde 0x5B, el resplandor y Marie
	jp dibujo_del_cambio		;50d5
todavia_picot:
	xor a			;50d8
dibujo_del_cambio:
	add a,b			;50d9
	ld l,a			;50da
	ld h,000h		;50db
	add hl,hl			;50dd   ; dos bytes por direccion
	ld bc,074f4h		;50de   ; picot, el resplandor y Marie
	add hl,bc			;50e1
	ld a,(hl)			;50e2   ; su direccion
	inc hl			;50e3
	ld h,(hl)			;50e4
	ld l,a			;50e5
	ld (0ec30h),hl		;50e6   ; guarda el dibujo de Picot
pinta_el_final:
	ld hl,0ec37h		;50e9   ; un paso mas
	inc (hl)			;50ec   ; uno mas
	call pinta_a_picot_y_bloques		;50ed   ; los dos sprites de Picot, sus dibujos y los bloques que se mueven
	ld a,(0e03fh)		;50f0   ; a las 0x8D vueltas
	cp 08dh		;50f3   ; mira si es menos de 0x8D
	jp c,sigue_el_final		;50f5
	push af			;50f8   ; sigue ahi
	ld a,(0e040h)		;50f9   ; "MARIE", parpadeando, encima de "PICOT"
	ld c,a			;50fc   ; el color, en la pila
	push bc			;50fd
	ld c,001h		;50fe   ; la fila
	ld e,012h		;5100   ; la columna
	ld hl,05057h		;5102
	call pinta_un_texto		;5105   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;5108   ; fuera los parametros de la pila
	pop af			;5109
	dec a			;510a
	ld (0e03fh),a		;510b   ; guarda vueltas que lleva la escena final
	call ultima_tecla		;510e   ; una tecla y vuelve
	or a			;5111
	ret nz			;5112
sigue_el_final:
	ld a,(0e03fh)		;5113   ; vueltas que lleva la escena final
	inc a			;5116
	ld (0e03fh),a		;5117   ; guarda vueltas que lleva la escena final
	call ultima_tecla		;511a   ; las teclas de antes no cuentan
	call sonido_y_espera		;511d   ; el sonido y la espera
	ld a,(0e040h)		;5120   ; el color del letrero final
	xor 070h		;5123   ; blanco y rojo
	ld (0e040h),a		;5125   ; guarda el color del letrero final
	jp otra_vuelta_del_final		;5128   ; y otra vuelta

; ----------------------------------------------------------------------
; ===== PORTADA =====
; ----------------------------------------------------------------------
espera_una_tecla:		; 0 si se aprieta una tecla, 1 si pasan 30.000 vueltas
	call ultima_tecla		;512b   ; lo apretado antes no cuenta
	ld hl,00000h		;512e
sigue_esperando:
	ld a,l			;5131   ; contra 30.000
	sub 030h		;5132   ; contra 0x7530, en 16 bits
	ld a,h			;5134
	sbc a,075h		;5135
	jp nc,nadie_ha_tocado		;5137
	push hl			;513a
	call ultima_tecla		;513b   ; solo el teclado: el mando no pasa de aqui
	pop hl			;513e
	or a			;513f
	jp z,una_vuelta_mas		;5140
	xor a			;5143   ; devuelve 0
	ret			;5144
una_vuelta_mas:
	inc hl			;5145
	jp sigue_esperando		;5146   ; y otra vuelta
nadie_ha_tocado:
	ld a,001h		;5149   ; devuelve 1
	ret			;514b

; ----------------------------------------------------------------------
; DATOS txt_marcador: Los letreros del marcador. En "JEAN  up" la cifra de las
;   vidas va en el hueco. "FLOOR   01-EX" es el numero de la calle
;   0x514c..0x5190  (68 bytes)
DATA_txt_marcador:
	defb 043h,04fh,04dh,045h,020h,04fh,04eh,021h,000h	; 514c  COME ON!.
	defb 050h,04fh,04eh,059h,043h,041h,000h	; 5155
	defb 049h,054h,045h,04dh,053h,020h,020h,020h,000h	; 515c  ITEMS   .
	defb 04ah,045h,041h,04eh,020h,020h,075h,070h,000h	; 5165  JEAN  up.
	defb 050h,049h,043h,04fh,054h,000h	; 516e
	defb 053h,043h,04fh,052h,045h,020h,030h,030h,030h,030h,030h,030h,030h,000h	; 5174  SCORE 0000000.
	defb 046h,04ch,04fh,04fh,052h,020h,020h,020h,030h,031h,02dh,045h,058h,000h	; 5182  FLOOR   01-EX.

; ======================================================================
; CODIGO 0x5190..0x5221  (145 bytes)
; ======================================================================


pinta_el_marcador:
	ld c,0f1h		;5190   ; blanco
	push bc			;5192
	ld c,000h		;5193   ; fila 0
	ld e,001h		;5195   ; la columna
	ld hl,0514ch		;5197   ; "COME ON!"
	call pinta_un_texto		;519a   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;519d   ; fuera los parametros de la pila
	ld bc,0705eh		;519e   ; el rotulo de Picot, en cuatro trozos de 16 x 16
	ld e,001h		;51a1   ; la columna
	ld a,001h		;51a3   ; fila 1
	call pinta_un_dibujo		;51a5   ; el dibujo BC de 16 x 16 en la fila A y la columna E
	ld bc,0709eh		;51a8
	ld e,001h		;51ab   ; la columna
	ld a,003h		;51ad   ; la fila
	call pinta_un_dibujo		;51af   ; el dibujo BC de 16 x 16 en la fila A y la columna E
	ld bc,070deh		;51b2
	ld e,001h		;51b5   ; la columna
	ld a,005h		;51b7   ; la fila
	call pinta_un_dibujo		;51b9   ; el dibujo BC de 16 x 16 en la fila A y la columna E
	ld bc,0711eh		;51bc
	ld e,001h		;51bf   ; la columna
	ld a,007h		;51c1   ; la fila
	call pinta_un_dibujo		;51c3   ; el dibujo BC de 16 x 16 en la fila A y la columna E
	ld c,081h		;51c6   ; rojo
	push bc			;51c8
	ld c,003h		;51c9   ; la fila
	ld e,002h		;51cb   ; la columna
	ld hl,05155h		;51cd   ; "PONYCA"
	call pinta_un_texto		;51d0   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;51d3   ; fuera los parametros de la pila
	ld c,0f1h		;51d4
	push bc			;51d6
	ld c,000h		;51d7   ; la fila
	ld e,00ah		;51d9   ; la columna
	ld hl,0515ch		;51db   ; "ITEMS"
	call pinta_un_texto		;51de   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;51e1   ; fuera los parametros de la pila
	ld c,021h		;51e2   ; verde
	push bc			;51e4
	ld c,000h		;51e5   ; la fila
	ld e,012h		;51e7   ; la columna
	ld hl,05165h		;51e9   ; "JEAN  up"
	call pinta_un_texto		;51ec   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;51ef   ; fuera los parametros de la pila
	ld c,021h		;51f0
	push bc			;51f2
	ld c,001h		;51f3   ; la fila
	ld e,012h		;51f5   ; la columna
	ld hl,0516eh		;51f7   ; "PICOT"
	call pinta_un_texto		;51fa   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;51fd   ; fuera los parametros de la pila
	ld c,071h		;51fe   ; cian
	push bc			;5200
	ld c,002h		;5201   ; la fila
	ld e,012h		;5203   ; la columna
	ld hl,05174h		;5205   ; "SCORE": las dos ultimas cifras son siempre cero
	call pinta_un_texto		;5208   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;520b   ; fuera los parametros de la pila
	ld c,0b1h		;520c   ; amarillo
	push bc			;520e
	ld c,003h		;520f   ; la fila
	ld e,012h		;5211   ; la columna
	ld hl,05182h		;5213   ; "FLOOR"
	call pinta_un_texto		;5216   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;5219   ; fuera los parametros de la pila
	call pinta_a_jean_en_el_marcador		;521a   ; la barra de Jean y sus vidas
	call pinta_a_picot_en_el_marcador		;521d   ; y la de Picot
	ret			;5220

; ----------------------------------------------------------------------
; DATOS portada_arriba: "COME ON!" con caracteres de 0x82 a 0x8A: cinco filas
;   de 28
;   0x5221..0x52ad  (140 bytes)
DATA_portada_arriba:
	defb 082h,08ah,08ah,082h,08ah,08ah,084h,08ah,08ah,08ah,08ah,084h,082h,08ah,08ah,020h,020h,082h,08ah,08ah,084h,08ah,08ah,08ah,084h,020h,020h,08ah	; 5221  ...............  ........  .
	defb 08ah,086h,020h,08ah,086h,088h,08ah,08ah,020h,08ah,088h,08ah,08ah,086h,020h,020h,020h,08ah,086h,088h,08ah,08ah,020h,088h,08ah,020h,020h,08ah	; 523d  .. ..... .....   ..... ..  .
	defb 08ah,020h,020h,08ah,020h,020h,08ah,08ah,020h,08ah,020h,08ah,08ah,08ah,08ah,020h,020h,08ah,020h,020h,08ah,08ah,020h,020h,08ah,020h,020h,08ah	; 5259  .  .  .. . ....  .  ..  .  .
	defb 08ah,087h,020h,08ah,087h,089h,08ah,08ah,020h,08ah,020h,08ah,08ah,087h,020h,020h,020h,08ah,087h,089h,08ah,08ah,020h,020h,08ah,020h,020h,020h	; 5275  .. ..... . ...   .....  .   
	defb 083h,08ah,08ah,083h,08ah,08ah,085h,08ah,020h,08ah,020h,08ah,083h,08ah,08ah,020h,020h,083h,08ah,08ah,085h,08ah,020h,020h,08ah,020h,020h,08ah	; 5291  ........ . ....  .....  .  .

; ----------------------------------------------------------------------
; DATOS portada_abajo: "PICOT": ocho filas de 28
;   0x52ad..0x538d  (224 bytes)
DATA_portada_abajo:
	defb 082h,08ah,08ah,08ah,08ah,084h,020h,082h,084h,020h,082h,08ah,08ah,084h,020h,082h,08ah,08ah,08ah,08ah,084h,020h,082h,08ah,08ah,08ah,08ah,084h	; 52ad  ...... .. .... ...... ......
	defb 08ah,08ah,08ah,08ah,08ah,08ah,020h,08ah,08ah,020h,08ah,08ah,08ah,085h,020h,08ah,08ah,08ah,08ah,08ah,08ah,020h,083h,08ah,08ah,08ah,08ah,085h	; 52c9  ...... .. .... ...... ......
	defb 08ah,08ah,086h,088h,08ah,08ah,020h,08ah,08ah,020h,08ah,08ah,086h,020h,020h,08ah,08ah,086h,088h,08ah,08ah,020h,020h,020h,08ah,08ah,020h,020h	; 52e5  ...... .. ...  ......   ..  
	defb 08ah,08ah,087h,089h,08ah,08ah,020h,08ah,08ah,020h,08ah,08ah,020h,020h,020h,08ah,08ah,020h,020h,08ah,08ah,020h,020h,020h,08ah,08ah,020h,020h	; 5301  ...... .. ..   ..  ..   ..  
	defb 08ah,08ah,08ah,08ah,08ah,08ah,020h,08ah,08ah,020h,08ah,08ah,020h,020h,020h,08ah,08ah,020h,020h,08ah,08ah,020h,020h,020h,08ah,08ah,020h,020h	; 531d  ...... .. ..   ..  ..   ..  
	defb 08ah,08ah,08ah,08ah,08ah,085h,020h,08ah,08ah,020h,08ah,08ah,087h,020h,020h,08ah,08ah,087h,089h,08ah,08ah,020h,020h,020h,08ah,08ah,020h,020h	; 5339  ...... .. ...  ......   ..  
	defb 08ah,08ah,020h,020h,020h,020h,020h,08ah,08ah,020h,08ah,08ah,08ah,084h,020h,08ah,08ah,08ah,08ah,08ah,08ah,020h,020h,020h,08ah,08ah,020h,020h	; 5355  ..     .. .... ......   ..  
	defb 083h,085h,020h,020h,020h,020h,020h,083h,085h,020h,083h,08ah,08ah,085h,020h,083h,08ah,08ah,08ah,08ah,085h,020h,020h,020h,083h,085h,020h,020h	; 5371  ..     .. .... ......   ..  

; ----------------------------------------------------------------------
; DATOS portada_colores_arriba: Un color por columna
;   0x538d..0x53a9  (28 bytes)
DATA_portada_colores_arriba:
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,081h,081h,081h,081h,081h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,081h,081h,081h,081h,0f1h,0f1h,0f1h	; 538d  ............................

; ----------------------------------------------------------------------
; DATOS portada_colores_abajo
;   0x53a9..0x53c5  (28 bytes)
DATA_portada_colores_abajo:
	defb 081h,081h,081h,081h,081h,081h,0f1h,071h,071h,0f1h,041h,041h,041h,041h,0f1h,021h,021h,021h,021h,021h,021h,0f1h,091h,091h,091h,091h,091h,091h	; 53a9  .......qq.AAAA.!!!!!!.......

; ----------------------------------------------------------------------
; DATOS txt_creditos: "compuer design by" (sic, falta la t), "Satoru Miki",
;   "Hiroyuki Fujiwara" y "(C) PONY,INC."
;   0x53c5..0x5401  (60 bytes)
DATA_txt_creditos:
	defb 063h,06fh,06dh,070h,075h,065h,072h,020h,064h,065h,073h,069h,067h,06eh,020h,062h,079h,000h	; 53c5  compuer design by.
	defb 053h,061h,074h,06fh,072h,075h,020h,04dh,069h,06bh,069h,000h	; 53d7  Satoru Miki.
	defb 048h,069h,072h,06fh,079h,075h,06bh,069h,020h,046h,075h,06ah,069h,077h,061h,072h,061h,000h	; 53e3  Hiroyuki Fujiwara.
	defb 080h,020h,050h,04fh,04eh,059h,02ch,049h,04eh,043h,02eh,000h	; 53f5  . PONY,INC..

; ======================================================================
; CODIGO 0x5401..0x5523  (290 bytes)
; ======================================================================


portada:
	xor a			;5401   ; los tres primeros nombres: ya estaban puestos, repite tres bytes
	ld (0e041h),a		;5402   ; la fila de la portada: a cero
	ld c,a			;5405
	ld b,000h		;5406
otro_nombre:
	ld a,b			;5408
	cp 003h		;5409   ; tres
	jp nc,pinta_los_creditos		;540b
	ld a,(0e041h)		;540e   ; la fila de la portada
	inc a			;5411
	ld (0e041h),a		;5412   ; guarda la fila de la portada
	dec a			;5415
	ld e,a			;5416   ; el byte
	ld hl,(091efh)		;5417   ; la tabla de nombres
	add hl,bc			;541a
	push bc			;541b
	call escribe_vram		;541c   ; E, en la direccion HL de la VRAM
	pop bc			;541f
	inc bc			;5420
	jp otro_nombre		;5421   ; y otra vuelta
pinta_los_creditos:
	ld c,0f1h		;5424   ; blanco
	push bc			;5426
	ld c,010h		;5427   ; fila 16
	ld e,005h		;5429   ; la columna
	ld hl,053c5h		;542b   ; "compuer design by"
	call pinta_un_texto		;542e   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;5431   ; fuera los parametros de la pila
	ld c,0f1h		;5432
	push bc			;5434
	ld c,012h		;5435   ; fila 18
	ld e,007h		;5437   ; la columna
	ld hl,053d7h		;5439   ; "Satoru Miki"
	call pinta_un_texto		;543c   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;543f   ; fuera los parametros de la pila
	ld c,0f1h		;5440
	push bc			;5442
	ld c,013h		;5443   ; fila 19
	ld e,007h		;5445   ; la columna
	ld hl,053e3h		;5447   ; "Hiroyuki Fujiwara"
	call pinta_un_texto		;544a   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;544d   ; fuera los parametros de la pila
	ld c,0f1h		;544e
	push bc			;5450
	ld c,015h		;5451   ; fila 21
	ld e,00fh		;5453   ; la columna
	ld hl,053f5h		;5455   ; "(C) PONY,INC."
	call pinta_un_texto		;5458   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;545b   ; fuera los parametros de la pila
	ld l,000h		;545c
otra_fila_de_arriba:		; "COME ON!", fila a fila y con una espera
	ld a,l			;545e
	cp 005h		;545f   ; cinco filas
	jp nc,ahora_picot		;5461
	ld bc,00bb8h		;5464   ; 3.000 vueltas en vacio
espera_entre_filas:
	dec bc			;5467   ; solo gasta tiempo
	ld a,c			;5468
	or b			;5469
	jp nz,espera_entre_filas		;546a
	xor a			;546d
otra_columna_de_arriba:
	cp 01ch		;546e   ; veintiocho columnas
	jp nc,fila_siguiente_de_arriba		;5470
	push af			;5473
	ld a,l			;5474
	ld (0e041h),a		;5475   ; guarda la fila
	pop af			;5478
	ld l,a			;5479
	ld h,000h		;547a
	ld bc,0538dh		;547c   ; el color de la columna
	add hl,bc			;547f   ; su color
	ld l,(hl)			;5480
	push af			;5481   ; la columna
	push hl			;5482
	ld hl,(0e041h)		;5483   ; la fila de la portada
	ld h,000h		;5486   ; la fila
	push af			;5488
	ld a,l			;5489
	ld (0e041h),a		;548a   ; guarda la fila de la portada
	pop af			;548d
	add hl,hl			;548e   ; por 28
	add hl,hl			;548f
	ld c,l			;5490   ; por 4
	ld b,h			;5491
	add hl,hl			;5492   ; por 8
	ld e,l			;5493
	ld d,h			;5494
	add hl,hl			;5495   ; por 16
	add hl,bc			;5496
	add hl,de			;5497   ; 28 veces la fila
	ld e,a			;5498
	ld d,000h		;5499
	add hl,de			;549b   ; mas la columna
	ld bc,05221h		;549c   ; el caracter
	add hl,bc			;549f
	ld (0e042h),a		;54a0   ; guarda la columna de la portada
	ld a,(hl)			;54a3   ; el caracter
	push af			;54a4
	ld hl,0e042h		;54a5   ; la columna de la portada
	ld e,(hl)			;54a8
	ld a,e			;54a9
	inc a			;54aa   ; desde la columna 2
	inc a			;54ab   ; mas dos
	ld e,a			;54ac
	ld hl,0e041h		;54ad   ; la fila de la portada
	ld c,(hl)			;54b0   ; la fila
	pop af			;54b1
	ld hl,0e041h		;54b2   ; la fila de la portada
	ld (hl),c			;54b5
	call pinta_una_letra		;54b6   ; lo pinta
	pop bc			;54b9   ; fuera los parametros de la pila
	pop af			;54ba
	inc a			;54bb   ; la columna siguiente
	ld hl,(0e041h)		;54bc   ; la fila de la portada
	jp otra_columna_de_arriba		;54bf   ; y otra vuelta
fila_siguiente_de_arriba:
	inc l			;54c2
	jp otra_fila_de_arriba		;54c3   ; y otra vuelta
ahora_picot:
	ld a,007h		;54c6   ; desde la fila 7
	ld (0e041h),a		;54c8   ; la fila de la portada: 7
otra_fila_de_abajo:
	cp 00fh		;54cb   ; hasta la 14
	ret nc			;54cd
	ld bc,00bb8h		;54ce   ; la misma espera
	push af			;54d1
espera_entre_filas_2:
	dec bc			;54d2   ; solo gasta tiempo
	ld a,c			;54d3
	or b			;54d4
	jp nz,espera_entre_filas_2		;54d5
	xor a			;54d8
otra_columna_de_abajo:
	cp 01ch		;54d9   ; veintiocho columnas
	jp nc,fila_siguiente_de_abajo		;54db
	ld l,a			;54de
	ld h,000h		;54df
	ld bc,053a9h		;54e1   ; el color de la columna
	add hl,bc			;54e4
	ld l,(hl)			;54e5   ; su color
	push af			;54e6
	push hl			;54e7
	push af			;54e8
	ld a,(0e041h)		;54e9   ; la fila de la portada
	ld (0e041h),a		;54ec   ; guarda la fila de la portada
	sub 007h		;54ef   ; la fila, desde 0
	ld l,a			;54f1
	ld h,000h		;54f2
	add hl,hl			;54f4   ; por 28
	add hl,hl			;54f5   ; por 4
	ld c,l			;54f6
	ld b,h			;54f7
	add hl,hl			;54f8   ; por 8
	ld e,l			;54f9
	ld d,h			;54fa
	add hl,hl			;54fb   ; por 16
	add hl,bc			;54fc
	add hl,de			;54fd   ; 28 veces la fila
	pop de			;54fe
	ld e,d			;54ff
	ld d,000h		;5500
	add hl,de			;5502   ; mas la columna
	ld bc,052adh		;5503   ; el caracter
	add hl,bc			;5506
	ld a,(hl)			;5507   ; el caracter
	push af			;5508
	ld a,e			;5509
	inc a			;550a
	inc a			;550b   ; mas dos
	ld e,a			;550c
	ld hl,0e041h		;550d   ; la fila de la portada
	ld c,(hl)			;5510   ; la fila
	pop af			;5511
	call pinta_una_letra		;5512   ; lo pinta
	pop bc			;5515   ; fuera los parametros de la pila
	pop af			;5516
	inc a			;5517   ; la columna siguiente
	jp otra_columna_de_abajo		;5518   ; y otra vuelta
fila_siguiente_de_abajo:
	pop af			;551b
	inc a			;551c
	ld (0e041h),a		;551d   ; guarda la fila de la portada
	jp otra_fila_de_abajo		;5520   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS txt_game_over
;   0x5523..0x552d  (10 bytes)
DATA_txt_game_over:
	defb 047h,041h,04dh,045h,000h	; 5523
	defb 04fh,056h,045h,052h,000h	; 5528

; ======================================================================
; CODIGO 0x552d..0x56e6  (441 bytes)
; ======================================================================


game_over:		; GAME OVER, y espera una tecla: 0 si llega, 1 si no
	ld c,091h		;552d   ; rojo claro
	push bc			;552f
	ld c,001h		;5530   ; la fila
	ld e,00dh		;5532   ; la columna
	ld hl,05523h		;5534   ; "GAME"
	call pinta_un_texto		;5537   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;553a   ; fuera los parametros de la pila
	ld c,091h		;553b
	push bc			;553d
	ld c,002h		;553e   ; la fila
	ld e,00dh		;5540   ; la columna
	ld hl,05528h		;5542   ; "OVER"
	call pinta_un_texto		;5545   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;5548   ; fuera los parametros de la pila
	call espera_una_tecla		;5549   ; una tecla, o la demostracion
	ret			;554c
coge_la_llave:		; Apunta la llave y ensena en el marcador su trozo: las ocho juntas son una tarjeta con las letras ID
	ld bc,08a6dh		;554d   ; la tarjeta entera, en el marcador
	push af			;5550
	ld e,001h		;5551   ; la columna
	ld a,00dh		;5553   ; la fila
	call pinta_un_dibujo		;5555   ; el dibujo BC de 16 x 16 en la fila A y la columna E
	ld bc,08aadh		;5558   ; en dos trozos
	ld e,001h		;555b   ; la columna
	ld a,00fh		;555d   ; la fila
	call pinta_un_dibujo		;555f   ; el dibujo BC de 16 x 16 en la fila A y la columna E
	pop af			;5562
	sub 008h		;5563   ; las cosas 8 a 15 son las ocho llaves
	ld l,a			;5565
	ld h,000h		;5566
	ld bc,0e044h		;5568   ; que llaves se llevan, una por byte
	add hl,bc			;556b
	ld (hl),001h		;556c   ; esta ya se lleva
	ld hl,0e043h		;556e   ; las llaves que se llevan
	inc (hl)			;5571   ; una mas
	ld e,000h		;5572
otra_llave:
	ld a,e			;5574
	cp 008h		;5575   ; ocho
	ret nc			;5577
	ld l,e			;5578
	ld h,000h		;5579
	ld bc,0e044h		;557b   ; que llaves se llevan, una por byte
	add hl,bc			;557e
	push de			;557f
	ld a,(hl)			;5580
	or a			;5581   ; el trozo que no se lleva
	jp nz,llave_siguiente		;5582
	ld c,011h		;5585   ; negro
	push bc			;5587
	ld a,e			;5588
	cp 004h		;5589   ; cuatro por fila
	jp c,llave_de_arriba		;558b
	ld a,001h		;558e
	jp tapa_la_llave		;5590
llave_de_arriba:
	xor a			;5593
tapa_la_llave:
	inc a			;5594
	ld c,a			;5595   ; la fila
	ld a,e			;5596
	and 003h		;5597   ; de la columna 13 a la 16
	add a,00dh		;5599
	ld e,a			;559b   ; la columna
	ld a,020h		;559c   ; un espacio: la borra
	call pinta_una_letra		;559e   ; la letra A en la fila C y la columna E
	pop bc			;55a1   ; fuera los parametros de la pila
llave_siguiente:
	pop de			;55a2
	inc e			;55a3
	jp otra_llave		;55a4   ; y otra vuelta
usa_la_cosa:		; Lo que hace cada cosa al cogerla. 1 si es Marie
	ld (0e04ch),a		;55a7   ; guarda la cosa que se acaba de coger
	push af			;55aa   ; que cosa es
	call acaba_la_cosa		;55ab   ; lo que hiciera la anterior se acaba
	pop af			;55ae
	cp 003h		;55af
	jp z,cosa_3		;55b1
	cp 001h		;55b4   ; cosa 1
	jp z,cosa_1		;55b6
	cp 002h		;55b9   ; cosa 2
	jp z,cosa_2		;55bb
	cp 006h		;55be   ; cosa 6
	jp z,cosa_6		;55c0
	cp 004h		;55c3   ; cosa 4
	jp z,cosa_4		;55c5
	cp 005h		;55c8   ; cosa 5
	jp z,cosa_5		;55ca
	cp 007h		;55cd   ; cosa 7
	jp z,cosa_7		;55cf
	jp una_llave		;55d2   ; las demas, llaves
cosa_3:		; Los bichos, a la mitad de velocidad
	ld a,001h		;55d5
	ld (0ec1dh),a		;55d7   ; los bichos, a la mitad de velocidad: 1
	jp pon_el_reloj		;55da
cosa_1:		; Los bichos no hacen dano a Jean
	ld a,001h		;55dd
	ld (0ec1fh),a		;55df   ; Jean, sin que le hagan nada los bichos: 1
	jp pon_el_reloj		;55e2
cosa_2:		; Los bichos no persiguen a Jean
	ld a,001h		;55e5
	ld (0ec1eh),a		;55e7   ; los bichos, sin perseguir a Jean: 1
	jp pon_el_reloj		;55ea
cosa_6:		; 64 de fuerza para Picot
	ld a,040h		;55ed
	call suma_a_picot		;55ef   ; A, con signo, a la fuerza de Picot
	jp pon_el_reloj		;55f2
cosa_4:		; A volar: el boton sube
	ld a,001h		;55f5
	ld (0ec1ch),a		;55f7   ; si se vuela: 1 bajando, 2 subiendo: 1
	xor a			;55fa
	ld (0e006h),a		;55fb   ; el vuelo se ha acabado: Jean baja en cuanto quepa encima de Picot: a cero
	jp pon_el_reloj		;55fe
cosa_5:		; 64 de fuerza para Jean
	ld a,040h		;5601
	call suma_a_jean		;5603   ; A, con signo, a la fuerza de Jean
	jp pon_el_reloj		;5606
cosa_7:		; Marie: el final
	call escena_final		;5609   ; picot se convierte en Marie, y sigue hasta que se apriete una tecla
	ld a,001h		;560c   ; 1: se acaba la partida
	ret			;560e
una_llave:
	call coge_la_llave		;560f   ; apunta la llave y ensena en el marcador su trozo: las ocho juntas son una tarjeta con las
pon_el_reloj:
	ld a,(0e04ch)		;5612   ; la cosa que se acaba de coger
	call pinta_la_cosa		;5615   ; el dibujo, en el marcador
	ld hl,000ffh		;5618   ; 255 vueltas
	ld (0e009h),hl		;561b   ; guarda vueltas que le quedan a la cosa que esta en marcha
	xor a			;561e   ; devuelve 0
	ret			;561f
pinta_la_cosa:		; El dibujo de la cosa en "ITEMS"; con 0xFF, lo borra
	inc a			;5620
	jp nz,dibujo_de_la_cosa		;5621
	ld hl,0e12ah		;5624   ; 0xE12A: 64 bytes a cero
	jp pinta_en_items		;5627
dibujo_de_la_cosa:
	ld hl,0eb7ah		;562a   ; que dibujo lleva la cosa
	ld l,(hl)			;562d   ; el que tiene en la sala
	ld h,000h		;562e
	add hl,hl			;5630   ; dos bytes por direccion
	ld bc,0721eh		;5631   ; el dibujo de cada bloque: 0 a 0x1E los de las salas, 0x20 y 0x21 el ladrillo, 0x2D y 0x2E las cajas, 0x32 a 0x39 las cosas
	add hl,bc			;5634
	ld a,(hl)			;5635   ; los dos bytes de la tabla, en HL
	inc hl			;5636
	ld h,(hl)			;5637
	ld l,a			;5638
pinta_en_items:
	ld c,l			;5639
	ld b,h			;563a
	ld e,001h		;563b   ; debajo de "ITEMS"
	ld a,00ah		;563d   ; la fila
	call pinta_un_dibujo		;563f   ; el dibujo BC de 16 x 16 en la fila A y la columna E
	ret			;5642

; ----------------------------------------------------------------------
; ===== PUNTOS Y FUERZA =====
; ----------------------------------------------------------------------
suma_puntos:		; A centenas de puntos, y las vidas que tocan
	ld c,071h		;5643   ; cian
	push bc			;5645
	ld c,002h		;5646
	push bc			;5648
	ld c,a			;5649   ; los de ahora
	ld b,000h		;564a
	ld hl,(0eb6ch)		;564c   ; los puntos, en centenas
	add hl,bc			;564f
	ld (0eb6ch),hl		;5650   ; guarda los puntos, en centenas
	ld e,005h		;5653   ; cinco cifras
	ld c,018h		;5655   ; delante de los dos ceros fijos
	call pinta_un_numero		;5657   ; HL con C cifras en la columna E
	pop bc			;565a   ; fuera los parametros de la pila
	pop bc			;565b
	ld hl,(0e000h)		;565c   ; los puntos de la proxima vida, en centenas
	ex de,hl			;565f
	ld hl,(0eb6ch)		;5660   ; los puntos, en centenas
	ld a,e			;5663   ; contra los de la proxima vida
	sub l			;5664   ; la resta de 16 bits, para comparar
	ld a,d			;5665
	sbc a,h			;5666
	ret nc			;5667
	ld hl,(0e000h)		;5668   ; los puntos de la proxima vida, en centenas
	ld a,l			;566b   ; la primera, a los 200
	sub 0c8h		;566c
	or h			;566e
	jp nz,cada_quinientos		;566f
	ld hl,0012ch		;5672   ; 300 mas: la segunda a los 500
	jp apunta_la_proxima		;5675
cada_quinientos:
	ld hl,001f4h		;5678   ; y luego cada 500
apunta_la_proxima:
	ex de,hl			;567b
	ld hl,(0e000h)		;567c   ; los puntos de la proxima vida, en centenas
	add hl,de			;567f
	ld (0e000h),hl		;5680   ; guarda los puntos de la proxima vida, en centenas
	ld a,(0e008h)		;5683   ; las vidas de reserva de Jean
	cp 009h		;5686   ; nueve como mucho
	jp nc,pinta_y_vuelve		;5688
	ld hl,0e008h		;568b   ; las vidas de reserva de Jean
	inc (hl)			;568e   ; una vida mas
pinta_y_vuelve:
	call pinta_a_jean_en_el_marcador		;568f   ; su barra y sus vidas
	ret			;5692
pinta_a_jean_en_el_marcador:		; Su barra y sus vidas
	ld a,(0eb70h)		;5693   ; la fuerza de Jean, hasta 63
	and 03fh		;5696   ; la barra, de 0 a 63
	ld e,a			;5698   ; los puntos
	xor a			;5699
	call pinta_la_barra		;569a   ; la barra de la fila A: E puntos, 16 por casilla, cuatro casillas
	ld c,0f1h		;569d   ; blanco
	push bc			;569f
	ld c,000h		;56a0
	push bc			;56a2
	ld c,017h		;56a3   ; columna 23
	ld e,001h		;56a5   ; una cifra
	ld hl,0e008h		;56a7   ; las vidas de reserva de Jean
	ld l,(hl)			;56aa
	ld h,000h		;56ab
	call pinta_un_numero		;56ad   ; HL con C cifras en la columna E
	pop bc			;56b0   ; fuera los parametros de la pila
	pop bc			;56b1
	ret			;56b2
pinta_a_picot_en_el_marcador:		; Su barra, su nivel y su color
	ld hl,(0ec43h)		;56b3   ; la fuerza de Picot, hasta 255
	ld a,l			;56b6
	rrca			;56b7   ; entre cuatro
	rrca			;56b8
	and 03fh		;56b9
	ld e,a			;56bb   ; los puntos
	ld a,001h		;56bc   ; la segunda fila
	call pinta_la_barra		;56be   ; la barra de la fila A: E puntos, 16 por casilla, cuatro casillas
	ld hl,(0ec43h)		;56c1   ; la fuerza de Picot, hasta 255
	ld de,00040h		;56c4   ; entre 64
	call divide_con_signo		;56c7   ; HL entre DE, con signo
	inc l			;56ca   ; mas uno: el nivel, de 1 a 4
	ld a,l			;56cb
	ld (0ec41h),a		;56cc   ; guarda el nivel de Picot, de 1 a 4: uno por cada 64 de fuerza
	ld l,a			;56cf
	ld h,000h		;56d0
	ld bc,075e2h		;56d2   ; el color de ese nivel
	add hl,bc			;56d5
	ld e,(hl)			;56d6   ; el byte
	ld hl,01b0fh		;56d7   ; el sprite 3, en las dos tablas: el cuerpo de Picot
	push de			;56da
	call escribe_vram		;56db   ; E, en la direccion HL de la VRAM
	pop de			;56de
	ld hl,01bafh		;56df
	call escribe_vram		;56e2   ; E, en la direccion HL de la VRAM
	ret			;56e5

; ----------------------------------------------------------------------
; DATOS txt_jx: "JX". En la calle el marcador pone "EX" (0x5182), y en las
;   demas salas entre pisos, "JX"
;   0x56e6..0x56e9  (3 bytes)
DATA_txt_jx:
	defb 04ah,058h,000h	; 56e6

; ======================================================================
; CODIGO 0x56e9..0x572b  (66 bytes)
; ======================================================================


pinta_el_piso:		; El numero de piso y de sala, arriba a la derecha
	ld a,(0e00eh)		;56e9   ; el numero de sala JX, o 0 en un piso
	or a			;56ec   ; mira si es cero
	jp z,numero_de_sala		;56ed
	ld c,0b1h		;56f0   ; amarillo
	push bc			;56f2
	ld c,003h		;56f3
	push bc			;56f5
	ld c,01ah		;56f6   ; cuantas cifras
	ld e,002h		;56f8   ; la columna
	ld hl,0e00eh		;56fa   ; en las JX, el numero de sala menos uno
	ld l,(hl)			;56fd
	ld h,000h		;56fe
	dec hl			;5700
	call pinta_un_numero		;5701   ; HL con C cifras en la columna E
	pop bc			;5704   ; fuera los parametros de la pila
	pop bc			;5705
	ld c,0b1h		;5706   ; y detras
	push bc			;5708
	ld c,003h		;5709   ; la fila
	ld e,01dh		;570b   ; la columna
	ld hl,056e6h		;570d   ; "JX"
	call pinta_un_texto		;5710   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;5713   ; fuera los parametros de la pila
	ret			;5714
numero_de_sala:
	ld c,0b1h		;5715   ; en los pisos, solo la columna: el piso ya esta escrito desde la JX
	push bc			;5717
	ld c,003h		;5718
	push bc			;571a
	ld c,01dh		;571b   ; columna 29
	ld e,002h		;571d   ; dos cifras
	ld hl,0eb6eh		;571f   ; la columna de la sala en el piso
	ld l,(hl)			;5722
	ld h,000h		;5723
	call pinta_un_numero		;5725   ; HL con C cifras en la columna E
	pop bc			;5728   ; fuera los parametros de la pila
	pop bc			;5729
	ret			;572a

; ----------------------------------------------------------------------
; DATOS estados_de_jean: Las rutinas de los dieciseis estados de Jean, de 0x30
;   a 0x3F
;   0x572b..0x574b  (32 bytes)
DATA_estados_de_jean:
	defw 05d02h,05c38h,05ccdh,05785h	; 572b  -> jean_montado jean_aterriza jean_cae jean_vuela
	defw 057cah,057cah,057cah,058e6h	; 5733  -> jean_en_el_suelo jean_en_el_suelo jean_en_el_suelo jean_salta_de_lado
	defw 059fah,058e6h,05b01h,05ad3h	; 573b  -> jean_salta jean_salta_de_lado jean_empuja jean_cae_muerto
	defw 05aeeh,05d6dh,05d6dh,05a81h	; 5743  -> jean_muerto jean_golpeado jean_golpeado jean_aplastado

; ======================================================================
; CODIGO 0x574b..0x57c4  (121 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== JEAN =====
; Jean tiene un estado, que casi siempre es la cifra de la direccion que se empuja: 0x30 montado en Picot, 0x31 aterriza, 0x32 cae, 0x33 vuela, 0x34 y 0x36 anda, 0x35 quieto, 0x37 y 0x39 salta de lado, 0x38 salta, 0x3A empuja a Picot, 0x3B cae muerto, 0x3C muerto, 0x3D y 0x3E golpeado, 0x3F aplastado. Cada rutina devuelve 0 (sigue), 1 (ha muerto) o el estado nuevo.
; ----------------------------------------------------------------------
mueve_a_jean_un_paso:		; Llama a la rutina de su estado; 0 si se ha muerto
	ld hl,vuelta_del_estado		;574b   ; la vuelta, en la pila
	push hl			;574e
	ld a,(0ec29h)		;574f   ; el estado de Jean
	sub 030h		;5752   ; el estado, desde 0x30
	ld l,a			;5754
	ld h,000h		;5755
	add hl,hl			;5757   ; dos bytes por direccion
	ld bc,0572bh		;5758   ; dos bytes por estado
	add hl,bc			;575b
	ld c,(hl)			;575c   ; los dos bytes de la tabla
	inc hl			;575d
	ld b,(hl)			;575e
	push bc			;575f
	ld a,(0ec2ch)		;5760   ; hacia donde mira
	sub 035h		;5763   ; 255, 0 o 1
	ret			;5765   ; salta a la rutina
vuelta_del_estado:
	or a			;5766   ; 0: sigue en el mismo
	jp z,paso_siguiente		;5767
	cp 001h		;576a   ; 1: se acabo
	jp nz,estado_nuevo		;576c
	xor a			;576f   ; devuelve 0
	ret			;5770
estado_nuevo:
	ld (0ec29h),a		;5771   ; otro: vuelve a empezar con el
	xor a			;5774
	ld (0ec2ah),a		;5775   ; vueltas que lleva Jean en ese estado: a cero
	jp mueve_a_jean_un_paso		;5778   ; y otra vuelta
paso_siguiente:
	ld hl,0ec2ah		;577b   ; un paso mas
	inc (hl)			;577e   ; uno mas
	call pinta_a_jean		;577f   ; lo pinta
	ld a,001h		;5782   ; devuelve 1
	ret			;5784
jean_vuela:		; Sube medio paso, si hay hueco
	ld a,(0ec3ah)		;5785   ; vueltas que Picot lleva esperando
	inc a			;5788
	ld (0ec3ah),a		;5789   ; guarda vueltas que Picot lleva esperando
	cp 002h		;578c   ; una de cada dos vueltas
	jp c,dibujo_del_vuelo		;578e
	xor a			;5791
	ld (0ec3ah),a		;5792   ; vueltas que Picot lleva esperando: a cero
	ld a,(0ec26h)		;5795   ; la y de Jean, en cuartos de celda
	ld e,a			;5798   ; la y
	ld a,(0ec25h)		;5799   ; la x de Jean, en cuartos de celda
	call sin_techo		;579c   ; mira si hay techo
	or a			;579f
	jp z,dibujo_del_vuelo		;57a0   ; no
	ld hl,0ec26h		;57a3   ; la y de Jean, en cuartos de celda
	dec (hl)			;57a6   ; arriba
dibujo_del_vuelo:
	ld a,(0ec2ah)		;57a7   ; vueltas que lleva Jean en ese estado
	and 003h		;57aa   ; cuatro dibujos
	inc a			;57ac
	inc a			;57ad
	ld l,a			;57ae
	ld h,000h		;57af
	add hl,hl			;57b1   ; dos bytes por direccion
	ld bc,07460h		;57b2   ; tambien los del vuelo
	add hl,bc			;57b5
	ld a,(hl)			;57b6   ; los dos bytes de la tabla, en HL
	inc hl			;57b7
	ld h,(hl)			;57b8
	ld l,a			;57b9
	ld (0ec23h),hl		;57ba   ; guarda el dibujo de Jean
	ld a,001h		;57bd   ; se puede cambiar de estado
	ld (0ec2bh),a		;57bf   ; si Jean puede cambiar de estado (0, no): 1
	xor a			;57c2   ; devuelve 0
	ret			;57c3

; ----------------------------------------------------------------------
; DATOS estados_en_el_suelo: Las rutinas de 0x34, 0x35 y 0x36 cuando hay suelo
;   0x57c4..0x57ca  (6 bytes)
DATA_estados_en_el_suelo:
	defw 05ba7h,05d46h,05ba7h	; 57c4  -> jean_anda jean_quieto jean_anda

; ======================================================================
; CODIGO 0x57ca..0x58ce  (260 bytes)
; ======================================================================


jean_en_el_suelo:		; Anda o esta quieto; si no hay suelo, cae
	ld (0e04dh),a		;57ca   ; hacia donde
	ld a,(0ec1ch)		;57cd   ; subiendo en el vuelo no cae
	cp 002h		;57d0   ; mira si es 2
	jp z,hay_suelo		;57d2
	call cae		;57d5   ; hay algo debajo?
	or a			;57d8
	jp z,hay_suelo		;57d9   ; no
	ld a,032h		;57dc   ; no: a caer
	ret			;57de
hay_suelo:
	ld hl,vuelta_sin_mas		;57df   ; la vuelta, en la pila
	push hl			;57e2
	ld a,(0ec29h)		;57e3   ; el estado de Jean
	sub 034h		;57e6
	ld l,a			;57e8
	ld h,000h		;57e9
	add hl,hl			;57eb   ; dos bytes por direccion
	ld bc,057c4h		;57ec   ; dos bytes por estado
	add hl,bc			;57ef
	ld c,(hl)			;57f0   ; los dos bytes de la tabla
	inc hl			;57f1
	ld b,(hl)			;57f2
	push bc			;57f3
	ld a,(0e04dh)		;57f4   ; el paso de Jean, guardado
	ret			;57f7   ; salta a la rutina
vuelta_sin_mas:
	ret			;57f8
cae:		; 1 si Jean no tiene nada debajo: ni suelo ni Picot. Si le falta poco para caber en un hueco, lo coloca
	ld a,(0ec25h)		;57f9   ; la x de Jean, en cuartos de celda
	ld (0e04eh),a		;57fc   ; guarda la x que se prueba
	and 003h		;57ff   ; cuanto se sale de la celda
	ld e,a			;5801
	ld a,(0ec26h)		;5802   ; la y de Jean, en cuartos de celda
	ld c,a			;5805
	ld a,c			;5806   ; a media celda de altura no hay suelo
	and 003h		;5807   ; los dos bits bajos
	jp nz,mira_si_pisa_a_picot		;5809
	push bc			;580c
	ld a,(0e04eh)		;580d   ; la x que se prueba
	rrca			;5810   ; a celdas
	rrca			;5811
	and 03fh		;5812
	ld b,a			;5814   ; la celda de abajo
	ld a,c			;5815
	add a,a			;5816   ; 16 celdas por fila
	add a,a			;5817
	add a,010h		;5818   ; una fila mas abajo
	add a,b			;581a   ; mas la columna
	ld c,a			;581b
	ld b,000h		;581c
	ld hl,0e06ah		;581e   ; el mapa, una fila mas abajo
	add hl,bc			;5821
	ld a,(hl)			;5822   ; la celda de abajo
	and 080h		;5823   ; maciza?
	pop bc			;5825
	or a			;5826
	jp z,mira_la_otra		;5827
	ld a,e			;582a
	cp 002h		;582b
	jp c,pisa_suelo		;582d   ; a medias entre dos celdas
	inc hl			;5830   ; la de al lado
	ld a,(hl)			;5831   ; la siguiente
	and 080h		;5832   ; el bit 7
	jp nz,pisa_suelo		;5834
	ld a,c			;5837   ; un cuarto por debajo
	inc a			;5838
	ld e,a			;5839   ; la y
	ld a,(0e04eh)		;583a   ; la x que se prueba
	add a,003h		;583d   ; hacia la celda de la derecha
	and 0fch		;583f   ; a la celda de la derecha
	ld (0e04eh),a		;5841   ; guarda la x que se prueba
	call toca_a_picot		;5844   ; si no esta Picot
	or a			;5847
	jp z,corre_a_la_derecha		;5848   ; no
pisa_suelo:
	xor a			;584b   ; devuelve 0
	ret			;584c
corre_a_la_derecha:
	ld a,(0e04eh)		;584d   ; la x que se prueba
	ld (0ec25h),a		;5850   ; guarda la x de Jean, en cuartos de celda
	ld a,001h		;5853   ; devuelve 1
	ret			;5855
mira_la_otra:
	inc hl			;5856
	ld a,(hl)			;5857   ; la de al lado
	and 080h		;5858   ; el bit 7
	jp z,mira_si_pisa_a_picot		;585a
	ld a,e			;585d
	cp 003h		;585e
	jp z,pisa_suelo_2		;5860
	ld a,c			;5863   ; un cuarto por debajo
	inc a			;5864
	ld e,a			;5865   ; la y
	ld a,(0e04eh)		;5866   ; la x que se prueba
	and 0fch		;5869   ; hacia la de la izquierda
	ld (0e04eh),a		;586b   ; guarda la x que se prueba
	call toca_a_picot		;586e   ; si no esta Picot
	or a			;5871
	jp z,corre_a_la_izquierda		;5872   ; no
pisa_suelo_2:
	xor a			;5875   ; devuelve 0
	ret			;5876
corre_a_la_izquierda:
	ld a,(0e04eh)		;5877   ; la x que se prueba
	ld (0ec25h),a		;587a   ; guarda la x de Jean, en cuartos de celda
	ld a,001h		;587d   ; devuelve 1
	ret			;587f
mira_si_pisa_a_picot:
	ld a,(0ec33h)		;5880   ; Picot, justo debajo
	sub c			;5883   ; cuanto mas abajo esta Picot
	cp 004h		;5884
	jp nz,no_pisa_nada		;5886
	ld a,(0e04eh)		;5889   ; la x que se prueba
	ld hl,0ec32h		;588c   ; y a menos de una celda de lado
	sub (hl)			;588f   ; cuanto mas a la derecha esta Jean
	ld l,a			;5890
	ld a,l			;5891
	add a,003h		;5892
	cp 007h		;5894
	jp c,pisa_a_picot		;5896
no_pisa_nada:
	ld a,001h		;5899   ; devuelve 1
	ret			;589b
pisa_a_picot:
	ld a,l			;589c
	inc a			;589d   ; entre -1 y 1
	cp 003h		;589e   ; casi centrado
	jp c,pisa		;58a0
	ld a,c			;58a3   ; un cuarto por debajo
	inc a			;58a4
	ld e,a			;58a5
	ld a,l			;58a6
	cp 004h		;58a7
	jp nc,al_otro_lado		;58a9
	ld hl,00004h		;58ac   ; hacia un lado
	jp resbala_de_picot		;58af
al_otro_lado:
	ld hl,000fch		;58b2
resbala_de_picot:
	ld a,(0ec32h)		;58b5   ; la x de Picot
	add a,l			;58b8   ; a ese lado
	ld (0e04eh),a		;58b9   ; guarda la x que se prueba
	call choca_con_la_sala		;58bc   ; si no cabe al lado
	or a			;58bf
	jp z,cae_al_lado		;58c0   ; no
pisa:
	xor a			;58c3   ; devuelve 0
	ret			;58c4
cae_al_lado:
	ld a,(0e04eh)		;58c5   ; la x que se prueba
	ld (0ec25h),a		;58c8   ; guarda la x de Jean, en cuartos de celda
	ld a,001h		;58cb   ; devuelve 1
	ret			;58cd

; ----------------------------------------------------------------------
; DATOS salto_en_x: Los doce pasos del salto: lo que avanza
;   0x58ce..0x58da  (12 bytes)
DATA_salto_en_x:
	defb 000h,000h,000h,002h,001h,001h,001h,001h,002h,000h,000h,000h	; 58ce  ............

; ----------------------------------------------------------------------
; DATOS salto_en_y: Lo que sube (255) o baja (1)
;   0x58da..0x58e6  (12 bytes)
DATA_salto_en_y:
	defb 0ffh,0ffh,0ffh,0ffh,000h,000h,000h,000h,001h,001h,001h,001h	; 58da  ............

; ======================================================================
; CODIGO 0x58e6..0x5dc9  (1251 bytes)
; ======================================================================


jean_salta_de_lado:
	ld hl,0ec29h		;58e6   ; el estado de Jean
	ld a,(0eb6ah)		;58e9   ; hay que seguir empujando hacia ahi
	cp (hl)			;58ec   ; contra el estado de Jean
	jp nz,deja_de_saltar		;58ed
	ld a,(0ec2ah)		;58f0   ; vueltas que lleva Jean en ese estado
	cp 00ch		;58f3   ; doce pasos
	jp c,sigue_saltando		;58f5
deja_de_saltar:
	ld a,032h		;58f8   ; a caer
	ret			;58fa
sigue_saltando:
	ld a,(0ec29h)		;58fb   ; el estado de Jean
	sub 038h		;58fe   ; 255 a la izquierda, 1 a la derecha
	ld (0e04fh),a		;5900   ; guarda 1 si salta a la derecha
	add a,035h		;5903   ; hacia donde caeria
	ld (0ec2ch),a		;5905   ; guarda hacia donde mira o cae Jean
	xor a			;5908
	ld (0ec2bh),a		;5909   ; si Jean puede cambiar de estado (0, no): a cero
	ld a,(0ec2ah)		;590c   ; vueltas que lleva Jean en ese estado
	cp 004h		;590f   ; desde el cuarto paso
	jp c,mira_el_paso_del_salto		;5911
	call encima_de_picot		;5914   ; si cae encima de Picot
	or a			;5917
	jp z,mira_el_paso_del_salto		;5918   ; no
	ld a,031h		;591b   ; aterriza en el
	ret			;591d
mira_el_paso_del_salto:
	ld hl,0ec2ah		;591e   ; vueltas que lleva Jean en ese estado
	ld c,(hl)			;5921
	ld b,000h		;5922
	ld hl,058dah		;5924   ; lo que sube o baja
	add hl,bc			;5927
	ld a,(0ec26h)		;5928   ; la y de Jean, en cuartos de celda
	add a,(hl)			;592b
	ld (0e051h),a		;592c   ; guarda la y a la que salta
	ld e,a			;592f
	push af			;5930
	ld a,(0e04fh)		;5931   ; 1 si salta a la derecha
	dec a			;5934
	jp nz,salto_a_la_izquierda		;5935
	ld hl,0ec2ah		;5938   ; vueltas que lleva Jean en ese estado
	ld c,(hl)			;593b
	ld b,000h		;593c
	ld hl,058ceh		;593e   ; lo que avanza
	add hl,bc			;5941
	ld a,(hl)			;5942
	jp prueba_el_paso_del_salto		;5943
salto_a_la_izquierda:
	ld hl,0ec2ah		;5946   ; vueltas que lleva Jean en ese estado
	ld c,(hl)			;5949
	ld b,000h		;594a
	ld hl,058ceh		;594c   ; los doce pasos del salto: lo que avanza
	add hl,bc			;594f
	xor a			;5950   ; al reves
	sub (hl)			;5951
prueba_el_paso_del_salto:
	ld hl,0ec25h		;5952   ; la x de Jean, en cuartos de celda
	add a,(hl)			;5955   ; mas la x de Jean, en cuartos de celda
	ld (0e050h),a		;5956   ; guarda la x a la que salta
	call choca_con_la_sala		;5959   ; si choca con algo
	pop de			;595c
	ld e,d			;595d
	or a			;595e
	jp nz,choca_en_el_salto		;595f   ; si
	ld a,(0e050h)		;5962   ; la x a la que salta
	call toca_a_picot		;5965   ; o con Picot
	or a			;5968
	jp z,da_el_paso_del_salto		;5969   ; no
choca_en_el_salto:
	ld a,(0ec2ah)		;596c   ; en el primer paso no se mueve, pero sigue saltando
	or a			;596f
	jp nz,prueba_mas_arriba		;5970
	ld a,(0ec2ch)		;5973   ; hacia donde mira o cae Jean
	ld (0ec2bh),a		;5976   ; guarda si Jean puede cambiar de estado (0, no)
	ret			;5979
prueba_mas_arriba:
	ld a,(0ec2ah)		;597a   ; vueltas que lleva Jean en ese estado
	cp 003h		;597d   ; a mitad del salto
	jp c,cae_del_salto		;597f
	ld a,(0ec2ah)		;5982   ; vueltas que lleva Jean en ese estado
	cp 009h		;5985   ; mira si es 9 o mas
	jp nc,cae_del_salto		;5987
	ld a,(0e051h)		;598a   ; la y a la que salta
	dec a			;598d   ; un cuarto de celda mas arriba
	ld (0e051h),a		;598e   ; guarda la y a la que salta
	ld e,a			;5991   ; la y
	push af			;5992
	ld a,(0e050h)		;5993   ; la x a la que salta
	call choca_con_la_sala		;5996   ; si cabe
	pop de			;5999
	ld e,d			;599a
	or a			;599b
	jp nz,prueba_mas_abajo		;599c   ; si
	ld a,(0e050h)		;599f   ; la x a la que salta
	call toca_a_picot		;59a2   ; 1 si la x (A) y la y (E) estan a menos de una celda de Picot
	or a			;59a5
	jp z,da_el_paso_del_salto		;59a6   ; no
prueba_mas_abajo:
	ld a,(0e051h)		;59a9   ; la y a la que salta
	inc a			;59ac   ; un cuarto mas abajo
	inc a			;59ad
	ld (0e051h),a		;59ae   ; guarda la y a la que salta
	ld e,a			;59b1   ; la y
	push af			;59b2
	ld a,(0e050h)		;59b3   ; la x a la que salta
	call choca_con_la_sala		;59b6   ; si cabe
	pop de			;59b9
	ld e,d			;59ba
	or a			;59bb
	jp nz,cae_del_salto		;59bc   ; si
	ld a,(0e050h)		;59bf   ; la x a la que salta
	call toca_a_picot		;59c2   ; 1 si la x (A) y la y (E) estan a menos de una celda de Picot
	or a			;59c5
	jp z,da_el_paso_del_salto		;59c6   ; no
cae_del_salto:
	ld a,032h		;59c9   ; devuelve 0x32
	ret			;59cb
da_el_paso_del_salto:
	ld a,(0e050h)		;59cc   ; la x a la que salta
	ld (0ec25h),a		;59cf   ; guarda la x de Jean, en cuartos de celda
	ld a,(0e051h)		;59d2   ; la y a la que salta
	ld (0ec26h),a		;59d5   ; guarda la y de Jean, en cuartos de celda
	ld hl,0ec2ah		;59d8   ; vueltas que lleva Jean en ese estado
	ld l,(hl)			;59db
	ld h,000h		;59dc
	add hl,hl			;59de   ; dos bytes por dibujo
	ex de,hl			;59df
	ld a,(0e04fh)		;59e0   ; 1 si salta a la derecha
	dec a			;59e3
	jp nz,dibujos_a_la_izquierda		;59e4
	ld hl,0739ch		;59e7   ; hacia la derecha
	jp pon_el_dibujo_del_salto		;59ea
dibujos_a_la_izquierda:
	ld hl,073b4h		;59ed   ; jean salta izquierda
pon_el_dibujo_del_salto:
	add hl,de			;59f0
	ld a,(hl)			;59f1   ; los dos bytes de la tabla, en HL
	inc hl			;59f2
	ld h,(hl)			;59f3
	ld l,a			;59f4
	ld (0ec23h),hl		;59f5   ; guarda el dibujo de Jean
	xor a			;59f8   ; devuelve 0
	ret			;59f9
jean_salta:		; Salta en el sitio: cuatro cuartos de celda arriba y otros cuatro abajo
	ld a,(0eb6ah)		;59fa   ; hacia donde se empuja, con la cifra del teclado numerico
	cp 035h		;59fd   ; empujando abajo se corta
	jp nz,sigue_el_salto_recto		;59ff
	ld a,032h		;5a02   ; devuelve 0x32
	ret			;5a04
sigue_el_salto_recto:
	ld a,(0ec2ah)		;5a05   ; vueltas que lleva Jean en ese estado
	cp 00ah		;5a08   ; diez pasos
	jp nz,paso_del_salto_recto		;5a0a
	ld a,035h		;5a0d
	ld (0ec2bh),a		;5a0f   ; si Jean puede cambiar de estado (0, no): 0x35
	ret			;5a12
paso_del_salto_recto:
	xor a			;5a13
	ld (0ec2bh),a		;5a14   ; si Jean puede cambiar de estado (0, no): a cero
	ld (0ec2dh),a		;5a17   ; si esta llamando a Picot: a cero
	ld a,(0ec2ah)		;5a1a   ; vueltas que lleva Jean en ese estado
	cp 004h		;5a1d   ; los cuatro primeros suben
	jp nc,baja_un_paso		;5a1f
	ld a,(0ec26h)		;5a22   ; la y de Jean, en cuartos de celda
	dec a			;5a25
	ld e,a			;5a26   ; la y
	ld a,(0ec25h)		;5a27   ; la x de Jean, en cuartos de celda
	call toca_a_picot		;5a2a   ; si choca con Picot
	or a			;5a2d
	jp nz,corta_el_salto_recto		;5a2e   ; si
	ld a,(0ec26h)		;5a31   ; la y de Jean, en cuartos de celda
	ld e,a			;5a34   ; la y
	ld a,(0ec25h)		;5a35   ; la x de Jean, en cuartos de celda
	call sin_techo		;5a38   ; o con el techo
	or a			;5a3b
	jp nz,sube_un_paso		;5a3c   ; si
corta_el_salto_recto:
	ld a,032h		;5a3f   ; devuelve 0x32
	ret			;5a41
sube_un_paso:
	ld hl,0ec26h		;5a42   ; la y de Jean, en cuartos de celda
	dec (hl)			;5a45   ; uno menos
	jp pon_el_dibujo_del_salto_recto		;5a46
baja_un_paso:
	call cae		;5a49   ; si no hay nada debajo
	or a			;5a4c
	jp z,ha_llegado_abajo		;5a4d   ; no
	ld a,(0ec2ah)		;5a50   ; vueltas que lleva Jean en ese estado
	cp 008h		;5a53   ; hasta el octavo
	jp c,baja_de_verdad		;5a55
	ld a,032h		;5a58   ; devuelve 0x32
	ret			;5a5a
baja_de_verdad:
	ld hl,0ec26h		;5a5b   ; la y de Jean, en cuartos de celda
	inc (hl)			;5a5e   ; uno mas
	jp pon_el_dibujo_del_salto_recto		;5a5f
ha_llegado_abajo:
	ld a,(0ec2ah)		;5a62   ; vueltas que lleva Jean en ese estado
	cp 008h		;5a65   ; mira si es 8 o mas
	jp nc,pon_el_dibujo_del_salto_recto		;5a67
	ld a,032h		;5a6a   ; devuelve 0x32
	ret			;5a6c
pon_el_dibujo_del_salto_recto:
	ld hl,0ec2ah		;5a6d   ; vueltas que lleva Jean en ese estado
	ld l,(hl)			;5a70
	ld h,000h		;5a71
	add hl,hl			;5a73   ; dos bytes por direccion
	ld bc,07460h		;5a74   ; tambien los del vuelo
	add hl,bc			;5a77
	ld a,(hl)			;5a78   ; los dos bytes de la tabla, en HL
	inc hl			;5a79
	ld h,(hl)			;5a7a
	ld l,a			;5a7b
	ld (0ec23h),hl		;5a7c   ; guarda el dibujo de Jean
	xor a			;5a7f   ; devuelve 0
	ret			;5a80
jean_aplastado:		; Picot le ha caido encima: 62 vueltas en el suelo
	ld a,(0ec2ah)		;5a81   ; vueltas que lleva Jean en ese estado
	or a			;5a84   ; mira si es cero
	jp nz,dibujo_del_aplastado		;5a85
	ld a,002h		;5a88   ; el sonido 1
	ld (0eb74h),a		;5a8a   ; los sonidos pedidos, uno por bit: 2
dibujo_del_aplastado:
	ld a,(0ec2ah)		;5a8d   ; vueltas que lleva Jean en ese estado
	cp 00ah		;5a90   ; mira si es 0x0A o mas
	jp nc,ultimo_dibujo_del_aplastado		;5a92
	ld a,(0ec2ah)		;5a95   ; vueltas que lleva Jean en ese estado
	jp pon_el_dibujo_del_aplastado		;5a98
ultimo_dibujo_del_aplastado:
	ld a,009h		;5a9b
pon_el_dibujo_del_aplastado:
	ld l,a			;5a9d
	ld h,000h		;5a9e
	add hl,hl			;5aa0   ; dos bytes por direccion
	ld bc,0740ah		;5aa1   ; jean aplastado dibujos
	add hl,bc			;5aa4
	ld a,(hl)			;5aa5   ; los dos bytes de la tabla, en HL
	inc hl			;5aa6
	ld h,(hl)			;5aa7
	ld l,a			;5aa8
	ld (0ec23h),hl		;5aa9   ; guarda el dibujo de Jean
	ld a,(0ec2ah)		;5aac   ; vueltas que lleva Jean en ese estado
	cp 03eh		;5aaf   ; cuando pasan
	jp nz,sigue_aplastado		;5ab1
	ld a,(0eb70h)		;5ab4   ; pierde la mitad de la fuerza
	rrca			;5ab7   ; la mitad
	and 07fh		;5ab8
	cpl			;5aba   ; cambia el signo
	inc a			;5abb
	call suma_a_jean		;5abc   ; A, con signo, a la fuerza de Jean
	call monta		;5abf   ; y acaba montado encima
	ld a,032h		;5ac2
	ld (0ec36h),a		;5ac4   ; el estado de Picot: 0x32
	xor a			;5ac7
	ld (0ec37h),a		;5ac8   ; el paso de Picot: a cero
	ld a,030h		;5acb
	ld (0ec2bh),a		;5acd   ; si Jean puede cambiar de estado (0, no): 0x30
	ret			;5ad0
sigue_aplastado:
	xor a			;5ad1   ; devuelve 0
	ret			;5ad2
jean_cae_muerto:		; Cae hasta el suelo
	call cae		;5ad3   ; 1 si Jean no tiene nada debajo: ni suelo ni Picot
	or a			;5ad6
	jp nz,sigue_cayendo_muerto		;5ad7   ; si
	ld a,002h		;5ada   ; el sonido 1
	ld (0eb74h),a		;5adc   ; los sonidos pedidos, uno por bit: 2
	ld a,03ch		;5adf   ; y se queda
	ret			;5ae1
sigue_cayendo_muerto:
	ld hl,(0742eh)		;5ae2
	ld (0ec23h),hl		;5ae5   ; guarda el dibujo de Jean
	ld hl,0ec26h		;5ae8   ; la y de Jean, en cuartos de celda
	inc (hl)			;5aeb   ; uno mas
	xor a			;5aec   ; devuelve 0
	ret			;5aed
jean_muerto:		; Treinta y dos vueltas en el suelo
	ld hl,(07430h)		;5aee
	ld (0ec23h),hl		;5af1   ; guarda el dibujo de Jean
	ld a,(0ec2ah)		;5af4   ; vueltas que lleva Jean en ese estado
	cp 020h		;5af7   ; mira si es otra cosa que 0x20
	jp nz,sigue_muerto		;5af9
	ld a,001h		;5afc   ; devuelve 1
	ret			;5afe
sigue_muerto:
	xor a			;5aff   ; devuelve 0
	ret			;5b00
jean_empuja:		; Empuja a Picot, que echa a andar o a rodar
	ld l,a			;5b01
	ld a,(0ec2ah)		;5b02   ; vueltas que lleva Jean en ese estado
	cp 005h		;5b05   ; los cinco primeros pasos, solo se ve
	jp c,primeros_pasos_del_empujon		;5b07
	ld a,(0ec33h)		;5b0a   ; la y de Picot
	ld c,a			;5b0d   ; la y de Picot
	ld a,(0ec32h)		;5b0e   ; la x de Picot
	ld e,a			;5b11   ; su x
	ld a,l			;5b12   ; hacia donde
	push hl			;5b13
	call puede_andar		;5b14   ; si Picot tiene sitio
	pop hl			;5b17
	or a			;5b18
	jp z,acaba_el_empujon		;5b19   ; no
	ld a,(0ec32h)		;5b1c   ; la x de Picot
	add a,l			;5b1f   ; Picot, un cuarto de celda
	ld (0ec32h),a		;5b20   ; guarda la x de Picot
	ld a,(0ec25h)		;5b23   ; la x de Jean, en cuartos de celda
	add a,l			;5b26   ; y Jean detras
	ld (0ec25h),a		;5b27   ; guarda la x de Jean, en cuartos de celda
	ld a,(0ec2ah)		;5b2a   ; vueltas que lleva Jean en ese estado
	cp 005h		;5b2d   ; la primera vez, otro mas
	jp nz,picot_echa_a_andar		;5b2f
	push hl			;5b32
	ld hl,0ec2ah		;5b33   ; vueltas que lleva Jean en ese estado
	inc (hl)			;5b36   ; uno mas
	pop hl			;5b37
	jp dibujos_del_empujon		;5b38
picot_echa_a_andar:
	ld a,008h		;5b3b   ; ocho vueltas sin hacer caso
	ld (0ec3bh),a		;5b3d   ; vueltas que Picot anda por el empujon: 8
acaba_el_empujon:
	ld a,(0ec25h)		;5b40   ; Jean, un cuarto atras
	sub l			;5b43   ; atras
	ld (0ec25h),a		;5b44   ; guarda la x de Jean, en cuartos de celda
	ld a,(0ec2ch)		;5b47   ; hacia donde mira o cae Jean
	ld (0ec3ch),a		;5b4a   ; Picot, hacia donde se le ha empujado
	ld (0ec39h),a		;5b4d   ; guarda hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld (0ec36h),a		;5b50   ; guarda el estado de Picot
	ld a,(0ec41h)		;5b53   ; el nivel de Picot, de 1 a 4: uno por cada 64 de fuerza
	cp 003h		;5b56   ; desde el nivel 3
	jp c,no_rueda		;5b58
	ld a,001h		;5b5b
	jp apunta_si_rueda		;5b5d
no_rueda:
	xor a			;5b60
apunta_si_rueda:
	ld (0ec40h),a		;5b61   ; rueda
	ld a,001h		;5b64
	ld (0ec2bh),a		;5b66   ; si Jean puede cambiar de estado (0, no): 1
	ld a,035h		;5b69   ; devuelve 0x35
	ret			;5b6b
primeros_pasos_del_empujon:
	ld a,(0ec2ah)		;5b6c   ; vueltas que lleva Jean en ese estado
	cp 002h		;5b6f   ; en el tercero, un paso adelante
	jp nz,dibujos_del_empujon		;5b71
	ld a,(0ec25h)		;5b74   ; la x de Jean, en cuartos de celda
	add a,l			;5b77
	ld (0ec25h),a		;5b78   ; guarda la x de Jean, en cuartos de celda
dibujos_del_empujon:
	ld a,(0ec2ah)		;5b7b   ; vueltas que lleva Jean en ese estado
	rrca			;5b7e   ; un dibujo cada dos vueltas
	and 07fh		;5b7f
	ld b,a			;5b81
	ld a,l			;5b82   ; 0 a la izquierda, 2 a la derecha
	inc a			;5b83
	add a,a			;5b84
	add a,b			;5b85   ; cuatro dibujos por lado
	ld l,a			;5b86
	ld h,000h		;5b87
	push hl			;5b89
	add hl,hl			;5b8a   ; dos bytes por direccion
	ld bc,073fah		;5b8b   ; el de Jean
	add hl,bc			;5b8e
	ld a,(hl)			;5b8f   ; los dos bytes de la tabla, en HL
	inc hl			;5b90
	ld h,(hl)			;5b91
	ld l,a			;5b92
	ld (0ec23h),hl		;5b93   ; guarda el dibujo de Jean
	pop hl			;5b96
	ld h,000h		;5b97
	add hl,hl			;5b99   ; dos bytes por direccion
	ld bc,074bch		;5b9a   ; y el de Picot
	add hl,bc			;5b9d
	ld a,(hl)			;5b9e   ; los dos bytes de la tabla, en HL
	inc hl			;5b9f
	ld h,(hl)			;5ba0
	ld l,a			;5ba1
	ld (0ec30h),hl		;5ba2   ; guarda el dibujo de Picot
	xor a			;5ba5   ; devuelve 0
	ret			;5ba6
jean_anda:
	ld a,(0ec29h)		;5ba7   ; hacia donde cae si le dan
	ld (0ec2ch),a		;5baa   ; guarda hacia donde mira o cae Jean
	sub 035h		;5bad
	ld l,a			;5baf
	ld a,l			;5bb0
	ld (0e052h),a		;5bb1   ; guarda hacia donde anda: 255, 0 o 1
	ld a,(0eb6ah)		;5bb4   ; si se ha dejado de empujar
	or a			;5bb7
	jp z,se_para		;5bb8
	ld a,(0ec26h)		;5bbb   ; la y de Jean, en cuartos de celda
	ld c,a			;5bbe   ; la y
	ld a,(0ec25h)		;5bbf   ; la x de Jean, en cuartos de celda
	ld e,a			;5bc2   ; la x
	ld a,l			;5bc3   ; hacia donde
	push hl			;5bc4
	call puede_andar		;5bc5   ; o hay pared
	pop hl			;5bc8
	or a			;5bc9
	jp nz,anda_un_paso		;5bca   ; si
se_para:
	ld a,035h		;5bcd   ; devuelve 0x35
	ret			;5bcf
anda_un_paso:
	ld a,(0ec26h)		;5bd0   ; la y de Jean, en cuartos de celda
	ld e,a			;5bd3   ; la y
	ld a,(0ec25h)		;5bd4   ; la x de Jean, en cuartos de celda
	add a,l			;5bd7
	call toca_a_picot		;5bd8   ; si Picot esta delante
	or a			;5bdb
	jp z,pon_el_paso		;5bdc   ; no
	ld hl,0ec33h		;5bdf   ; la y de Picot
	ld a,(0ec26h)		;5be2   ; la y de Jean, en cuartos de celda
	cp (hl)			;5be5   ; a la misma altura
	jp nz,picot_un_poco_mas_abajo		;5be6
	xor a			;5be9
	ld (0ec2bh),a		;5bea   ; si Jean puede cambiar de estado (0, no): a cero
	ld a,(0eb74h)		;5bed   ; los sonidos pedidos, uno por bit
	or 020h		;5bf0   ; el sonido 5
	ld (0eb74h),a		;5bf2   ; guarda los sonidos pedidos, uno por bit
	ld a,03ah		;5bf5   ; lo empuja
	ret			;5bf7
picot_un_poco_mas_abajo:
	ld hl,0ec26h		;5bf8   ; la y de Jean, en cuartos de celda
	ld a,(0ec33h)		;5bfb   ; la y de Picot
	sub (hl)			;5bfe   ; menos la y de Jean, en cuartos de celda
	cp 003h		;5bff   ; tres cuartos de celda
	jp z,baja_a_picot		;5c01
	ld a,035h		;5c04   ; devuelve 0x35
	ret			;5c06
baja_a_picot:
	ld hl,0ec33h		;5c07   ; la y de Picot
	inc (hl)			;5c0a   ; uno mas
pon_el_paso:
	ld a,(0ec25h)		;5c0b   ; la x de Jean, en cuartos de celda
	ld hl,(0e052h)		;5c0e   ; hacia donde anda: 255, 0 o 1
	add a,l			;5c11   ; un cuarto de celda
	ld (0ec25h),a		;5c12   ; guarda la x de Jean, en cuartos de celda
	ld a,l			;5c15   ; un juego de cuatro dibujos para cada lado
	inc a			;5c16
	add a,a			;5c17
	ld b,a			;5c18
	ld a,(0ec2dh)		;5c19   ; si esta llamando a Picot
	add a,a			;5c1c   ; y otros ocho gritando
	add a,a			;5c1d
	add a,a			;5c1e
	add a,b			;5c1f
	ld b,a			;5c20
	ld a,(0ec2ah)		;5c21   ; cuatro dibujos
	and 003h		;5c24   ; los dos bits bajos
	add a,b			;5c26
	ld l,a			;5c27
	ld h,000h		;5c28
	add hl,hl			;5c2a   ; dos bytes por direccion
	ld bc,073cch		;5c2b   ; cuatro por lado, y otros cuatro por lado gritando
	add hl,bc			;5c2e
	ld a,(hl)			;5c2f   ; los dos bytes de la tabla, en HL
	inc hl			;5c30
	ld h,(hl)			;5c31
	ld l,a			;5c32
	ld (0ec23h),hl		;5c33   ; guarda el dibujo de Jean
	xor a			;5c36   ; devuelve 0
	ret			;5c37
jean_aterriza:		; Tres vueltas agachado
	ld (0e053h),a		;5c38   ; el paso de Jean, guardado: a cero
	ld a,(0ec2ah)		;5c3b   ; vueltas que lleva Jean en ese estado
	cp 003h		;5c3e   ; mira si es otra cosa que 3
	jp nz,agachado		;5c40
	ld a,001h		;5c43
	ld (0ec2bh),a		;5c45   ; si Jean puede cambiar de estado (0, no): 1
	ld a,(0ec3dh)		;5c48   ; si Jean acaba de caer encima de Picot
	or a			;5c4b   ; mira si es cero
	jp z,sale_del_aterrizaje		;5c4c
	ld a,002h		;5c4f   ; si ha caido encima de Picot, Picot anda enseguida
	ld (0ec3ah),a		;5c51   ; vueltas que Picot lleva esperando: 2
	xor a			;5c54
	ld (0ec3dh),a		;5c55   ; si Jean acaba de caer encima de Picot: a cero
sale_del_aterrizaje:
	ld a,(0eb6ah)		;5c58   ; hacia donde se empuja, con la cifra del teclado numerico
	or a			;5c5b   ; mira si es cero
	jp z,mira_si_esta_encima		;5c5c
	ld a,(0eb6ah)		;5c5f   ; lo que se empuje
	ret			;5c62
mira_si_esta_encima:
	call encima_de_picot		;5c63   ; encima de Picot
	or a			;5c66
	jp z,se_queda_quieto		;5c67   ; no
	ld a,030h		;5c6a   ; devuelve 0x30
	ret			;5c6c
se_queda_quieto:
	ld a,035h		;5c6d   ; devuelve 0x35
	ret			;5c6f
agachado:
	call encima_de_picot		;5c70   ; 1 si Jean esta encima de Picot, casi centrado
	or a			;5c73
	jp z,dibujo_del_aterrizaje		;5c74   ; no
	ld a,(0eb6ah)		;5c77   ; hacia donde se empuja, con la cifra del teclado numerico
	or a			;5c7a   ; mira si es cero
	jp nz,L_5C81		;5c7b
	call monta		;5c7e   ; centrado encima de Picot
L_5C81:
	ld a,(0ec2ah)		;5c81   ; vueltas que lleva Jean en ese estado
	or a			;5c84   ; mira si es cero
	jp nz,dibujo_del_aterrizaje		;5c85
	ld a,(0ec33h)		;5c88   ; la y de Picot
	ld e,a			;5c8b   ; la y
	ld a,(0ec32h)		;5c8c   ; la x de Picot
	call sin_suelo		;5c8f   ; si Picot no tiene suelo debajo
	ld (0ec3dh),a		;5c92   ; guarda si Jean acaba de caer encima de Picot
dibujo_del_aterrizaje:
	ld a,(0e053h)		;5c95   ; el paso de Jean, guardado
	inc a			;5c98
	add a,a			;5c99
	ld hl,0ec2ah		;5c9a   ; vueltas que lleva Jean en ese estado
	add a,(hl)			;5c9d   ; dos dibujos por lado, mas el paso
	ld l,a			;5c9e
	ld h,000h		;5c9f
	add hl,hl			;5ca1   ; dos bytes por direccion
	ld bc,073ech		;5ca2   ; jean aterrizando
	add hl,bc			;5ca5
	ld a,(hl)			;5ca6   ; los dos bytes de la tabla, en HL
	inc hl			;5ca7
	ld h,(hl)			;5ca8
	ld l,a			;5ca9
	ld (0ec23h),hl		;5caa   ; guarda el dibujo de Jean
	xor a			;5cad   ; devuelve 0
	ret			;5cae
encima_de_picot:		; 1 si Jean esta encima de Picot, casi centrado
	ld hl,0ec26h		;5caf   ; la y de Jean, en cuartos de celda
	ld a,(0ec33h)		;5cb2   ; la y de Picot
	sub (hl)			;5cb5   ; menos la y de Jean, en cuartos de celda
	cp 004h		;5cb6   ; una celda mas arriba
	jp nz,no_esta_encima		;5cb8
	ld hl,0ec32h		;5cbb   ; la x de Picot
	ld a,(0ec25h)		;5cbe   ; la x de Jean, en cuartos de celda
	sub (hl)			;5cc1   ; menos la x de Picot
	inc a			;5cc2
	cp 003h		;5cc3   ; a un cuarto de lado como mucho
	jp nc,no_esta_encima		;5cc5
	ld a,001h		;5cc8   ; devuelve 1
	ret			;5cca
no_esta_encima:
	xor a			;5ccb   ; devuelve 0
	ret			;5ccc
jean_cae:
	push af			;5ccd
	call cae		;5cce   ; 1 si Jean no tiene nada debajo: ni suelo ni Picot
	pop hl			;5cd1
	ld l,h			;5cd2
	or a			;5cd3   ; hay algo debajo?
	jp z,aterriza		;5cd4   ; no
	push hl			;5cd7
	ld hl,0ec26h		;5cd8   ; la y de Jean, en cuartos de celda
	inc (hl)			;5cdb   ; un cuarto de celda abajo
	ld a,(0ec2ah)		;5cdc   ; vueltas que lleva Jean en ese estado
	and 001h		;5cdf
	ld b,a			;5ce1
	ld a,(0ec2dh)		;5ce2   ; gritando, cuatro mas
	add a,a			;5ce5   ; por 4
	add a,a			;5ce6
	pop hl			;5ce7
	add a,l			;5ce8   ; dos por lado
	inc a			;5ce9
	add a,b			;5cea
	ld l,a			;5ceb
	ld h,000h		;5cec
	add hl,hl			;5cee   ; dos bytes por direccion
	ld bc,07432h		;5cef   ; jean cayendo
	add hl,bc			;5cf2
	ld a,(hl)			;5cf3   ; los dos bytes de la tabla, en HL
	inc hl			;5cf4
	ld h,(hl)			;5cf5
	ld l,a			;5cf6
	ld (0ec23h),hl		;5cf7   ; guarda el dibujo de Jean
	xor a			;5cfa
	ld (0ec2bh),a		;5cfb   ; si Jean puede cambiar de estado (0, no): a cero
	ret			;5cfe
aterriza:
	ld a,031h		;5cff   ; devuelve 0x31
	ret			;5d01
jean_montado:
	ld a,(0ec36h)		;5d02   ; el estado de Picot
	cp 031h		;5d05   ; si Picot esta aterrizando, no se mueve
	jp z,sigue_montado		;5d07
	ld a,(0ec2ah)		;5d0a   ; vueltas que lleva Jean en ese estado
	and 003h		;5d0d   ; cuatro dibujos
	ld (0ec2ah),a		;5d0f   ; guarda vueltas que lleva Jean en ese estado
	ld l,a			;5d12
	ld h,000h		;5d13
	add hl,hl			;5d15   ; dos bytes por direccion
	ld bc,07452h		;5d16   ; jean montado dibujos
	add hl,bc			;5d19
	ld a,(hl)			;5d1a   ; los dos bytes de la tabla, en HL
	inc hl			;5d1b
	ld h,(hl)			;5d1c
	ld l,a			;5d1d
	ld (0ec23h),hl		;5d1e   ; guarda el dibujo de Jean
sigue_montado:
	xor a			;5d21   ; devuelve 0
	ret			;5d22
monta:		; Coloca a Jean encima de Picot; 0 si no cabe
	ld a,(0ec33h)		;5d23   ; la y de Picot
	sub 004h		;5d26   ; una celda mas arriba
	ld e,a			;5d28   ; la y
	ld a,(0ec32h)		;5d29   ; la x de Picot
	call choca_con_la_sala		;5d2c   ; si cabe
	or a			;5d2f
	jp nz,no_cabe		;5d30   ; si
	ld a,(0ec32h)		;5d33   ; la x de Picot
	ld (0ec25h),a		;5d36   ; guarda la x de Jean, en cuartos de celda
	ld a,(0ec33h)		;5d39   ; la y de Picot
	sub 004h		;5d3c
	ld (0ec26h),a		;5d3e   ; guarda la y de Jean, en cuartos de celda
	ld a,001h		;5d41   ; devuelve 1
	ret			;5d43
no_cabe:
	xor a			;5d44   ; devuelve 0
	ret			;5d45
jean_quieto:
	call encima_de_picot		;5d46   ; si esta encima de Picot
	or a			;5d49
	jp z,dibujo_de_quieto		;5d4a   ; no
	ld a,030h		;5d4d   ; a montar
	ret			;5d4f
dibujo_de_quieto:
	ld a,(0ec2ah)		;5d50   ; vueltas que lleva Jean en ese estado
	and 003h		;5d53   ; cuatro dibujos
	ld b,a			;5d55
	ld a,(0ec2dh)		;5d56   ; y otros cuatro gritando
	add a,a			;5d59   ; por 4
	add a,a			;5d5a
	add a,b			;5d5b
	ld l,a			;5d5c
	ld h,000h		;5d5d
	add hl,hl			;5d5f   ; dos bytes por direccion
	ld bc,07442h		;5d60   ; los cuatro segundos, gritando
	add hl,bc			;5d63
	ld a,(hl)			;5d64   ; los dos bytes de la tabla, en HL
	inc hl			;5d65
	ld h,(hl)			;5d66
	ld l,a			;5d67
	ld (0ec23h),hl		;5d68   ; guarda el dibujo de Jean
	xor a			;5d6b   ; devuelve 0
	ret			;5d6c
jean_golpeado:
	inc a			;5d6d
	add a,a			;5d6e
	ld l,a			;5d6f
	ld a,(0ec2ah)		;5d70   ; vueltas que lleva Jean en ese estado
	cp 006h		;5d73   ; seis vueltas cayendo
	jp c,cayendo_del_golpe		;5d75
	ld a,(0ec2dh)		;5d78   ; llamar a Picot lo levanta
	or a			;5d7b
	jp nz,se_levanta		;5d7c
	ld a,(0ec2ah)		;5d7f   ; vueltas que lleva Jean en ese estado
	cp 01eh		;5d82   ; o treinta vueltas
	jp c,tirado		;5d84
se_levanta:
	ld a,035h		;5d87
	ld (0ec2bh),a		;5d89   ; si Jean puede cambiar de estado (0, no): 0x35
	ret			;5d8c
tirado:
	push hl			;5d8d
	call cae		;5d8e   ; si no hay suelo, cae
	or a			;5d91
	jp nz,tirado_en_el_aire		;5d92   ; si
	ld a,001h		;5d95
	jp cae_tirado		;5d97
tirado_en_el_aire:
	xor a			;5d9a
cae_tirado:
	ld (0ec2bh),a		;5d9b   ; si Jean puede cambiar de estado (0, no): a cero
	or a			;5d9e
	jp nz,tirado_en_el_suelo		;5d9f
	ld hl,0ec26h		;5da2   ; la y de Jean, en cuartos de celda
	inc (hl)			;5da5   ; uno mas
tirado_en_el_suelo:
	ld a,03eh		;5da6   ; 0x3E: sigue en el suelo; mientras, los bichos no lo persiguen
	ld (0ec29h),a		;5da8   ; el estado de Jean: 0x3E
	pop hl			;5dab
	inc l			;5dac
	inc l			;5dad
	jp dibujo_del_golpe		;5dae
cayendo_del_golpe:
	ld a,(0ec2ah)		;5db1   ; vueltas que lleva Jean en ese estado
	rrca			;5db4   ; la mitad
	and 07fh		;5db5
	add a,l			;5db7
	ld l,a			;5db8
dibujo_del_golpe:
	ld h,000h		;5db9
	add hl,hl			;5dbb   ; dos bytes por direccion
	ld bc,0741eh		;5dbc   ; jean golpeado dibujos
	add hl,bc			;5dbf
	ld a,(hl)			;5dc0   ; los dos bytes de la tabla, en HL
	inc hl			;5dc1
	ld h,(hl)			;5dc2
	ld l,a			;5dc3
	ld (0ec23h),hl		;5dc4   ; guarda el dibujo de Jean
	xor a			;5dc7   ; devuelve 0
	ret			;5dc8

; ----------------------------------------------------------------------
; DATOS estados_de_picot: Tres juegos de nueve rutinas, de 0x30 a 0x38:
;   suelto, llamado y rodando
;   0x5dc9..0x5dff  (54 bytes)
DATA_estados_de_picot:
	defw 0611bh,0614bh,060abh,062c9h,05ff6h,06275h,05ff6h,00000h,0602ah	; 5dc9
	defw 0611bh,0614bh,0602dh,062c9h,06044h,06275h,06044h,00000h,0606ch	; 5ddb
	defw 0611bh,05e87h,060abh,062c9h,05ff6h,06275h,05ff6h,00000h,00000h	; 5ded

; ======================================================================
; CODIGO 0x5dff..0x5e7b  (124 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== PICOT =====
; El estado de Picot: 0x30 encima de Jean aplastado, 0x31 aterriza (o bota, rodando), 0x32 cae, 0x33 y 0x35 se da la vuelta, 0x34 y 0x36 anda, 0x38 flota hacia arriba. Suelto va y viene por donde pisa; llamado, busca a Jean; rodando, va deprisa y pega el doble.
; ----------------------------------------------------------------------
paso_de_picot:		; Llama a la rutina de su estado hasta que una diga que sigue
	call mira_el_hueco_de_arriba		;5dff   ; si tiene hueco encima
	ld a,(0ec33h)		;5e02   ; la y de Picot
	ld e,a			;5e05   ; la y
	ld a,(0ec32h)		;5e06   ; la x de Picot
	call sin_suelo		;5e09   ; si tiene suelo
	ld (0ec3eh),a		;5e0c   ; guarda si Picot no tiene suelo debajo
	ld a,(0ec40h)		;5e0f   ; rodando
	or a			;5e12
	jp z,mira_si_lo_llaman		;5e13
	ld a,(0ec33h)		;5e16   ; la y de Picot
	inc a			;5e19
	ld e,a			;5e1a   ; la y
	ld a,(0ec32h)		;5e1b   ; la x de Picot
	call toca_a_jean		;5e1e   ; si cae justo encima de Jean
	or a			;5e21
	jp z,juego_rodando		;5e22   ; no
	xor a			;5e25   ; cuenta como suelo
	ld (0ec3eh),a		;5e26   ; si Picot no tiene suelo debajo: a cero
juego_rodando:
	ld l,012h		;5e29
	jp llama_al_estado		;5e2b
mira_si_lo_llaman:
	ld a,(0ec2dh)		;5e2e   ; si esta llamando a Picot
	or a			;5e31   ; mira si es cero
	jp z,juego_suelto		;5e32
	ld l,009h		;5e35
	jp llama_al_estado		;5e37
juego_suelto:
	ld l,000h		;5e3a
llama_al_estado:
	ld a,l			;5e3c
	ld (0e054h),a		;5e3d   ; guarda que juego de rutinas de Picot toca: 0 suelto, 9 llamado, 18 rodando
	ld hl,vuelta_de_picot		;5e40   ; la vuelta, en la pila
	push hl			;5e43
	ld a,(0ec36h)		;5e44   ; el estado de Picot
	ld hl,(0e054h)		;5e47   ; que juego de rutinas de Picot toca: 0 suelto, 9 llamado, 18 rodando
	add a,l			;5e4a
	sub 030h		;5e4b   ; el estado, desde 0x30
	push af			;5e4d
	ld a,l			;5e4e
	ld (0e054h),a		;5e4f   ; guarda que juego de rutinas de Picot toca: 0 suelto, 9 llamado, 18 rodando
	pop af			;5e52
	ld l,a			;5e53
	ld h,000h		;5e54
	add hl,hl			;5e56   ; dos bytes por rutina
	ld bc,05dc9h		;5e57   ; tres juegos de nueve rutinas, de 0x30 a 0x38: suelto, llamado y rodando
	add hl,bc			;5e5a
	ld c,(hl)			;5e5b   ; los dos bytes de la tabla
	inc hl			;5e5c
	ld b,(hl)			;5e5d
	push bc			;5e5e
	ret			;5e5f   ; salta
vuelta_de_picot:
	ld hl,(0e054h)		;5e60   ; que juego de rutinas de Picot toca: 0 suelto, 9 llamado, 18 rodando
	or a			;5e63   ; 0: ya esta
	jp z,pinta_a_picot		;5e64
	push af			;5e67
	xor a			;5e68
	ld (0ec37h),a		;5e69   ; el paso de Picot: a cero
	pop af			;5e6c
	ld (0ec36h),a		;5e6d   ; otro estado: vuelve a empezar con el
	jp llama_al_estado		;5e70   ; y otra vuelta
pinta_a_picot:
	ld hl,0ec37h		;5e73   ; el paso de Picot
	inc (hl)			;5e76   ; uno mas
	call pinta_a_picot_y_bloques		;5e77   ; los dos sprites de Picot, sus dibujos y los bloques que se mueven
	ret			;5e7a

; ----------------------------------------------------------------------
; DATOS bote_rodando_en_y: Lo que sube o baja en cada uno de los doce pasos
;   0x5e7b..0x5e87  (12 bytes)
DATA_bote_rodando_en_y:
	defb 000h,000h,0ffh,0ffh,0ffh,0ffh,000h,000h,001h,001h,001h,001h	; 5e7b  ............

; ======================================================================
; CODIGO 0x5e87..0x6375  (1262 bytes)
; ======================================================================


picot_bota:		; Rodando avanza a botes
	ld a,(0ec37h)		;5e87   ; el paso de Picot
	cp 00ch		;5e8a   ; doce pasos
	jp c,mira_el_suelo_rodando		;5e8c
	xor a			;5e8f
	ld (0ec37h),a		;5e90   ; el paso de Picot: a cero
mira_el_suelo_rodando:
	ld a,(0ec3eh)		;5e93   ; con suelo
	or a			;5e96
	jp z,con_suelo_rodando		;5e97
	ld a,(0ec37h)		;5e9a   ; en el primer paso
	or a			;5e9d
	jp nz,sube_rodando		;5e9e
	ld a,032h		;5ea1   ; a caer
	ret			;5ea3
sube_rodando:
	ld a,(0ec37h)		;5ea4   ; el paso de Picot
	cp 006h		;5ea7   ; a mitad de subida
	jp nc,da_el_paso_rodando		;5ea9
	ld a,(0ec3fh)		;5eac   ; si no tiene hueco
	or a			;5eaf
	jp nz,da_el_paso_rodando		;5eb0
	ld a,008h		;5eb3   ; ya baja
	ld (0ec37h),a		;5eb5   ; el paso de Picot: 8
	jp da_el_paso_rodando		;5eb8
con_suelo_rodando:
	ld a,(0ec37h)		;5ebb   ; el paso de Picot
	cp 008h		;5ebe   ; vuelve a empezar el bote
	jp c,da_el_paso_rodando		;5ec0
	xor a			;5ec3
	ld (0ec37h),a		;5ec4   ; el paso de Picot: a cero
da_el_paso_rodando:
	ld a,(0ec37h)		;5ec7   ; el paso de Picot
	cp 002h		;5eca   ; los dos primeros, en el sitio
	jp c,dibujo_rodando		;5ecc
	ld hl,0ec37h		;5ecf   ; el paso de Picot
	ld c,(hl)			;5ed2
	ld b,000h		;5ed3
	ld hl,05e7bh		;5ed5   ; lo que sube o baja
	add hl,bc			;5ed8
	ld a,(0ec33h)		;5ed9   ; la y de Picot
	add a,(hl)			;5edc
	ld (0e056h),a		;5edd   ; guarda la y que prueba Picot
	ld e,a			;5ee0   ; la y
	push af			;5ee1
	ld hl,0ec39h		;5ee2   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld a,(0ec32h)		;5ee5   ; la x de Picot
	add a,(hl)			;5ee8   ; mas hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	sub 035h		;5ee9   ; un cuarto de celda adelante
	ld (0e055h),a		;5eeb   ; guarda la x que prueba Picot
	call choca_con_la_sala		;5eee   ; si cabe
	pop de			;5ef1
	ld e,d			;5ef2
	or a			;5ef3
	jp nz,no_pasa_rodando		;5ef4   ; si
	ld a,(0e055h)		;5ef7   ; la x que prueba Picot
	call toca_a_jean		;5efa   ; y no esta Jean
	or a			;5efd
	jp z,avanza_rodando		;5efe   ; no
no_pasa_rodando:
	call puede_seguir		;5f01   ; mira de frente
	or a			;5f04
	jp z,se_da_la_vuelta_rodando		;5f05   ; no
	ld a,(0ec33h)		;5f08   ; la y de Picot
	ld e,a			;5f0b   ; la y
	ld a,(0e055h)		;5f0c   ; la x que prueba Picot
	call toca_a_jean		;5f0f   ; si es Jean
	or a			;5f12
	jp nz,se_da_la_vuelta_rodando		;5f13   ; si
	ld a,(0ec37h)		;5f16   ; el paso de Picot
	cp 008h		;5f19   ; bajando ya
	jp c,rebota_en_jean		;5f1b
	ld a,032h		;5f1e   ; devuelve 0x32
	ret			;5f20
rebota_en_jean:
	ld a,(0ec39h)		;5f21   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ret			;5f24
se_da_la_vuelta_rodando:
	ld hl,0ec39h		;5f25   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld a,06ah		;5f28   ; 0x34 pasa a 0x36 y al reves
	sub (hl)			;5f2a   ; menos hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld (0ec39h),a		;5f2b   ; guarda hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	call puede_seguir		;5f2e   ; y si por ese lado tampoco
	or a			;5f31
	jp z,solo_sube_o_baja		;5f32   ; no
	ld a,(0ec33h)		;5f35   ; la y de Picot
	ld e,a			;5f38   ; la y
	ld hl,0ec39h		;5f39   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld a,(0ec32h)		;5f3c   ; la x de Picot
	add a,(hl)			;5f3f   ; mas hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	sub 035h		;5f40
	call toca_a_jean		;5f42   ; 1 si la x (A) y la y (E) estan a menos de una celda de Jean
	or a			;5f45
	jp nz,solo_sube_o_baja		;5f46   ; si
	ld a,(0ec39h)		;5f49   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	cp 034h		;5f4c   ; mira si es otra cosa que 0x34
	jp nz,dibujo_de_la_vuelta		;5f4e
	ld hl,07494h		;5f51   ; picot se vuelve 1
	jp encajonado		;5f54
dibujo_de_la_vuelta:
	ld hl,0749ah		;5f57   ; picot se vuelve 2
encajonado:
	inc hl			;5f5a
	inc hl			;5f5b
	ld a,(hl)			;5f5c   ; los dos bytes de la tabla, en HL
	inc hl			;5f5d
	ld h,(hl)			;5f5e
	ld l,a			;5f5f
	ld (0ec30h),hl		;5f60   ; guarda el dibujo de Picot
	ld hl,0ec37h		;5f63   ; el paso de Picot
	dec (hl)			;5f66   ; uno menos
	xor a			;5f67   ; devuelve 0
	ret			;5f68
solo_sube_o_baja:
	ld a,(0ec37h)		;5f69   ; el paso de Picot
	cp 006h		;5f6c   ; mira si es 6 o mas
	jp nc,cambia_de_altura		;5f6e
	ld a,(0ec3fh)		;5f71   ; si Picot tiene hueco para subir
	or a			;5f74   ; mira si es cero
	jp z,dibujo_rodando		;5f75
cambia_de_altura:
	ld a,(0e056h)		;5f78   ; la y que prueba Picot
	ld (0ec33h),a		;5f7b   ; guarda la y de Picot
	jp dibujo_rodando		;5f7e
avanza_rodando:
	ld a,(0e055h)		;5f81   ; la x que prueba Picot
	ld (0ec32h),a		;5f84   ; guarda la x de Picot
	ld a,(0e056h)		;5f87   ; la y que prueba Picot
	ld (0ec33h),a		;5f8a   ; guarda la y de Picot
dibujo_rodando:
	ld a,(0ec39h)		;5f8d   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	cp 036h		;5f90   ; hacia la derecha los dibujos van seguidos
	jp z,dibujos_seguidos		;5f92
	ld a,(0ec37h)		;5f95   ; el paso de Picot
	or a			;5f98   ; mira si es cero
	jp nz,dibujos_al_reves		;5f99
dibujos_seguidos:
	ld a,(0ec37h)		;5f9c   ; el paso de Picot
	jp pon_el_dibujo_rodando		;5f9f
dibujos_al_reves:
	ld hl,0ec37h		;5fa2   ; el paso de Picot
	ld a,00ch		;5fa5   ; y hacia la izquierda, al reves
	sub (hl)			;5fa7   ; menos el paso de Picot
pon_el_dibujo_rodando:
	ld l,a			;5fa8
	ld h,000h		;5fa9
	add hl,hl			;5fab   ; dos bytes por direccion
	ld bc,074feh		;5fac   ; picot bota dibujos
	add hl,bc			;5faf
	ld a,(hl)			;5fb0   ; los dos bytes de la tabla, en HL
	inc hl			;5fb1
	ld h,(hl)			;5fb2
	ld l,a			;5fb3
	ld (0ec30h),hl		;5fb4   ; guarda el dibujo de Picot
	xor a			;5fb7   ; devuelve 0
	ret			;5fb8
mira_el_hueco_de_arriba:		; Apunta si Picot puede subir: ni techo ni Jean encima
	ld a,(0ec33h)		;5fb9   ; la y de Picot
	ld e,a			;5fbc   ; la y
	ld a,(0ec32h)		;5fbd   ; la x de Picot
	call sin_techo		;5fc0   ; el techo
	or a			;5fc3
	jp z,no_puede_subir		;5fc4   ; no
	ld a,(0ec33h)		;5fc7   ; la y de Picot
	dec a			;5fca
	ld e,a			;5fcb   ; la y
	ld a,(0ec32h)		;5fcc   ; la x de Picot
	call toca_a_jean		;5fcf   ; Jean
	or a			;5fd2
	jp nz,no_puede_subir		;5fd3   ; si
	ld a,001h		;5fd6
	jp guarda_si_sube		;5fd8
no_puede_subir:
	xor a			;5fdb
guarda_si_sube:
	ld (0ec3fh),a		;5fdc   ; si Picot tiene hueco para subir: a cero
	ret			;5fdf
jean_esta_mas_arriba:		; 1 si Jean esta mas arriba y hay hueco para ir
	ld hl,0ec33h		;5fe0   ; la y de Picot
	ld a,(0ec26h)		;5fe3   ; la y de Jean, en cuartos de celda
	cp (hl)			;5fe6   ; contra la y de Picot
	jp nc,no_esta_mas_arriba		;5fe7
	ld a,(0ec3fh)		;5fea   ; si Picot tiene hueco para subir
	or a			;5fed   ; mira si es cero
	jp z,no_esta_mas_arriba		;5fee
	ld a,001h		;5ff1   ; devuelve 1
	ret			;5ff3
no_esta_mas_arriba:
	xor a			;5ff4   ; devuelve 0
	ret			;5ff5
picot_anda:
	ld a,(0ec3eh)		;5ff6   ; con suelo
	or a			;5ff9
	jp z,anda_hacia_ahi		;5ffa
	ld a,(0ec3bh)		;5ffd   ; recien empujado, aguanta
	or a			;6000
	jp nz,gasta_el_aguante		;6001
	ld a,(0ec40h)		;6004   ; rodando
	or a			;6007
	jp z,cae_andando		;6008
	ld a,008h		;600b   ; empieza a bajar un bote
	ld (0ec37h),a		;600d   ; el paso de Picot: 8
	ld a,031h		;6010
	ld (0ec36h),a		;6012   ; el estado de Picot: 0x31
	call picot_bota		;6015   ; rodando avanza a botes
	ret			;6018
cae_andando:
	ld a,032h		;6019   ; devuelve 0x32
	ret			;601b
gasta_el_aguante:
	ld hl,0ec3bh		;601c   ; vueltas que Picot anda por el empujon
	dec (hl)			;601f   ; uno menos
anda_hacia_ahi:
	ld a,(0ec36h)		;6020   ; el estado de Picot
	ld (0ec39h),a		;6023   ; guarda hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	call anda_un_paso_picot		;6026   ; un cuarto de celda hacia donde va
	ret			;6029
deja_de_flotar_solo:
	ld a,032h		;602a   ; si no lo llaman, no flota: a caer
	ret			;602c
llamado_en_el_aire:
	call jean_esta_mas_arriba		;602d   ; Jean mas arriba?
	or a			;6030
	jp z,cae_llamado		;6031   ; no
	ld a,038h		;6034   ; 0x38: a flotar
	ret			;6036
cae_llamado:
	call picot_cae		;6037
	push af			;603a
	or a			;603b
	jp nz,sigue_cayendo_llamado		;603c
	call vuelve_a_picot		;603f   ; se vuelve hacia Jean
sigue_cayendo_llamado:
	pop af			;6042
	ret			;6043
anda_llamado:
	ld hl,0ec26h		;6044   ; la y de Jean, en cuartos de celda
	ld a,(0ec33h)		;6047   ; la y de Picot
	cp (hl)			;604a   ; Jean mas abajo
	jp nc,mira_si_flota		;604b
	ld a,(0ec3eh)		;604e   ; y sin suelo
	or a			;6051
	jp z,anda_hacia_jean		;6052
	ld a,032h		;6055   ; a caer
	ret			;6057
mira_si_flota:
	call jean_esta_mas_arriba		;6058   ; 1 si Jean esta mas arriba y hay hueco para ir
	or a			;605b
	jp z,anda_hacia_jean		;605c   ; no
	ld a,038h		;605f   ; a flotar
	ret			;6061
anda_hacia_jean:
	ld a,(0ec36h)		;6062   ; el estado de Picot
	ld (0ec39h),a		;6065   ; guarda hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	call anda_un_paso_picot		;6068   ; un cuarto de celda hacia donde va
	ret			;606b
picot_flota:
	ld hl,0ec26h		;606c   ; la y de Jean, en cuartos de celda
	ld a,(0ec33h)		;606f   ; la y de Picot
	cp (hl)			;6072   ; contra la y de Jean, en cuartos de celda
	jp nc,sigue_flotando		;6073   ; ha llegado a la altura de Jean
	ld a,(0ec3eh)		;6076   ; si Picot no tiene suelo debajo
	or a			;6079   ; mira si es cero
	jp z,sigue_flotando		;607a
	ld a,032h		;607d   ; sin suelo: a caer
	ret			;607f
sigue_flotando:
	call jean_esta_mas_arriba		;6080   ; 1 si Jean esta mas arriba y hay hueco para ir
	or a			;6083
	jp z,deja_de_flotar		;6084   ; no
	ld hl,0ec33h		;6087   ; un cuarto de celda arriba
	dec (hl)			;608a   ; uno menos
	call vuelve_a_picot		;608b   ; mirando a Jean
	ld a,(0ec37h)		;608e   ; el paso de Picot
	and 003h		;6091   ; cuatro dibujos
	ld (0ec37h),a		;6093   ; guarda el paso de Picot
	ld l,a			;6096
	ld h,000h		;6097
	add hl,hl			;6099   ; dos bytes por direccion
	ld bc,074ach		;609a   ; picot flota dibujos
	add hl,bc			;609d
	ld a,(hl)			;609e   ; los dos bytes de la tabla, en HL
	inc hl			;609f
	ld h,(hl)			;60a0
	ld l,a			;60a1
	ld (0ec30h),hl		;60a2   ; guarda el dibujo de Picot
	xor a			;60a5   ; devuelve 0
	ret			;60a6
deja_de_flotar:
	ld a,(0ec39h)		;60a7   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ret			;60aa
picot_cae:
	ld a,(0ec3eh)		;60ab   ; ya hay suelo
	or a			;60ae
	jp nz,mira_si_cae_sobre_jean		;60af
	ld a,031h		;60b2   ; 0x31: aterriza
	ret			;60b4
mira_si_cae_sobre_jean:
	ld a,(0ec33h)		;60b5   ; la y de Picot
	inc a			;60b8
	ld e,a			;60b9   ; la y
	ld a,(0ec32h)		;60ba   ; la x de Picot
	call toca_a_jean		;60bd   ; Jean, justo debajo
	or a			;60c0
	jp z,baja_un_cuarto		;60c1   ; no
	call cae		;60c4   ; y con los pies en el suelo
	or a			;60c7
	jp nz,dibujo_cayendo		;60c8   ; si
	xor a			;60cb
	ld (0ec2ah),a		;60cc   ; vueltas que lleva Jean en ese estado: a cero
	ld (0ec2bh),a		;60cf   ; si Jean puede cambiar de estado (0, no): a cero
	ld a,03fh		;60d2   ; 0x3F: aplastado
	ld (0ec29h),a		;60d4   ; el estado de Jean: 0x3F
	ld a,030h		;60d7   ; 0x30: y Picot encima
	ret			;60d9
baja_un_cuarto:
	ld hl,0ec33h		;60da   ; la y de Picot
	inc (hl)			;60dd   ; uno mas
dibujo_cayendo:
	ld a,(0ec40h)		;60de   ; si Picot rueda
	or a			;60e1   ; mira si es cero
	jp z,dibujo_cayendo_suelto		;60e2
	ld a,(0ec37h)		;60e5   ; rodando, ocho dibujos por lado
	and 007h		;60e8
	ld (0ec37h),a		;60ea   ; guarda el paso de Picot
	ld b,a			;60ed
	ld a,(0ec39h)		;60ee   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	add a,a			;60f1   ; por 4
	add a,a			;60f2
	add a,030h		;60f3
	add a,b			;60f5
	ld l,a			;60f6
	ld h,000h		;60f7
	add hl,hl			;60f9   ; dos bytes por direccion
	ld bc,07516h		;60fa   ; ocho por lado, y otros ocho con los de volverse
	add hl,bc			;60fd
	ld a,(hl)			;60fe   ; los dos bytes de la tabla, en HL
	inc hl			;60ff
	ld h,(hl)			;6100
	ld l,a			;6101
	jp guarda_el_dibujo_cayendo		;6102
dibujo_cayendo_suelto:
	ld a,(0ec37h)		;6105   ; el paso de Picot
	and 003h		;6108   ; los dos bits bajos
	ld l,a			;610a
	ld h,000h		;610b
	add hl,hl			;610d   ; dos bytes por direccion
	ld bc,074b4h		;610e   ; picot cayendo
	add hl,bc			;6111
	ld a,(hl)			;6112   ; los dos bytes de la tabla, en HL
	inc hl			;6113
	ld h,(hl)			;6114
	ld l,a			;6115
guarda_el_dibujo_cayendo:
	ld (0ec30h),hl		;6116   ; guarda el dibujo de Picot
	xor a			;6119   ; devuelve 0
	ret			;611a
picot_encima_de_jean:
	ld a,(0ec37h)		;611b   ; el paso de Picot
	cp 004h		;611e   ; baja cuatro cuartos
	jp nc,se_menea		;6120
	ld hl,0ec33h		;6123   ; la y de Picot
	inc (hl)			;6126   ; uno mas
	jp dibujo_encima_de_jean		;6127
se_menea:
	ld a,(0ec37h)		;612a   ; el paso de Picot
	cp 00dh		;612d   ; y se menea, de 9 a 12
	jp c,dibujo_encima_de_jean		;612f
	ld a,009h		;6132
	ld (0ec37h),a		;6134   ; el paso de Picot: 9
dibujo_encima_de_jean:
	ld hl,0ec37h		;6137   ; el paso de Picot
	ld l,(hl)			;613a
	ld h,000h		;613b
	add hl,hl			;613d   ; dos bytes por direccion
	ld bc,074d2h		;613e   ; picot encima dibujos
	add hl,bc			;6141
	ld a,(hl)			;6142   ; los dos bytes de la tabla, en HL
	inc hl			;6143
	ld h,(hl)			;6144
	ld l,a			;6145
	ld (0ec30h),hl		;6146   ; guarda el dibujo de Picot
	xor a			;6149   ; devuelve 0
	ret			;614a
picot_aterriza:
	ld a,(0ec37h)		;614b   ; el paso de Picot
	cp 002h		;614e   ; baja dos cuartos
	jp nc,se_estira		;6150
	ld hl,0ec33h		;6153   ; la y de Picot
	inc (hl)			;6156   ; uno mas
	jp acaba_de_aterrizar		;6157
se_estira:
	ld hl,0ec33h		;615a   ; y sube uno
	dec (hl)			;615d   ; uno menos
	ld a,(0ec3fh)		;615e   ; si Picot tiene hueco para subir
	or a			;6161   ; mira si es cero
	jp nz,acaba_de_aterrizar		;6162
	ld hl,0ec26h		;6165   ; si Jean esta encima
	ld a,(0ec33h)		;6168   ; la y de Picot
	sub (hl)			;616b   ; menos la y de Jean, en cuartos de celda
	add a,003h		;616c
	cp 007h		;616e
	jp nc,acaba_de_aterrizar		;6170
	ld a,(0ec33h)		;6173   ; la y de Picot
	sub 004h		;6176   ; lo sube con el
	ld (0ec26h),a		;6178   ; guarda la y de Jean, en cuartos de celda
acaba_de_aterrizar:
	ld a,(0ec37h)		;617b   ; tres vueltas
	cp 003h		;617e   ; mira si es otra cosa que 3
	jp nz,sigue_aterrizando		;6180
	ld a,(0ec29h)		;6183   ; el estado de Jean
	cp 030h		;6186   ; mira si es otra cosa que 0x30
	jp nz,L_6190		;6188
	ld a,001h		;618b   ; Jean ya puede moverse
	ld (0ec2bh),a		;618d   ; si Jean puede cambiar de estado (0, no): 1
L_6190:
	call mira_el_hueco_de_arriba		;6190   ; apunta si Picot puede subir: ni techo ni Jean encima
	xor a			;6193
	ld (0ec3eh),a		;6194   ; si Picot no tiene suelo debajo: a cero
	ld a,(0ec39h)		;6197   ; a andar hacia donde iba
	ret			;619a
sigue_aterrizando:
	ld a,(0ec29h)		;619b   ; si Jean va montado
	cp 030h		;619e   ; mira si es otra cosa que 0x30
	jp nz,dibujo_de_aterrizar		;61a0
	xor a			;61a3
	ld (0ec2bh),a		;61a4   ; si Jean puede cambiar de estado (0, no): a cero
	ld hl,0ec37h		;61a7   ; el paso de Picot
	ld l,(hl)			;61aa
	ld h,000h		;61ab
	add hl,hl			;61ad   ; dos bytes por direccion
	ld bc,0745ah		;61ae   ; jean montado aterriza
	add hl,bc			;61b1   ; el dibujo de Jean, que se agacha con el
	ld a,(hl)			;61b2   ; los dos bytes de la tabla, en HL
	inc hl			;61b3
	ld h,(hl)			;61b4
	ld l,a			;61b5
	ld (0ec23h),hl		;61b6   ; guarda el dibujo de Jean
dibujo_de_aterrizar:
	ld hl,0ec37h		;61b9   ; el paso de Picot
	ld l,(hl)			;61bc
	ld h,000h		;61bd
	add hl,hl			;61bf   ; dos bytes por direccion
	ld bc,074cch		;61c0   ; picot aterriza dibujos
	add hl,bc			;61c3
	ld a,(hl)			;61c4   ; los dos bytes de la tabla, en HL
	inc hl			;61c5
	ld h,(hl)			;61c6
	ld l,a			;61c7
	ld (0ec30h),hl		;61c8   ; guarda el dibujo de Picot
	xor a			;61cb   ; devuelve 0
	ret			;61cc
anda_un_paso_picot:		; Un cuarto de celda hacia donde va. Si no puede, se da la vuelta
	push af			;61cd
	ld a,(0ec33h)		;61ce   ; la y de Picot
	ld e,a			;61d1
	pop af			;61d2
	sub 035h		;61d3
	ld l,a			;61d5   ; menos 0x35: 255 o 1
	ld a,(0ec32h)		;61d6   ; la x de Picot
	add a,l			;61d9   ; la x a la que va
	push hl			;61da
	call toca_a_jean		;61db   ; si Jean esta delante
	pop de			;61de
	or a			;61df
	jp z,mira_la_pared		;61e0   ; no
	ld a,(0ec29h)		;61e3   ; quieto?
	cp 035h		;61e6   ; mira si es otra cosa que 0x35
	jp nz,tira_a_jean		;61e8
	ld a,03dh		;61eb   ; lo tira al suelo, sin quitarle fuerza
	ld (0ec29h),a		;61ed   ; el estado de Jean: 0x3D
	ld a,(0eb74h)		;61f0   ; el sonido 4
	or 010h		;61f3
	ld (0eb74h),a		;61f5   ; guarda los sonidos pedidos, uno por bit
	ld a,(0ec39h)		;61f8   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld (0ec2ch),a		;61fb   ; guarda hacia donde mira o cae Jean
	xor a			;61fe
	ld (0ec2ah),a		;61ff   ; vueltas que lleva Jean en ese estado: a cero
	ld (0ec2bh),a		;6202   ; si Jean puede cambiar de estado (0, no): a cero
tira_a_jean:
	ld a,033h		;6205   ; devuelve 0x33
	ret			;6207
mira_la_pared:
	push de			;6208
	call puede_seguir		;6209   ; si hay pared
	pop de			;620c
	or a			;620d
	jp nz,avanza_picot		;620e   ; si
	ld a,(0ec40h)		;6211   ; si Picot rueda
	add a,a			;6214   ; rodando, un bote: 0x31
	ld b,a			;6215
	ld a,033h		;6216
	sub b			;6218
	ret			;6219
avanza_picot:
	ld a,(0ec32h)		;621a   ; la x de Picot
	add a,e			;621d
	ld (0ec32h),a		;621e   ; un cuarto
	ld a,(0ec40h)		;6221   ; si Picot rueda
	or a			;6224   ; mira si es cero
	jp z,dibujo_andando		;6225
	ld a,(0ec37h)		;6228   ; el paso de Picot
	and 007h		;622b   ; rodando, ocho dibujos por lado
	ld (0ec37h),a		;622d   ; guarda el paso de Picot
	ld b,a			;6230
	ld a,(0ec39h)		;6231   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	add a,a			;6234   ; por 4
	add a,a			;6235
	add a,030h		;6236
	add a,b			;6238
	ld l,a			;6239
	ld h,000h		;623a
	add hl,hl			;623c   ; dos bytes por direccion
	ld bc,07516h		;623d   ; ocho por lado, y otros ocho con los de volverse
	add hl,bc			;6240
	ld a,(hl)			;6241   ; los dos bytes de la tabla, en HL
	inc hl			;6242
	ld h,(hl)			;6243
	ld l,a			;6244
	jp guarda_el_dibujo_andando		;6245
dibujo_andando:
	ld a,(0ec37h)		;6248   ; el paso de Picot
	and 003h		;624b   ; cuatro dibujos
	ld (0ec37h),a		;624d   ; guarda el paso de Picot
	ld b,a			;6250
	ld a,(0ec3eh)		;6251   ; y otros cuatro sin suelo
	add a,a			;6254   ; por 4
	add a,a			;6255
	add a,b			;6256
	ld l,a			;6257
	ld h,000h		;6258
	add hl,hl			;625a
	push hl			;625b
	ld a,e			;625c
	dec a			;625d
	jp nz,dibujos_a_la_izquierda_picot		;625e
	ld hl,07474h		;6261   ; picot anda derecha
	jp busca_el_dibujo_andando		;6264
dibujos_a_la_izquierda_picot:
	ld hl,07484h		;6267   ; picot anda izquierda
busca_el_dibujo_andando:
	pop de			;626a
	add hl,de			;626b
	ld a,(hl)			;626c   ; los dos bytes de la tabla, en HL
	inc hl			;626d
	ld h,(hl)			;626e
	ld l,a			;626f
guarda_el_dibujo_andando:
	ld (0ec30h),hl		;6270   ; guarda el dibujo de Picot
	xor a			;6273   ; devuelve 0
	ret			;6274
picot_acaba_la_vuelta:
	ld a,(0ec37h)		;6275   ; el paso de Picot
	cp 003h		;6278   ; tres vueltas
	jp c,dibujo_de_volverse		;627a
	call puede_seguir		;627d   ; si por ese lado se puede
	or a			;6280
	jp z,mira_al_otro_lado		;6281   ; no
	ld a,(0ec33h)		;6284   ; la y de Picot
	ld e,a			;6287   ; la y
	ld hl,0ec39h		;6288   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld a,(0ec32h)		;628b   ; la x de Picot
	add a,(hl)			;628e   ; mas hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	sub 035h		;628f
	call toca_a_jean		;6291   ; y no esta Jean
	or a			;6294
	jp nz,mira_al_otro_lado		;6295   ; si
	ld a,(0ec39h)		;6298   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ret			;629b
mira_al_otro_lado:
	ld hl,0ec39h		;629c   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld a,06ah		;629f   ; 0x34 pasa a 0x36 y al reves
	sub (hl)			;62a1   ; menos hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld (0ec39h),a		;62a2   ; guarda hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ret			;62a5
dibujo_de_volverse:
	ld hl,0ec37h		;62a6   ; el paso de Picot
	ld l,(hl)			;62a9
	ld h,000h		;62aa
	add hl,hl			;62ac
	ex de,hl			;62ad
	ld a,(0ec39h)		;62ae   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	cp 034h		;62b1   ; mira si es otra cosa que 0x34
	jp nz,dibujo_de_volverse_al_reves		;62b3
	ld hl,074a0h		;62b6   ; picot se vuelve 3
	jp pon_el_dibujo_de_volverse		;62b9
dibujo_de_volverse_al_reves:
	ld hl,074a6h		;62bc   ; picot se vuelve 4
pon_el_dibujo_de_volverse:
	add hl,de			;62bf
	ld a,(hl)			;62c0   ; los dos bytes de la tabla, en HL
	inc hl			;62c1
	ld h,(hl)			;62c2
	ld l,a			;62c3
	ld (0ec30h),hl		;62c4   ; guarda el dibujo de Picot
	xor a			;62c7   ; devuelve 0
	ret			;62c8
picot_empieza_la_vuelta:
	ld a,(0ec37h)		;62c9   ; el paso de Picot
	cp 003h		;62cc   ; tres vueltas
	jp c,dibujo_del_giro		;62ce
	ld a,035h		;62d1   ; y la otra mitad
	ret			;62d3
dibujo_del_giro:
	ld hl,0ec37h		;62d4   ; el paso de Picot
	ld l,(hl)			;62d7
	ld h,000h		;62d8
	add hl,hl			;62da
	ex de,hl			;62db
	ld a,(0ec39h)		;62dc   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	cp 036h		;62df   ; mira si es otra cosa que 0x36
	jp nz,dibujo_del_giro_al_reves		;62e1
	ld hl,07494h		;62e4   ; picot se vuelve 1
	jp pon_el_dibujo_del_giro		;62e7
dibujo_del_giro_al_reves:
	ld hl,0749ah		;62ea   ; picot se vuelve 2
pon_el_dibujo_del_giro:
	add hl,de			;62ed
	ld a,(hl)			;62ee   ; los dos bytes de la tabla, en HL
	inc hl			;62ef
	ld h,(hl)			;62f0
	ld l,a			;62f1
	ld (0ec30h),hl		;62f2   ; guarda el dibujo de Picot
	xor a			;62f5   ; devuelve 0
	ret			;62f6
pegado_a_picot:		; 1 si Jean esta al lado de Picot, o encima o debajo: entonces no se le llama
	ld hl,0ec26h		;62f7   ; la y de Jean, en cuartos de celda
	ld a,(0ec33h)		;62fa   ; la y de Picot
	cp (hl)			;62fd   ; a la misma altura
	jp nz,mira_en_vertical		;62fe
	ld hl,0ec32h		;6301   ; la x de Picot
	ld a,(0ec25h)		;6304   ; la x de Jean, en cuartos de celda
	sub (hl)			;6307   ; menos la x de Picot
	add a,004h		;6308   ; a una celda como mucho
	cp 009h		;630a
	jp nc,lejos_de_lado		;630c
	ld a,001h		;630f   ; devuelve 1
	ret			;6311
lejos_de_lado:
	xor a			;6312   ; devuelve 0
	ret			;6313
mira_en_vertical:
	ld hl,0ec25h		;6314   ; la x de Jean, en cuartos de celda
	ld a,(0ec32h)		;6317   ; la x de Picot
	cp (hl)			;631a   ; en la misma columna
	jp nz,ni_uno_ni_otro		;631b
	ld hl,0ec33h		;631e   ; la y de Picot
	ld a,(0ec26h)		;6321   ; la y de Jean, en cuartos de celda
	sub (hl)			;6324   ; menos la y de Picot
	add a,004h		;6325   ; a una celda como mucho
	cp 009h		;6327
	jp nc,lejos_en_vertical		;6329
	ld a,001h		;632c   ; devuelve 1
	ret			;632e
lejos_en_vertical:
	xor a			;632f   ; devuelve 0
	ret			;6330
ni_uno_ni_otro:
	xor a			;6331   ; devuelve 0
	ret			;6332
vuelve_a_picot:		; Lo deja mirando hacia donde esta Jean
	ld hl,0ec32h		;6333   ; la x de Picot
	ld a,(0ec25h)		;6336   ; la x de Jean, en cuartos de celda
	cp (hl)			;6339   ; contra la x de Picot
	ret z			;633a   ; en la misma columna, como estaba
	ld hl,0ec25h		;633b   ; la x de Jean, en cuartos de celda
	ld a,(0ec32h)		;633e   ; la x de Picot
	cp (hl)			;6341   ; contra la x de Jean, en cuartos de celda
	jp nc,jean_a_la_derecha		;6342
	ld a,001h		;6345
	jp pon_hacia_donde		;6347
jean_a_la_derecha:
	xor a			;634a
pon_hacia_donde:
	add a,a			;634b
	add a,034h		;634c   ; 0x34 o 0x36
	ld (0ec39h),a		;634e   ; guarda hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	ld h,a			;6351
	ld a,06ah		;6352   ; el lado contrario
	sub h			;6354
	ld hl,0ec36h		;6355   ; el estado de Picot
	cp (hl)			;6358   ; si iba hacia alli
	ret nz			;6359
	ld a,035h		;635a   ; 0x35: se da la vuelta
	ld (0ec36h),a		;635c   ; el estado de Picot: 0x35
	xor a			;635f
	ld (0ec37h),a		;6360   ; el paso de Picot: a cero
	ret			;6363
puede_seguir:		; 1 si Picot no tiene pared delante
	ld a,(0ec33h)		;6364   ; la y de Picot
	ld c,a			;6367   ; la y
	ld a,(0ec32h)		;6368   ; la x de Picot
	ld e,a			;636b   ; la x
	ld a,(0ec39h)		;636c   ; hacia donde va Picot: 0x34 izquierda, 0x36 derecha
	sub 035h		;636f
	call puede_andar		;6371   ; 1 si desde la x (E) y la y (C) no hay pared hacia ese lado (A)
	ret			;6374

; ----------------------------------------------------------------------
; DATOS dibujos_al_morir: El estallido de los bichos: tres dibujos
;   0x6375..0x6378  (3 bytes)
DATA_dibujos_al_morir:
	defb 010h,014h,020h	; 6375

; ----------------------------------------------------------------------
; DATOS dibujos_de_los_bichos: Ocho por juego: cuatro hacia la derecha y
;   cuatro hacia la izquierda. El segundo juego, para las especies altas
;   0x6378..0x6388  (16 bytes)
DATA_dibujos_de_los_bichos:
	defb 020h,024h,028h,024h,038h,03ch,040h,03ch	; 6378   $($8<@<
	defb 02ch,030h,034h,030h,044h,048h,04ch,048h	; 6380  ,040DHLH

; ----------------------------------------------------------------------
; DATOS dibujos_de_las_chispas: Dos por especie, de la 0x10 a la 0x23
;   0x6388..0x63b0  (40 bytes)
DATA_dibujos_de_las_chispas:
	defb 040h,044h	; 6388
	defb 040h,044h	; 638a
	defb 040h,044h	; 638c
	defb 040h,040h	; 638e
	defb 040h,040h	; 6390
	defb 040h,040h	; 6392
	defb 040h,044h	; 6394
	defb 040h,044h	; 6396
	defb 040h,044h	; 6398
	defb 048h,04ch	; 639a
	defb 040h,044h	; 639c
	defb 040h,044h	; 639e
	defb 040h,044h	; 63a0
	defb 048h,044h	; 63a2
	defb 040h,044h	; 63a4
	defb 048h,044h	; 63a6
	defb 040h,040h	; 63a8
	defb 048h,048h	; 63aa
	defb 040h,040h	; 63ac
	defb 048h,048h	; 63ae

; ----------------------------------------------------------------------
; DATOS rutinas_de_las_especies: Como se mueve cada especie: 0 a 2 vuelan, 3 y
;   4 van y vienen, 5 a 14 andan, caen y suben
;   0x63b0..0x63ce  (30 bytes)
DATA_rutinas_de_las_especies:
	defw 06751h,06751h,06751h,06940h,06940h	; 63b0
	defw 06974h,06974h,06974h,06974h,06974h	; 63ba
	defw 06974h,06974h,06974h,06974h,06974h	; 63c4

; ======================================================================
; CODIGO 0x63ce..0x6739  (875 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== BICHOS =====
; Veinte bytes por bicho desde 0xEC45: x, y, de donde salen, donde estan pintados, rumbo, paso, hacia donde van, cuenta, especie, recorrido, fuerza, aturdimiento, dibujo y su numero. Las especies 0 a 14 son bichos; de la 0x10 a la 0x23, las chispas que sueltan los bloques.
; ----------------------------------------------------------------------
mueve_el_bicho:		; Mueve el bicho HL y mira si choca. 0 si acaba de morir
	ex de,hl			;63ce   ; dos cambios que se anulan
	ex de,hl			;63cf
	ld (0e058h),hl		;63d0   ; guarda el bicho que se esta moviendo
	ex de,hl			;63d3
	ld a,001h		;63d4   ; mientras no se diga otra cosa, choca
	ld (0ecf1h),a		;63d6   ; si el bicho puede chocar: 1
	ld a,(de)			;63d9   ; copia sus campos a variables fijas
	ld (0eceah),a		;63da   ; guarda la x del bicho
	ld hl,00001h		;63dd   ; la y
	add hl,de			;63e0   ; su y
	ld a,(hl)			;63e1
	ld (0ecebh),a		;63e2   ; guarda la y del bicho
	ld hl,0000ah		;63e5   ; la especie
	add hl,de			;63e8   ; su especie
	ld a,(hl)			;63e9
	ld (0ece9h),a		;63ea   ; guarda la especie del bicho
	ld hl,00007h		;63ed   ; el paso
	add hl,de			;63f0   ; su paso
	ld a,(hl)			;63f1
	ld (0ecedh),a		;63f2   ; guarda el paso del bicho
	ld hl,00008h		;63f5   ; hacia donde va
	add hl,de			;63f8   ; hacia donde va
	ld a,(hl)			;63f9
	ld (0ecech),a		;63fa   ; guarda hacia donde va el bicho
	ld hl,0ece9h		;63fd   ; la especie del bicho
	ld c,(hl)			;6400
	ld b,000h		;6401
	ld hl,0756ah		;6403   ; lo que quita al tocar
	add hl,bc			;6406
	ld a,(hl)			;6407   ; el dano de su especie
	ld (0e057h),a		;6408   ; guarda el dano que hace esa especie
	ld hl,00006h		;640b   ; el rumbo
	add hl,de			;640e
	ld a,(hl)			;640f
	ld (0eceeh),a		;6410   ; su rumbo
	cp 014h		;6413   ; 0x14: muriendo
	jp nz,mira_la_clase		;6415
	ex de,hl			;6418
	call se_muere		;6419   ; el estallido, y al acabar, los puntos
	ret			;641c
mira_la_clase:
	ld a,(0ece9h)		;641d   ; la especie del bicho
	push de			;6420
	cp 010h		;6421   ; 0x10 en adelante, una chispa
	jp c,mueve_un_bicho		;6423
	ld a,(0ece9h)		;6426   ; la especie del bicho
	sub 010h		;6429
	call mueve_la_chispa		;642b   ; las chispas: esperan, salen de su bloque y se apagan
	jp mira_los_choques		;642e
mueve_un_bicho:
	ld hl,vuelta_del_bicho		;6431   ; la vuelta, en la pila
	push hl			;6434
	ld hl,0ece9h		;6435   ; la especie del bicho
	ld l,(hl)			;6438
	ld h,000h		;6439
	add hl,hl			;643b   ; dos bytes por direccion
	ld bc,063b0h		;643c   ; dos bytes por especie
	add hl,bc			;643f
	ld c,(hl)			;6440   ; los dos bytes de la tabla
	inc hl			;6441
	ld b,(hl)			;6442
	push bc			;6443
	ld a,(0ecech)		;6444   ; hacia donde va el bicho
	ret			;6447   ; salta a su rutina, con la direccion en A
vuelta_del_bicho:
	ld e,a			;6448
	ld d,000h		;6449
	ld a,(0ece9h)		;644b   ; la especie del bicho
	cp 009h		;644e   ; las especies altas
	jp c,bicho_bajo		;6450
	ld a,(0ece9h)		;6453   ; la especie del bicho
	cp 00fh		;6456   ; mira si es 0x0F o mas
	jp nc,bicho_bajo		;6458
	ld a,001h		;645b
	jp busca_el_dibujo_del_bicho		;645d
bicho_bajo:
	xor a			;6460
busca_el_dibujo_del_bicho:
	ld l,a			;6461
	ld h,000h		;6462
	add hl,hl			;6464   ; por 8
	add hl,hl			;6465
	add hl,hl			;6466
	add hl,de			;6467
	ld bc,06378h		;6468   ; ocho por juego: cuatro hacia la derecha y cuatro hacia la izquierda
	add hl,bc			;646b
	ld a,(hl)			;646c
mira_los_choques:
	pop de			;646d
	ld hl,0000fh		;646e   ; el dibujo
	add hl,de			;6471
	ld (hl),a			;6472
	ld hl,00007h		;6473   ; el paso
	add hl,de			;6476
	ld a,(0ecedh)		;6477   ; el paso del bicho
	inc a			;647a
	ld (hl),a			;647b
	ld hl,0000dh		;647c   ; si esta aturdido
	add hl,de			;647f
	push de			;6480
	ld a,(hl)			;6481
	or a			;6482
	jp z,mira_si_choca		;6483
	ld hl,0000dh		;6486   ; vueltas aturdido
	add hl,de			;6489
	dec (hl)			;648a   ; una vuelta menos
	jp guarda_los_campos		;648b
mira_si_choca:
	ld a,(0ecf1h)		;648e   ; si el bicho puede chocar
	or a			;6491   ; mira si es cero
	jp z,guarda_los_campos		;6492
	ld a,(0ecebh)		;6495   ; la y del bicho
	ld e,a			;6498   ; la y
	ld a,(0eceah)		;6499   ; la x del bicho
	call toca_a_picot		;649c   ; con Picot?
	or a			;649f
	jp nz,choca_con_picot		;64a0   ; si
	ld a,(0ece9h)		;64a3   ; la especie del bicho
	cp 009h		;64a6   ; las altas ocupan dos celdas
	jp c,mira_a_jean		;64a8
	ld a,(0ece9h)		;64ab   ; la especie del bicho
	cp 00fh		;64ae   ; mira si es 0x0F o mas
	jp nc,mira_a_jean		;64b0
	ld a,(0ecebh)		;64b3   ; la y del bicho
	sub 004h		;64b6   ; la de arriba
	ld e,a			;64b8   ; la y
	ld a,(0eceah)		;64b9   ; la x del bicho
	call toca_a_picot		;64bc   ; 1 si la x (A) y la y (E) estan a menos de una celda de Picot
	or a			;64bf
	jp z,mira_a_jean		;64c0   ; no
choca_con_picot:
	ld a,(0eb74h)		;64c3   ; los sonidos pedidos, uno por bit
	or 008h		;64c6   ; el sonido 3
	ld (0eb74h),a		;64c8   ; guarda los sonidos pedidos, uno por bit
	ld a,(0ec36h)		;64cb   ; el estado de Picot
	cp 032h		;64ce   ; si andaba o caia
	jp c,dano_al_bicho		;64d0
	ld a,(0ec40h)		;64d3   ; si Picot rueda
	or a			;64d6   ; mira si es cero
	jp nz,dano_al_bicho		;64d7
	xor a			;64da
	ld (0ec37h),a		;64db   ; el paso de Picot: a cero
	ld a,035h		;64de   ; se da la vuelta
	ld (0ec36h),a		;64e0   ; el estado de Picot: 0x35
dano_al_bicho:
	ld a,(0ec1ch)		;64e3   ; volando
	or a			;64e6
	jp z,pelea_con_picot		;64e7
	ld a,(0ec41h)		;64ea   ; el nivel de Picot, de 1 a 4: uno por cada 64 de fuerza
	add a,a			;64ed   ; el bicho pierde el doble del nivel, y Picot nada
	ld b,a			;64ee
	ld a,(0ecefh)		;64ef   ; la fuerza del bicho
	sub b			;64f2
	ld (0ecefh),a		;64f3   ; guarda la fuerza del bicho
	jp aturdido		;64f6
pelea_con_picot:
	ld a,(0ec40h)		;64f9   ; rodando
	ld b,a			;64fc
	ld a,(0e057h)		;64fd   ; el dano que hace esa especie
	call parte_por_potencia		;6500   ; Picot pierde la mitad
	cpl			;6503   ; cambia el signo
	inc a			;6504
	call suma_a_picot		;6505   ; A, con signo, a la fuerza de Picot
	ld a,(0ec40h)		;6508   ; el bicho pierde su nivel
	ld b,a			;650b
	ld a,(0ec41h)		;650c   ; el nivel de Picot, de 1 a 4: uno por cada 64 de fuerza
	call por_potencia		;650f   ; o el doble
	ld b,a			;6512
	ld a,(0ecefh)		;6513   ; la fuerza del bicho
	sub b			;6516
	ld (0ecefh),a		;6517   ; guarda la fuerza del bicho
aturdido:
	ld hl,(0e058h)		;651a   ; el bicho que se esta moviendo
	ld bc,0000dh		;651d   ; vueltas aturdido
	add hl,bc			;6520
	ld (hl),004h		;6521   ; cuatro vueltas
	jp mira_si_muere		;6523
mira_a_jean:
	ld a,(0ec29h)		;6526   ; el estado de Jean
	cp 03ah		;6529   ; empujando, muerto o tirado, no
	jp nc,guarda_los_campos		;652b
	ld a,(0ecebh)		;652e   ; la y del bicho
	ld e,a			;6531   ; la y
	ld a,(0eceah)		;6532   ; la x del bicho
	call toca_a_jean		;6535   ; con Jean?
	or a			;6538
	jp nz,choca_con_jean		;6539   ; si
	ld a,(0ece9h)		;653c   ; la especie del bicho
	cp 009h		;653f   ; las altas, tambien por arriba
	jp c,guarda_los_campos		;6541
	ld a,(0ece9h)		;6544   ; la especie del bicho
	cp 00fh		;6547   ; mira si es 0x0F o mas
	jp nc,guarda_los_campos		;6549
	ld a,(0ecebh)		;654c   ; la y del bicho
	sub 004h		;654f
	ld e,a			;6551   ; la y
	ld a,(0eceah)		;6552   ; la x del bicho
	call toca_a_jean		;6555   ; 1 si la x (A) y la y (E) estan a menos de una celda de Jean
	or a			;6558
	jp z,guarda_los_campos		;6559   ; no
choca_con_jean:
	ld a,(0ec1fh)		;655c   ; la cosa 1: no le hacen nada
	or a			;655f
	jp nz,mira_si_muere		;6560
	ld a,(0e057h)		;6563   ; la fuerza que le quita
	cpl			;6566   ; cambia el signo
	inc a			;6567
	call suma_a_jean		;6568   ; A, con signo, a la fuerza de Jean
	or a			;656b   ; sin fuerza
	jp z,mata_a_jean		;656c
	ld a,03dh		;656f   ; 0x3D: al suelo
	ld (0ec29h),a		;6571   ; el estado de Jean: 0x3D
	ld a,(0eb74h)		;6574   ; los sonidos pedidos, uno por bit
	or 010h		;6577   ; el sonido 4
	ld (0eb74h),a		;6579   ; guarda los sonidos pedidos, uno por bit
	jp hacia_donde_cae		;657c
mata_a_jean:
	ld a,03bh		;657f   ; 0x3B: muerto
	ld (0ec29h),a		;6581   ; el estado de Jean: 0x3B
hacia_donde_cae:
	ld a,(0ecech)		;6584   ; hacia donde va el bicho
	add a,035h		;6587   ; hacia donde iba el bicho
	ld (0ec2ch),a		;6589   ; guarda hacia donde mira o cae Jean
	xor a			;658c
	ld (0ec2ah),a		;658d   ; vueltas que lleva Jean en ese estado: a cero
	ld (0ec2bh),a		;6590   ; si Jean puede cambiar de estado (0, no): a cero
	ld (0ec3dh),a		;6593   ; si Jean acaba de caer encima de Picot: a cero
mira_si_muere:
	ld a,(0ece9h)		;6596   ; la especie del bicho
	cp 010h		;6599   ; una chispa se apaga al tocar
	jp nc,empieza_a_morir		;659b
	ld a,(0ecefh)		;659e   ; la fuerza del bicho
	dec a			;65a1   ; 0, o pasado por debajo de 0
	cp 065h		;65a2   ; mira si es menos de 0x65
	jp c,rebota		;65a4
empieza_a_morir:
	ld a,001h		;65a7
	ld (0ecefh),a		;65a9   ; la fuerza del bicho: 1
	ld a,014h		;65ac   ; 0x14: muriendo
	ld (0eceeh),a		;65ae   ; el rumbo del bicho; 0x14, muriendo: 0x14
	ld hl,(0e058h)		;65b1   ; el bicho que se esta moviendo
	ld bc,00007h		;65b4   ; el paso
	add hl,bc			;65b7
	ld (hl),000h		;65b8
	jp guarda_los_campos		;65ba
rebota:
	ld a,(0ece9h)		;65bd   ; la especie del bicho
	cp 003h		;65c0   ; los que vuelan, otro rumbo
	jp c,cambia_el_rumbo		;65c2
	ld a,(0ecech)		;65c5   ; hacia donde va el bicho
	cpl			;65c8   ; los demas, al reves
	inc a			;65c9
	ld (0ecech),a		;65ca   ; guarda hacia donde va el bicho
	jp guarda_los_campos		;65cd
cambia_el_rumbo:
	ld a,(0eceeh)		;65d0   ; el rumbo del bicho; 0x14, muriendo
	add a,005h		;65d3
	ld (0eceeh),a		;65d5   ; guarda el rumbo del bicho; 0x14, muriendo
guarda_los_campos:
	ld a,(0eceah)		;65d8   ; la x del bicho
	pop de			;65db
	ld (de),a			;65dc
	ld hl,00001h		;65dd   ; la y
	add hl,de			;65e0
	ld a,(0ecebh)		;65e1   ; la y del bicho
	ld (hl),a			;65e4
	ld hl,00008h		;65e5   ; hacia donde va
	add hl,de			;65e8
	ld a,(0ecech)		;65e9   ; hacia donde va el bicho
	ld (hl),a			;65ec
	ld hl,00006h		;65ed   ; el rumbo
	add hl,de			;65f0
	ld a,(0eceeh)		;65f1   ; el rumbo del bicho; 0x14, muriendo
	ld (hl),a			;65f4
	ld hl,0000ch		;65f5   ; la fuerza
	add hl,de			;65f8
	ld a,(0ecefh)		;65f9   ; la fuerza del bicho
	ld (hl),a			;65fc
	ld a,001h		;65fd   ; 1: sigue
	ret			;65ff
anda_el_bicho:		; Media celda a la derecha o a la izquierda, segun A. 1 si ha podido
	push af			;6600
	ld a,(0ecebh)		;6601   ; la y del bicho
	ld c,a			;6604
	ld a,(0eceah)		;6605   ; la x del bicho
	ld e,a			;6608
	pop af			;6609
	push af			;660a
	call puede_andar		;660b   ; si hay pared
	pop hl			;660e
	ld l,h			;660f
	or a			;6610
	jp z,no_anda		;6611   ; no
	ld a,(0ecebh)		;6614   ; la y del bicho
	ld e,a			;6617   ; la y
	ld a,(0eceah)		;6618   ; la x del bicho
	add a,l			;661b
	push hl			;661c
	call choca_con_otro		;661d   ; o esta otro bicho
	pop hl			;6620
	or a			;6621
	jp z,si_anda		;6622   ; no
no_anda:
	xor a			;6625   ; devuelve 0
	ret			;6626
si_anda:
	ld a,l			;6627
	add a,l			;6628
	ld hl,0eceah		;6629   ; la x del bicho
	add a,(hl)			;662c   ; mas la x del bicho
	ld (0eceah),a		;662d   ; guarda la x del bicho
	ld a,001h		;6630   ; devuelve 1
	ret			;6632
sube_el_bicho:		; Media celda arriba. 1 si ha podido
	ld a,(0ecebh)		;6633   ; la y del bicho
	ld e,a			;6636   ; la y
	ld a,(0eceah)		;6637   ; la x del bicho
	call sin_techo		;663a   ; si hay techo
	or a			;663d
	jp z,no_sube		;663e   ; no
	ld a,(0ecebh)		;6641   ; la y del bicho
	dec a			;6644
	dec a			;6645
	ld e,a			;6646   ; la y
	ld a,(0eceah)		;6647   ; la x del bicho
	call choca_con_otro		;664a   ; u otro bicho
	or a			;664d
	jp z,si_sube		;664e   ; no
no_sube:
	xor a			;6651   ; devuelve 0
	ret			;6652
si_sube:
	ld a,(0ecebh)		;6653   ; la y del bicho
	dec a			;6656
	dec a			;6657
	ld (0ecebh),a		;6658   ; guarda la y del bicho
	ld a,001h		;665b   ; devuelve 1
	ret			;665d
baja_el_bicho:		; Media celda abajo. 1 si ha podido
	ld a,(0ecebh)		;665e   ; la y del bicho
	ld e,a			;6661   ; la y
	ld a,(0eceah)		;6662   ; la x del bicho
	call sin_suelo		;6665   ; si hay suelo
	or a			;6668
	jp z,no_baja		;6669   ; no
	ld a,(0ecebh)		;666c   ; la y del bicho
	inc a			;666f
	inc a			;6670
	ld e,a			;6671   ; la y
	ld a,(0eceah)		;6672   ; la x del bicho
	call choca_con_otro		;6675   ; u otro bicho
	or a			;6678
	jp z,si_baja		;6679   ; no
no_baja:
	xor a			;667c   ; devuelve 0
	ret			;667d
si_baja:
	ld a,(0ecebh)		;667e   ; la y del bicho
	inc a			;6681
	inc a			;6682
	ld (0ecebh),a		;6683   ; guarda la y del bicho
	ld a,001h		;6686   ; devuelve 1
	ret			;6688
mueve_en_los_dos:		; Lo mueve 2A en x y E en y, si cabe
	ld l,a			;6689
	ld a,(0ecebh)		;668a   ; la y del bicho
	add a,e			;668d
	ld e,a			;668e   ; la y
	ld a,(0eceah)		;668f   ; la x del bicho
	add a,l			;6692   ; el doble
	add a,l			;6693
	ld (0e05ah),a		;6694   ; guarda la x que se prueba
	push de			;6697
	call choca_con_la_sala		;6698   ; si esta macizo
	pop de			;669b
	or a			;669c
	jp nz,no_cabe_ahi		;669d   ; si
	ld a,(0e05ah)		;66a0   ; la x que se prueba
	push de			;66a3
	call choca_con_otro		;66a4   ; o hay otro bicho
	pop de			;66a7
	or a			;66a8
	jp z,cabe_ahi		;66a9   ; no
no_cabe_ahi:
	xor a			;66ac   ; devuelve 0
	ret			;66ad
cabe_ahi:
	ld a,(0e05ah)		;66ae   ; la x que se prueba
	ld (0eceah),a		;66b1   ; guarda la x del bicho
	ld a,e			;66b4
	ld (0ecebh),a		;66b5   ; guarda la y del bicho
	ld a,001h		;66b8   ; devuelve 1
	ret			;66ba
se_muere:		; El estallido, y al acabar, los puntos
	ex de,hl			;66bb
	ld a,(0ecedh)		;66bc   ; el paso del bicho
	cp 002h		;66bf   ; dos vueltas
	jp c,dibujo_del_estallido		;66c1
	ld hl,0ece9h		;66c4   ; la especie del bicho
	ld c,(hl)			;66c7
	ld b,000h		;66c8
	ld hl,07546h		;66ca   ; lo que valia su especie
	add hl,bc			;66cd
	ld a,(hl)			;66ce
	ld (0ecefh),a		;66cf   ; guarda la fuerza del bicho
	ld a,(0ece9h)		;66d2   ; la especie del bicho
	cp 010h		;66d5   ; las chispas no dan nada
	jp nc,vuelve_la_chispa		;66d7
	ld a,(0ecefh)		;66da   ; la fuerza del bicho
	ld b,a			;66dd   ; tres veces
	add a,a			;66de   ; por tres
	add a,b			;66df
	push de			;66e0
	call suma_a_picot		;66e1   ; fuerza para Picot
	ld a,(0ecefh)		;66e4   ; una vez
	call suma_puntos		;66e7   ; y esas centenas de puntos
	pop de			;66ea
	ld hl,00001h		;66eb   ; su y
	add hl,de			;66ee   ; fuera de la pantalla
	ld (hl),030h		;66ef
	ld hl,0000ch		;66f1   ; su fuerza
	add hl,de			;66f4
	xor a			;66f5   ; 0: ya no esta
	ld (hl),a			;66f6
	ret			;66f7
vuelve_la_chispa:
	ld hl,0000ch		;66f8   ; la espera, otra vez
	add hl,de			;66fb   ; la espera de su especie
	ld a,(0ecefh)		;66fc   ; la fuerza del bicho
	ld (hl),a			;66ff
	ld hl,00002h		;6700   ; la x de donde sale
	add hl,de			;6703   ; y a su sitio
	ld a,(hl)			;6704
	ld (de),a			;6705
	ld hl,00004h		;6706   ; y la x pintada
	add hl,de			;6709
	ld (hl),a			;670a
	ld hl,00003h		;670b   ; la y de donde sale
	add hl,de			;670e
	ld a,(hl)			;670f
	ld hl,00001h		;6710   ; y la y
	add hl,de			;6713
	ld (hl),a			;6714
	ld hl,00005h		;6715   ; la y donde esta pintado
	add hl,de			;6718
	ld (hl),a			;6719   ; la y pintada
	ld hl,00006h		;671a   ; el rumbo
	add hl,de			;671d
	ld (hl),004h		;671e   ; quieta
	xor a			;6720   ; devuelve 0
	ret			;6721
dibujo_del_estallido:
	ld hl,00007h		;6722   ; el paso
	add hl,de			;6725
	inc (hl)			;6726   ; un paso mas
	ld a,(hl)			;6727
	dec a			;6728
	ld l,a			;6729   ; desde cero
	ld h,000h		;672a
	ld bc,06375h		;672c   ; el estallido de los bichos: tres dibujos
	add hl,bc			;672f
	ld a,(hl)			;6730
	ld hl,0000fh		;6731   ; el dibujo
	add hl,de			;6734
	ld (hl),a			;6735
	ld a,001h		;6736   ; devuelve 1
	ret			;6738

; ----------------------------------------------------------------------
; DATOS rumbos_del_volador: Ocho rumbos: lo que avanza en x, en y, y hacia
;   donde mira
;   0x6739..0x6751  (24 bytes)
DATA_rumbos_del_volador:
	defb 0ffh,001h,000h,0ffh,001h,000h,0ffh,001h	; 6739  ........
	defb 000h,000h,0feh,0feh,0feh,002h,002h,002h	; 6741  ........
	defb 0ffh,001h,0ffh,0ffh,001h,001h,0ffh,001h	; 6749  ........

; ======================================================================
; CODIGO 0x6751..0x67aa  (89 bytes)
; ======================================================================


mueve_volador:		; Especies 0 a 2: vuelan buscando a Jean
	xor a			;6751
	call busca_a_jean		;6752   ; el rumbo hacia Jean
	ld (0e05bh),a		;6755   ; guarda el rumbo del volador, de 0 a 7
	ld l,005h		;6758   ; cuatro intentos
otro_rumbo:
	dec l			;675a
	jp z,guarda_el_rumbo		;675b
	ld (0e05bh),a		;675e   ; guarda el rumbo del volador, de 0 a 7
	and 007h		;6761   ; ocho rumbos
	push hl			;6763
	ld l,a			;6764
	ld h,000h		;6765
	ld bc,06741h		;6767   ; lo que avanza en y
	add hl,bc			;676a
	ld e,(hl)			;676b   ; la y
	ld a,(0e05bh)		;676c   ; el rumbo del volador, de 0 a 7
	and 007h		;676f
	ld l,a			;6771
	ld h,000h		;6772
	ld bc,06739h		;6774   ; y en x
	add hl,bc			;6777
	ld a,(hl)			;6778   ; la x
	call mueve_en_los_dos		;6779   ; prueba
	pop hl			;677c
	or a			;677d
	jp nz,guarda_el_rumbo		;677e
	ld a,(0e05bh)		;6781   ; el rumbo del volador, de 0 a 7
	add a,005h		;6784   ; cinco mas alla
	ld (0e05bh),a		;6786   ; guarda el rumbo del volador, de 0 a 7
	jp otro_rumbo		;6789   ; y otra vuelta
guarda_el_rumbo:
	ld a,(0e05bh)		;678c   ; el rumbo del volador, de 0 a 7
	and 007h		;678f
	ld (0eceeh),a		;6791   ; guarda el rumbo del bicho; 0x14, muriendo
	ld l,a			;6794
	ld h,000h		;6795
	ld bc,06749h		;6797   ; hacia donde mira
	add hl,bc			;679a
	ld a,(hl)			;679b
	ld (0ecech),a		;679c   ; guarda hacia donde va el bicho
	add a,a			;679f
	inc a			;67a0
	inc a			;67a1
	ld h,a			;67a2
	ld a,(0ecedh)		;67a3   ; el paso del bicho
	and 003h		;67a6   ; cuatro dibujos
	add a,h			;67a8
	ret			;67a9

; ----------------------------------------------------------------------
; DATOS rumbos_sin_uso: Cambian el rumbo si 0x67BA se llama con A distinto de
;   cero, y solo la llama 0x6752, con cero
;   0x67aa..0x67ba  (16 bytes)
DATA_rumbos_sin_uso:
	defb 000h,002h,001h,000h,002h,003h,000h,002h	; 67aa  ........
	defb 000h,002h,001h,001h,001h,003h,003h,003h	; 67b2  ........

; ======================================================================
; CODIGO 0x67ba..0x6970  (438 bytes)
; ======================================================================


busca_a_jean:		; El rumbo hacia Jean; el de antes si esta encima de el, si toca seguir recto o con la cosa 2
	ld (0e05ch),a		;67ba   ; guarda el rumbo del volador, guardado
	ld e,000h		;67bd
	ld hl,0eceah		;67bf   ; la x del bicho
	ld a,(0ec25h)		;67c2   ; la distancia en x
	sub (hl)			;67c5   ; menos la x del bicho
	add a,003h		;67c6
	cp 065h		;67c8   ; Jean a la izquierda
	jp c,mira_si_a_la_derecha		;67ca
	ld e,001h		;67cd
	jp mira_la_altura		;67cf
mira_si_a_la_derecha:
	cp 007h		;67d2   ; en la misma columna
	jp c,mira_la_altura		;67d4
	ld e,002h		;67d7   ; a la derecha
mira_la_altura:
	ld hl,0ecebh		;67d9   ; la distancia en y
	ld a,(0ec26h)		;67dc   ; la y de Jean, en cuartos de celda
	sub (hl)			;67df   ; menos la y del bicho
	add a,003h		;67e0
	cp 065h		;67e2   ; Jean mas arriba
	jp c,mira_si_mas_abajo		;67e4
	ld a,e			;67e7
	add a,003h		;67e8   ; 3 mas
	ld e,a			;67ea
	jp mira_si_persigue		;67eb
mira_si_mas_abajo:
	cp 007h		;67ee
	jp c,mira_si_persigue		;67f0
	ld a,e			;67f3   ; mas abajo
	add a,006h		;67f4   ; 6 mas
	ld e,a			;67f6
mira_si_persigue:
	ld a,(0ec1eh)		;67f7   ; la cosa 2: no lo buscan
	or a			;67fa
	jp nz,el_mismo_rumbo		;67fb
	ld a,(0ecedh)		;67fe   ; el paso del bicho
	add a,e			;6801
	and 004h		;6802   ; cuatro vueltas de cada ocho sigue recto
	jp nz,el_mismo_rumbo		;6804
	ld a,(0ec29h)		;6807   ; a Jean tirado no lo buscan
	cp 03eh		;680a   ; mira si es 0x3E
	jp z,el_mismo_rumbo		;680c
	dec e			;680f   ; encima de el
	ld a,e			;6810
	inc a			;6811
	jp nz,rumbo_nuevo		;6812
el_mismo_rumbo:
	ld a,(0eceeh)		;6815   ; el rumbo del bicho; 0x14, muriendo
	ret			;6818
rumbo_nuevo:
	ld a,(0e05ch)		;6819   ; el rumbo del volador, guardado
	or a			;681c   ; mira si es cero
	jp z,devuelve_el_rumbo		;681d
	dec a			;6820
	add a,a			;6821   ; por 8
	add a,a			;6822
	add a,a			;6823
	add a,e			;6824
	ld l,a			;6825
	ld h,000h		;6826
	ld bc,067aah		;6828   ; cambian el rumbo si 0x67BA se llama con A distinto de cero, y solo la llama 0x6752, con cero
	add hl,bc			;682b   ; tabla sin uso
	ld a,(hl)			;682c
	ret			;682d
devuelve_el_rumbo:
	ld a,e			;682e
	ret			;682f
mueve_la_chispa:		; Las chispas: esperan, salen de su bloque y se apagan
	ld e,a			;6830
	ld hl,0e05dh		;6831   ; que chispa es
	ld (hl),e			;6834
	ld a,(0ecefh)		;6835   ; la fuerza del bicho
	dec a			;6838   ; 1: ya ha salido
	jp nz,espera_para_salir		;6839
	ld a,e			;683c   ; desde la 0x0C recorren los bloques
	cp 00ch		;683d
	jp c,sale_volando		;683f
	ld hl,(0ece5h)		;6842   ; el bicho que toca
	ld bc,0000bh		;6845   ; cuanto recorre o sube
	add hl,bc			;6848
	ld a,(hl)			;6849
	ld hl,0ecedh		;684a   ; cuanto recorre
	cp (hl)			;684d   ; ha llegado al final
	jp nc,recorre_los_bloques		;684e
	xor a			;6851
	ld (0ecedh),a		;6852   ; el paso del bicho: a cero
	ld a,(0ecech)		;6855   ; vuelve
	cpl			;6858   ; cambia el signo
	inc a			;6859
	ld (0ecech),a		;685a   ; guarda hacia donde va el bicho
	jp dibujo_de_la_chispa		;685d
recorre_los_bloques:
	ld a,e			;6860
	cp 010h		;6861   ; desde la 0x10, en vertical
	jp nc,recorre_en_vertical		;6863
	ld a,(0ecech)		;6866   ; hacia donde va el bicho
	call anda_el_bicho		;6869   ; media celda a la derecha o a la izquierda, segun A
	jp mira_si_se_apaga		;686c
recorre_en_vertical:
	ld a,(0ecech)		;686f   ; hacia donde va el bicho
	dec a			;6872
	jp nz,recorre_hacia_arriba		;6873
	call baja_el_bicho		;6876   ; media celda abajo
	jp mira_si_se_apaga		;6879
recorre_hacia_arriba:
	call sube_el_bicho		;687c   ; media celda arriba
mira_si_se_apaga:
	or a			;687f
	jp nz,dibujo_de_la_chispa		;6880
	jp se_apaga		;6883
sale_volando:
	ld a,e			;6886
	cp 008h		;6887   ; de la 0 a la 7, hasta que choquen
	jp nc,un_golpe		;6889
	ld l,e			;688c
	ld h,000h		;688d
	ld bc,075c6h		;688f   ; lo que avanza en y
	add hl,bc			;6892
	ld a,e			;6893
	ld e,(hl)			;6894   ; la y
	ld l,a			;6895
	ld h,000h		;6896
	ld bc,075b2h		;6898   ; y en x
	add hl,bc			;689b
	ld a,(hl)			;689c   ; la x
	call mueve_en_los_dos		;689d   ; lo mueve 2A en x y E en y, si cabe
	or a			;68a0
	jp nz,dibujo_de_la_chispa		;68a1
se_apaga:
	xor a			;68a4
	ld (0ecedh),a		;68a5   ; el paso del bicho: a cero
	ld a,014h		;68a8   ; muere
	ld (0eceeh),a		;68aa   ; el rumbo del bicho; 0x14, muriendo: 0x14
	ld a,010h		;68ad   ; el estallido
	ret			;68af
un_golpe:
	ld a,(0ecedh)		;68b0   ; el paso del bicho
	cp 002h		;68b3   ; de la 8 a la 0x0B, dos vueltas en el sitio
	jp c,dibujo_de_la_chispa		;68b5
	ld a,014h		;68b8
	ld (0eceeh),a		;68ba   ; el rumbo del bicho; 0x14, muriendo: 0x14
	jp dibujo_de_la_chispa		;68bd
espera_para_salir:
	ld a,(0ecefh)		;68c0   ; la fuerza del bicho
	cp 002h		;68c3   ; 2: le toca salir
	jp nz,espera_apagada		;68c5
	ld l,e			;68c8
	ld h,000h		;68c9
	ld bc,075c6h		;68cb   ; desde el lado de su bloque
	add hl,bc			;68ce
	ld a,(hl)			;68cf   ; hacia donde sale, en y
	add a,a			;68d0
	ld l,e			;68d1
	ld e,a			;68d2   ; la y
	ld h,000h		;68d3
	ld bc,075b2h		;68d5   ; hacia donde sale cada chispa
	add hl,bc			;68d8   ; y en x
	ld a,(hl)			;68d9   ; la x
	add a,a			;68da
	call mueve_en_los_dos		;68db   ; si no hay sitio, espera
	or a			;68de
	ret z			;68df
	ld hl,0ecefh		;68e0   ; y ya esta fuera
	dec (hl)			;68e3   ; uno menos
	xor a			;68e4
	ld (0ecedh),a		;68e5   ; el paso del bicho: a cero
	ld a,(0eceah)		;68e8   ; la x del bicho
	ld hl,(0ece5h)		;68eb   ; el bicho que toca
	inc hl			;68ee
	inc hl			;68ef
	inc hl			;68f0
	inc hl			;68f1   ; la x pintada
	ld (hl),a			;68f2   ; y no viene de ningun lado
	ld a,(0ecebh)		;68f3   ; la y del bicho
	ld hl,(0ece5h)		;68f6   ; el bicho que toca
	ld bc,00005h		;68f9   ; la y donde esta pintado
	add hl,bc			;68fc
	ld (hl),a			;68fd   ; la y pintada
	ld a,(0e05dh)		;68fe   ; que chispa es
	cp 00ch		;6901   ; hacia donde empieza
	jp nc,empieza_hacia_delante		;6903
	and 001h		;6906   ; la mitad de las especies, al reves
	add a,a			;6908
	ld b,a			;6909
	ld a,001h		;690a
	sub b			;690c
	jp pon_hacia_donde_empieza		;690d
empieza_hacia_delante:
	ld a,001h		;6910
pon_hacia_donde_empieza:
	ld (0ecech),a		;6912   ; hacia donde va el bicho: 1
	jp dibujo_de_la_chispa		;6915
espera_apagada:
	ld hl,0ecefh		;6918   ; una vuelta menos
	dec (hl)			;691b   ; uno menos
	xor a			;691c   ; ni choca ni se ve
	ld (0ecf1h),a		;691d   ; si el bicho puede chocar: a cero
	ret			;6920
dibujo_de_la_chispa:
	ld hl,(0e05dh)		;6921   ; que chispa es
	ld a,l			;6924
	cp 00ch		;6925
	jp c,chispa_que_sale		;6927
	ld a,l			;692a
	jp busca_el_dibujo_de_la_chispa		;692b
chispa_que_sale:
	ld a,(0ecedh)		;692e   ; el paso del bicho
busca_el_dibujo_de_la_chispa:
	and 001h		;6931
	ld c,a			;6933
	ld b,000h		;6934
	ld h,000h		;6936
	add hl,hl			;6938   ; dos por especie
	add hl,bc			;6939
	ld bc,06388h		;693a   ; dos por especie, de la 0x10 a la 0x23
	add hl,bc			;693d
	ld a,(hl)			;693e
	ret			;693f
mueve_vigilante:		; Especies 3 y 4: van y vienen sin caerse
	ld l,a			;6940
	ld a,(0ecebh)		;6941   ; la y del bicho
	ld e,a			;6944   ; la y
	ld a,(0eceah)		;6945   ; la x del bicho
	add a,l			;6948
	add a,l			;6949
	push hl			;694a
	call sin_suelo		;694b   ; si se acaba el suelo
	pop hl			;694e
	ld h,l			;694f
	push hl			;6950
	or a			;6951
	jp nz,vuelve_atras		;6952
	ld a,l			;6955
	call anda_el_bicho		;6956   ; si no hay pared
	or a			;6959
	jp nz,dibujo_del_vigilante		;695a
vuelve_atras:
	ld a,(0ecech)		;695d   ; hacia donde va el bicho
	cpl			;6960   ; cambia el signo
	inc a			;6961
	ld (0ecech),a		;6962   ; guarda hacia donde va el bicho
dibujo_del_vigilante:
	ld a,(0ecedh)		;6965   ; el paso del bicho
	and 003h		;6968   ; los dos bits bajos
	ld b,a			;696a
	pop af			;696b
	inc a			;696c
	add a,a			;696d
	add a,b			;696e
	ret			;696f

; ----------------------------------------------------------------------
; DATOS bote: Lo que sube y baja en cada bote
;   0x6970..0x6974  (4 bytes)
DATA_bote:
	defb 0feh,0feh,002h,002h	; 6970

; ======================================================================
; CODIGO 0x6974..0x6b86  (530 bytes)
; ======================================================================


mueve_andador:		; Especies 5 a 14: andan, caen y suben a por Jean
	ld (0e05eh),a		;6974   ; guarda el paso del que anda, guardado
	ld a,(0eceeh)		;6977   ; 5: subiendo
	cp 005h		;697a   ; mira si es otra cosa que 5
	jp nz,anda_o_bota		;697c
	ld hl,(0ece5h)		;697f   ; el bicho que toca
	ld bc,0000bh		;6982   ; cuanto recorre o sube
	add hl,bc			;6985
	ld a,(0ecedh)		;6986   ; el paso del bicho
	sub (hl)			;6989   ; lo que le falta
	add a,00ah		;698a
	push af			;698c
	cp 00eh		;698d
	jp nc,deja_de_subir		;698f   ; si no hay sitio, a caer
	call sube_el_bicho		;6992   ; media celda arriba
	or a			;6995
	jp nz,sale_de_la_subida		;6996
deja_de_subir:
	ld a,006h		;6999
	ld (0eceeh),a		;699b   ; el rumbo del bicho; 0x14, muriendo: 6
sale_de_la_subida:
	pop af			;699e
	push af			;699f
	cp 00dh		;69a0   ; al llegar arriba, un paso de lado
	jp c,dibujo_de_la_subida		;69a2
	ld a,(0e05eh)		;69a5   ; el paso del que anda, guardado
	call anda_el_bicho		;69a8   ; media celda a la derecha o a la izquierda, segun A
	or a			;69ab
	jp nz,dibujo_de_la_subida		;69ac
	ld a,006h		;69af
	ld (0eceeh),a		;69b1   ; el rumbo del bicho; 0x14, muriendo: 6
dibujo_de_la_subida:
	pop af			;69b4
	cp 00dh		;69b5
	jp c,dibujo_de_la_subida_2		;69b7
	ld a,001h		;69ba
	jp pon_el_dibujo_de_la_subida		;69bc
dibujo_de_la_subida_2:
	xor a			;69bf
pon_el_dibujo_de_la_subida:
	ld b,a			;69c0
	ld a,(0e05eh)		;69c1   ; el paso del que anda, guardado
	inc a			;69c4
	add a,a			;69c5
	add a,b			;69c6
	inc a			;69c7
	ret			;69c8
anda_o_bota:
	ld a,(0ece9h)		;69c9   ; la especie del bicho
	cp 005h		;69cc   ; las especies 5, 6 y 7 van a botes
	jp c,mira_si_cae		;69ce
	ld a,(0ece9h)		;69d1   ; la especie del bicho
	cp 008h		;69d4   ; mira si es 8 o mas
	jp nc,mira_si_cae		;69d6
	ld a,(0ecedh)		;69d9   ; el paso del bicho
	and 003h		;69dc   ; los dos bits bajos
	jp nz,anda_de_lado		;69de   ; a medio bote
mira_si_cae:
	call baja_el_bicho		;69e1   ; si no hay suelo, cae
	or a			;69e4
	jp z,mira_si_sube		;69e5
	ld a,003h		;69e8
	ld (0ecedh),a		;69ea   ; el paso del bicho: 3
	jp dibujo_del_andador		;69ed
mira_si_sube:
	ld a,(0eceah)		;69f0   ; justo en una celda
	and 003h		;69f3   ; los dos bits bajos
	jp nz,anda_de_lado		;69f5
	ld a,(0ecebh)		;69f8   ; la y del bicho
	and 003h		;69fb   ; los dos bits bajos
	jp nz,anda_de_lado		;69fd
	ld hl,0ecebh		;6a00   ; la y del bicho
	ld a,(0ec26h)		;6a03   ; y Jean mas arriba
	cp (hl)			;6a06   ; contra la y del bicho
	jp nc,anda_de_lado		;6a07
	ld a,(0e05eh)		;6a0a   ; el paso del que anda, guardado
	call busca_por_donde_subir		;6a0d   ; si hay por donde subir
	or a			;6a10
	jp nz,dibujo_del_andador		;6a11
anda_de_lado:
	ld a,(0ece9h)		;6a14   ; la especie del bicho
	cp 005h		;6a17   ; mira si es menos de 5
	jp c,un_paso_andando		;6a19
	ld a,(0ece9h)		;6a1c   ; la especie del bicho
	cp 008h		;6a1f   ; mira si es menos de 8
	jp c,un_bote		;6a21
un_paso_andando:
	ld a,(0e05eh)		;6a24   ; el paso del que anda, guardado
	call anda_el_bicho		;6a27   ; si no puede
	or a			;6a2a
	jp nz,dibujo_del_andador		;6a2b
	ld a,(0ecech)		;6a2e   ; se da la vuelta
	cpl			;6a31   ; cambia el signo
	inc a			;6a32
	ld (0ecech),a		;6a33   ; guarda hacia donde va el bicho
	jp dibujo_del_andador		;6a36
un_bote:
	ld a,(0e05eh)		;6a39   ; el paso del que anda, guardado
	call anda_el_bicho		;6a3c   ; media celda a la derecha o a la izquierda, segun A
	or a			;6a3f
	jp nz,altura_del_bote		;6a40
	call baja_el_bicho		;6a43   ; media celda abajo
	or a			;6a46
	jp nz,acaba_el_bote		;6a47
	ld a,(0ecech)		;6a4a   ; hacia donde va el bicho
	cpl			;6a4d   ; cambia el signo
	inc a			;6a4e
	ld (0ecech),a		;6a4f   ; guarda hacia donde va el bicho
acaba_el_bote:
	ld a,003h		;6a52
	ld (0ecedh),a		;6a54   ; el paso del bicho: 3
	jp dibujo_del_andador		;6a57
altura_del_bote:
	ld a,(0ecedh)		;6a5a   ; el paso del bicho
	and 003h		;6a5d   ; los dos bits bajos
	ld l,a			;6a5f
	ld h,000h		;6a60
	ld bc,06970h		;6a62   ; lo que sube y baja en cada bote
	add hl,bc			;6a65
	ld e,(hl)			;6a66   ; la y
	xor a			;6a67
	call mueve_en_los_dos		;6a68   ; lo mueve 2A en x y E en y, si cabe
dibujo_del_andador:
	ld a,(0ecedh)		;6a6b   ; el paso del bicho
	and 003h		;6a6e   ; los dos bits bajos
	ld b,a			;6a70
	ld a,(0e05eh)		;6a71   ; el paso del que anda, guardado
	inc a			;6a74
	add a,a			;6a75
	add a,b			;6a76
	ret			;6a77
busca_por_donde_subir:		; Mira hasta tres celdas hacia arriba: hueco para subir y, al lado, donde pisar. 1 si lo hay
	push af			;6a78
	inc a			;6a79
	ld c,a			;6a7a
	ld b,000h		;6a7b
	dec bc			;6a7d
	ld l,c			;6a7e
	ld h,b			;6a7f
	ld (0e063h),hl		;6a80   ; guarda una celda a un lado u otro
	pop af			;6a83
	dec a			;6a84
	jp nz,borde_de_la_izquierda		;6a85
	ld a,038h		;6a88   ; el borde de la derecha
	jp mira_el_borde		;6a8a
borde_de_la_izquierda:
	xor a			;6a8d
mira_el_borde:
	ld hl,0eceah		;6a8e   ; la x del bicho
	cp (hl)			;6a91   ; contra la x del bicho
	jp nz,celda_del_bicho		;6a92
	xor a			;6a95   ; devuelve 0
	ret			;6a96
celda_del_bicho:
	ld a,(0ecebh)		;6a97   ; la y del bicho
	ld (0e05fh),a		;6a9a   ; guarda la y que sube probando
	push af			;6a9d
	ld a,(0eceah)		;6a9e   ; su celda
	rrca			;6aa1   ; entre 4
	rrca			;6aa2
	and 03fh		;6aa3   ; a celdas
	ld b,a			;6aa5
	pop af			;6aa6
	add a,a			;6aa7   ; por 4
	add a,a			;6aa8   ; 16 por fila
	add a,b			;6aa9
	ld c,a			;6aaa
	ld b,000h		;6aab
	ld hl,0e06ah		;6aad   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	add hl,bc			;6ab0
	ld (0e061h),hl		;6ab1   ; guarda la celda que mira hacia arriba
	xor a			;6ab4
	ld (0e060h),a		;6ab5   ; cuantas celdas sube: a cero
una_celda_mas_arriba:
	cp 003h		;6ab8   ; tres como mucho
	jp nc,no_hay_por_donde		;6aba
	ld hl,(0e061h)		;6abd   ; la celda que mira hacia arriba
	ld bc,0fff0h		;6ac0   ; la fila de encima
	add hl,bc			;6ac3
	ld (0e061h),hl		;6ac4   ; guarda la celda que mira hacia arriba
	ld a,(hl)			;6ac7   ; la celda de encima
	and 080h		;6ac8   ; maciza: no hay paso
	jp nz,no_hay_por_donde		;6aca
	ld a,(0e05fh)		;6acd   ; la y que sube probando
	sub 004h		;6ad0
	ld (0e05fh),a		;6ad2   ; guarda la y que sube probando
	ld e,a			;6ad5   ; la y
	ld a,(0eceah)		;6ad6   ; la x del bicho
	push hl			;6ad9
	call choca_con_otro		;6ada   ; ni otro bicho
	pop hl			;6add
	or a			;6ade
	jp z,mira_el_lado		;6adf   ; no
	jp no_hay_por_donde		;6ae2
mira_el_lado:
	push hl			;6ae5
	ex de,hl			;6ae6
	ld hl,(0e063h)		;6ae7   ; una celda a un lado u otro
	ex de,hl			;6aea
	add hl,de			;6aeb   ; la celda de al lado, a esa altura
	ld a,(hl)			;6aec   ; la celda de al lado
	and 080h		;6aed   ; el bit 7
	pop hl			;6aef
	or a			;6af0
	jp nz,sigue_mirando_arriba		;6af1
	add hl,de			;6af4
	ld bc,00010h		;6af5   ; y la de debajo de esa
	add hl,bc			;6af8   ; la de debajo de esa
	ld a,(hl)			;6af9
	and 080h		;6afa   ; el bit 7
	jp z,sigue_mirando_arriba		;6afc
	ld a,(0e060h)		;6aff   ; cuantas celdas sube
	add a,a			;6b02   ; cuanto tiene que subir
	dec a			;6b03   ; el doble, menos uno
	ld hl,(0ece5h)		;6b04   ; el bicho que toca
	ld bc,0000bh		;6b07   ; cuanto recorre o sube
	add hl,bc			;6b0a
	ld (hl),a			;6b0b
	xor a			;6b0c
	ld (0ecedh),a		;6b0d   ; el paso del bicho: a cero
	ld a,005h		;6b10   ; 5: a subir
	ld (0eceeh),a		;6b12   ; el rumbo del bicho; 0x14, muriendo: 5
	ret			;6b15
sigue_mirando_arriba:
	ld a,(0e060h)		;6b16   ; cuantas celdas sube
	inc a			;6b19
	ld (0e060h),a		;6b1a   ; guarda cuantas celdas sube
	jp una_celda_mas_arriba		;6b1d   ; y otra vuelta
no_hay_por_donde:
	xor a			;6b20   ; devuelve 0
	ret			;6b21
choca_con_otro:		; 1 si en esa x (A) y esa y (E) hay otro bicho
	ld hl,0e066h		;6b22   ; la y que se compara
	ld (hl),e			;6b25
	ld (0e065h),a		;6b26   ; la x que se compara: a cero
	ld bc,0ec45h		;6b29   ; desde el primero
	ld l,c			;6b2c
	ld h,b			;6b2d
	ld (0e068h),hl		;6b2e   ; guarda el bicho con el que se compara
	ld a,(0ecf2h)		;6b31   ; cuantos bichos hay en la sala
	ld e,a			;6b34
	ld hl,0e067h		;6b35   ; los bichos que faltan por comparar
	ld (hl),e			;6b38
otro_con_quien_comparar:
	ld hl,(0ece5h)		;6b39   ; el bicho que toca
	ld a,c			;6b3c   ; el mismo no cuenta
	cp l			;6b3d
	jp nz,compara_el_sitio		;6b3e
	ld a,b			;6b41
	cp h			;6b42
compara_el_sitio:
	jp z,el_siguiente_con_quien_comparar		;6b43
	ld a,(bc)			;6b46
	ld e,c			;6b47
	ld d,b			;6b48
	ld b,a			;6b49
	ld a,(0e065h)		;6b4a   ; la x que se compara
	sub b			;6b4d   ; la distancia en x
	add a,003h		;6b4e   ; a menos de una celda en x
	cp 007h		;6b50
	jp nc,el_siguiente_con_quien_comparar		;6b52
	ld hl,00001h		;6b55   ; la y
	add hl,de			;6b58
	ld a,(0e066h)		;6b59   ; la y que se compara
	sub (hl)			;6b5c   ; y en y
	add a,003h		;6b5d   ; y en y
	cp 007h		;6b5f
	jp nc,el_siguiente_con_quien_comparar		;6b61
	ld a,001h		;6b64   ; devuelve 1
	ret			;6b66
el_siguiente_con_quien_comparar:
	ld hl,(0e068h)		;6b67   ; el bicho con el que se compara
	ex de,hl			;6b6a
	ld hl,00014h		;6b6b   ; 20 bytes por bicho
	add hl,de			;6b6e
	ld c,l			;6b6f
	ld b,h			;6b70
	ld l,c			;6b71
	ld h,b			;6b72
	ld (0e068h),hl		;6b73   ; guarda el bicho con el que se compara
	ld hl,0e067h		;6b76   ; los bichos que faltan por comparar
	ld e,(hl)			;6b79
	dec e			;6b7a   ; uno menos por comparar
	ld hl,0e067h		;6b7b   ; los bichos que faltan por comparar
	ld (hl),e			;6b7e
	inc e			;6b7f
	dec e			;6b80
	jp nz,otro_con_quien_comparar		;6b81
	xor a			;6b84   ; devuelve 0
	ret			;6b85

; ----------------------------------------------------------------------
; DATOS letras: El juego de letras, del espacio (0x20) a 0x8A: las ultimas son
;   la casilla de las barras y las piezas de la portada
;   0x6b86..0x6ede  (856 bytes)
DATA_letras:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 6b86  ........
	defb 038h,038h,038h,038h,000h,038h,038h,000h	; 6b8e  8888.88.
	defb 06ch,06ch,06ch,000h,000h,000h,000h,000h	; 6b96  lll.....
	defb 06ch,06ch,0feh,06ch,0feh,06ch,06ch,000h	; 6b9e  ll.l.ll.
	defb 028h,07eh,0e8h,07ch,02eh,0fch,028h,000h	; 6ba6  (~.|..(.
	defb 0e0h,0ach,0f8h,030h,06eh,0cah,00eh,000h	; 6bae  ...0n...
	defb 078h,0ech,078h,0deh,0cch,0dch,076h,000h	; 6bb6  x.x...v.
	defb 01ch,038h,070h,000h,000h,000h,000h,000h	; 6bbe  .8p.....
	defb 00ch,038h,070h,070h,070h,038h,00ch,000h	; 6bc6  .8ppp8..
	defb 060h,038h,01ch,01ch,01ch,038h,060h,000h	; 6bce  `8...8`.
	defb 018h,0dbh,07eh,03ch,07eh,0dbh,018h,000h	; 6bd6  ..~<~...
	defb 000h,038h,038h,0feh,038h,038h,000h,000h	; 6bde  .88.88..
	defb 000h,000h,000h,000h,000h,038h,038h,060h	; 6be6  .....88`
	defb 000h,000h,000h,07ch,000h,000h,000h,000h	; 6bee  ...|....
	defb 000h,000h,000h,000h,000h,060h,060h,000h	; 6bf6  .....``.
	defb 000h,000h,000h,00eh,01ch,038h,070h,0e0h	; 6bfe  .....8p.
	defb 038h,06ch,0ceh,0ceh,0deh,07ch,038h,000h	; 6c06  8l...|8.
	defb 038h,01ch,01ch,038h,038h,070h,070h,000h	; 6c0e  8..88pp.
	defb 078h,0ech,0ceh,01eh,070h,0feh,03ch,000h	; 6c16  x...p.<.
	defb 07ch,0ceh,01ch,00eh,09eh,0fch,078h,000h	; 6c1e  |.....x.
	defb 03ch,06ch,0cch,0dch,07eh,038h,078h,000h	; 6c26  <l..~8x.
	defb 07eh,0e0h,0fch,00eh,00eh,03ch,0f8h,000h	; 6c2e  ~....<..
	defb 03ch,078h,0f0h,0fch,0e6h,06ch,038h,000h	; 6c36  <x...l8.
	defb 03ch,06eh,04eh,01ch,01ch,038h,038h,000h	; 6c3e  <nN..88.
	defb 03ch,06eh,0ceh,07ch,0ceh,0deh,07ch,000h	; 6c46  <n.|..|.
	defb 038h,06ch,0ceh,07eh,01eh,03ch,078h,000h	; 6c4e  8l.~.<x.
	defb 000h,038h,038h,000h,038h,038h,000h,000h	; 6c56  .88.88..
	defb 000h,000h,038h,038h,000h,038h,038h,060h	; 6c5e  ..88.88`
	defb 01ch,038h,070h,0e0h,070h,038h,01ch,000h	; 6c66  .8p.p8..
	defb 000h,000h,0f8h,000h,0f8h,000h,000h,000h	; 6c6e  ........
	defb 0e0h,070h,038h,01ch,038h,070h,0e0h,000h	; 6c76  .p8.8p..
	defb 07ch,0eeh,00eh,01ch,038h,000h,038h,000h	; 6c7e  |...8.8.
	defb 07ch,0c6h,006h,076h,0d6h,0d6h,07ch,000h	; 6c86  |..v..|.
	defb 038h,07ch,0eeh,0eeh,0feh,0feh,0eeh,000h	; 6c8e  8|......
	defb 0fch,0feh,0e6h,0fch,0e6h,0feh,0fch,000h	; 6c96  ........
	defb 03ch,07eh,0e6h,0e0h,0e6h,07eh,03ch,000h	; 6c9e  <~...~<.
	defb 0f8h,0fch,0eeh,0e6h,0eeh,0fch,0f8h,000h	; 6ca6  ........
	defb 0feh,0feh,0e0h,0fch,0e0h,0feh,0feh,000h	; 6cae  ........
	defb 0feh,0feh,0e0h,0fch,0fch,0e0h,0e0h,000h	; 6cb6  ........
	defb 07ch,0feh,0e0h,0eeh,0e6h,0feh,07eh,000h	; 6cbe  |.....~.
	defb 0eeh,0eeh,0eeh,0feh,0feh,0eeh,0eeh,000h	; 6cc6  ........
	defb 07ch,038h,038h,038h,038h,038h,07ch,000h	; 6cce  |88888|.
	defb 03eh,01ch,01ch,01ch,0dch,0dch,078h,000h	; 6cd6  >.....x.
	defb 0e6h,0eeh,0fch,0f8h,0fch,0eeh,0e6h,000h	; 6cde  ........
	defb 0e0h,0e0h,0e0h,0e0h,0e0h,0feh,0feh,000h	; 6ce6  ........
	defb 0eeh,0feh,0feh,0d6h,0c6h,0c6h,0c6h,000h	; 6cee  ........
	defb 0e6h,0f6h,0feh,0feh,0eeh,0e6h,0e6h,000h	; 6cf6  ........
	defb 07ch,0feh,0eeh,0c6h,0eeh,0feh,07ch,000h	; 6cfe  |.....|.
	defb 0fch,0feh,0e6h,0feh,0fch,0e0h,0e0h,000h	; 6d06  ........
	defb 07ch,0feh,0eeh,0c6h,0deh,0fch,06eh,000h	; 6d0e  |.....n.
	defb 0fch,0feh,0e6h,0fch,0f8h,0ech,0e6h,000h	; 6d16  ........
	defb 07ch,0feh,0e0h,07ch,00eh,0feh,07ch,000h	; 6d1e  |..|..|.
	defb 0feh,0feh,038h,038h,038h,038h,038h,000h	; 6d26  ..88888.
	defb 0eeh,0eeh,0eeh,0eeh,0eeh,0feh,07ch,000h	; 6d2e  ......|.
	defb 0eeh,0eeh,0eeh,0eeh,07ch,038h,010h,000h	; 6d36  ....|8..
	defb 0c6h,0c6h,0d6h,0d6h,0feh,0feh,06ch,000h	; 6d3e  ......l.
	defb 0c6h,0eeh,07ch,038h,07ch,0eeh,0c6h,000h	; 6d46  ..|8|...
	defb 0c6h,0eeh,07ch,038h,038h,038h,038h,000h	; 6d4e  ..|8888.
	defb 0feh,0feh,01ch,038h,070h,0feh,0feh,000h	; 6d56  ...8p...
	defb 07ch,070h,070h,070h,070h,070h,07ch,000h	; 6d5e  |ppppp|.
	defb 0e6h,07ch,038h,07ch,038h,07ch,038h,000h	; 6d66  .|8|8|8.
	defb 07ch,01ch,01ch,01ch,01ch,01ch,07ch,000h	; 6d6e  |.....|.
	defb 038h,07ch,0eeh,000h,000h,000h,000h,000h	; 6d76  8|......
	defb 000h,000h,000h,000h,000h,000h,0f8h,000h	; 6d7e  ........
	defb 070h,038h,01ch,000h,000h,000h,000h,000h	; 6d86  p8......
	defb 000h,000h,07ch,00eh,07eh,0eeh,07eh,000h	; 6d8e  ..|.~.~.
	defb 0e0h,0e0h,0fch,0eeh,0eeh,0eeh,0fch,000h	; 6d96  ........
	defb 000h,000h,07ch,0eeh,0e0h,0eeh,07ch,000h	; 6d9e  ..|...|.
	defb 00eh,00eh,07eh,0eeh,0eeh,0eeh,07eh,000h	; 6da6  ..~...~.
	defb 000h,000h,07ch,0eeh,0feh,0e0h,07ch,000h	; 6dae  ..|...|.
	defb 03ch,076h,070h,0fch,070h,070h,070h,000h	; 6db6  <vp.ppp.
	defb 000h,000h,07eh,0eeh,0eeh,07eh,00eh,07ch	; 6dbe  ..~..~.|
	defb 0e0h,0e0h,0fch,0eeh,0eeh,0eeh,0eeh,000h	; 6dc6  ........
	defb 038h,000h,078h,038h,038h,038h,07ch,000h	; 6dce  8.x888|.
	defb 01ch,000h,03ch,01ch,01ch,01ch,0dch,078h	; 6dd6  ..<....x
	defb 0e0h,0e0h,0eeh,0fch,0f8h,0fch,0eeh,000h	; 6dde  ........
	defb 078h,038h,038h,038h,038h,038h,07ch,000h	; 6de6  x88888|.
	defb 000h,000h,0dch,0feh,0eah,0eah,0eah,000h	; 6dee  ........
	defb 000h,000h,0fch,0eeh,0eeh,0eeh,0eeh,000h	; 6df6  ........
	defb 000h,000h,07ch,0eeh,0eeh,0eeh,07ch,000h	; 6dfe  ..|...|.
	defb 000h,000h,0fch,0eeh,0eeh,0fch,0e0h,0e0h	; 6e06  ........
	defb 000h,000h,07eh,0eeh,0eeh,07eh,00eh,00eh	; 6e0e  ..~..~..
	defb 000h,000h,0fch,0e6h,0e0h,0e0h,0e0h,000h	; 6e16  ........
	defb 000h,000h,07eh,0e0h,07ch,00eh,0fch,000h	; 6e1e  ..~.|...
	defb 070h,070h,0f8h,070h,070h,076h,03ch,000h	; 6e26  pp.ppv<.
	defb 000h,000h,0eeh,0eeh,0eeh,0eeh,076h,000h	; 6e2e  ......v.
	defb 000h,000h,0c6h,0eeh,07ch,038h,010h,000h	; 6e36  ....|8..
	defb 000h,000h,0c6h,0d6h,0d6h,0feh,06ch,000h	; 6e3e  ......l.
	defb 000h,000h,0eeh,07ch,038h,07ch,0eeh,000h	; 6e46  ...|8|..
	defb 000h,000h,0e7h,0e7h,0efh,07fh,007h,03ch	; 6e4e  .......<
	defb 000h,000h,0feh,01ch,038h,070h,0feh,000h	; 6e56  ....8p..
	defb 01eh,038h,038h,070h,038h,038h,01eh,000h	; 6e5e  .88p88..
	defb 01ch,01ch,01ch,000h,01ch,01ch,01ch,000h	; 6e66  ........
	defb 0f0h,038h,038h,01ch,038h,038h,0f0h,000h	; 6e6e  .88.88..
	defb 070h,0feh,01ch,000h,000h,000h,000h,000h	; 6e76  p.......
	defb 038h,044h,0bah,0a2h,0bah,044h,038h,000h	; 6e7e  8D...D8.
	defb 03ch,042h,09dh,0b1h,0b1h,09dh,042h,03ch	; 6e86  <B....B<
	defb 0feh,0feh,0feh,0feh,0feh,0feh,0feh,000h	; 6e8e  ........
	defb 003h,00fh,01fh,03fh,07fh,07fh,0ffh,0ffh	; 6e96  ...?....
	defb 0ffh,0ffh,07fh,07fh,03fh,01fh,00fh,003h	; 6e9e  ....?...
	defb 0c0h,0f0h,0f8h,0fch,0feh,0feh,0ffh,0ffh	; 6ea6  ........
	defb 0ffh,0ffh,0feh,0feh,0fch,0f8h,0f0h,0c0h	; 6eae  ........
	defb 0fch,0f0h,0e0h,0c0h,080h,080h,000h,000h	; 6eb6  ........
	defb 000h,000h,080h,080h,0c0h,0e0h,0f0h,0fch	; 6ebe  ........
	defb 03fh,00fh,007h,003h,001h,001h,000h,000h	; 6ec6  ?.......
	defb 000h,000h,001h,001h,003h,007h,00fh,03fh	; 6ece  .......?
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 6ed6  ........

; ----------------------------------------------------------------------
; DATOS picot_rodando: Cinco dibujos de Picot hecho una bola, 64 bytes cada
;   uno: dos sprites, uno por color
;   0x6ede..0x701e  (320 bytes)
DATA_picot_rodando:
	defb 000h,002h,006h,00fh,00fh,00fh,007h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ede  ................
	defb 060h,088h,090h,0a8h,0a8h,078h,078h,070h,000h,000h,000h,000h,000h,000h,000h,000h	; 6eee  `....xxp........
	defb 007h,01eh,03eh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,07fh,05fh,02fh,01bh,007h,000h,000h	; 6efe  ..>......._/....
	defb 0f0h,0f8h,0fch,0eeh,0eeh,0ffh,0ffh,0ffh,0feh,0feh,0fch,0f8h,0f0h,0c0h,000h,000h	; 6f0e  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,00eh,01eh,01eh,015h,015h,009h,001h,000h	; 6f1e  ................
	defb 000h,000h,060h,010h,000h,004h,000h,000h,000h,0e0h,0f0h,0f0h,0f0h,060h,040h,000h	; 6f2e  ..`..........`@.
	defb 000h,000h,007h,01fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,077h,057h,037h,01bh,007h	; 6f3e  ....?......wW7..
	defb 000h,000h,0f0h,0f8h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0feh,0feh,0fch,078h,070h,0c0h	; 6f4e  .............xp.
	defb 000h,000h,000h,01eh,027h,01fh,007h,078h,01eh,07eh,03eh,01ch,000h,000h,000h,000h	; 6f5e  ....'..x.~>.....
	defb 000h,030h,008h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f6e  .0..............
	defb 000h,007h,01fh,03fh,067h,07fh,0ffh,0ffh,09fh,07fh,07fh,02fh,017h,00dh,003h,000h	; 6f7e  ...?g....../....
	defb 000h,0e0h,0f8h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0feh,0feh,0fch,0f8h,0e0h,000h	; 6f8e  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f9e  ................
	defb 000h,060h,010h,000h,038h,07ch,07eh,078h,01eh,0e0h,0f8h,0e4h,078h,000h,000h,000h	; 6fae  .`..8|~x....x...
	defb 000h,00fh,01fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,07fh,07fh,02fh,017h,00dh,003h,000h	; 6fbe  ...?......./....
	defb 000h,0e0h,0f8h,0fch,0feh,0feh,0ffh,0f9h,0ffh,0ffh,0feh,0e6h,0fch,0f8h,0e0h,000h	; 6fce  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,00ch,01eh,01eh,01eh,01ah,01ah,00ch,000h	; 6fde  ................
	defb 000h,000h,000h,000h,000h,030h,008h,000h,030h,078h,078h,078h,058h,058h,030h,000h	; 6fee  .....0..0xxxXX0.
	defb 000h,000h,000h,000h,007h,01fh,03fh,03fh,07fh,07fh,07fh,07fh,07bh,0bbh,0ffh,073h	; 6ffe  ......??....{..s
	defb 000h,000h,000h,000h,0e0h,0f8h,0fch,0fch,0feh,0feh,0feh,0feh,0deh,0dfh,0ffh,06eh	; 700e  ...............n

; ----------------------------------------------------------------------
; DATOS bloque_1e_rombo: El rombo que da 100 puntos: 32 bytes de dibujo y 32
;   de color
;   0x701e..0x705e  (64 bytes)
DATA_bloque_1e_rombo:
	defb 000h,000h,001h,003h,003h,007h,007h,00fh,000h,000h,080h,0c0h,0c0h,0e0h,0e0h,0f0h	; 701e  ................
	defb 00fh,00fh,00fh,007h,007h,003h,003h,001h,0f0h,0f0h,0f0h,0e0h,0e0h,0c0h,0c0h,080h	; 702e  ................
	defb 0ach,0ach,0ach,0ach,08ch,05ch,0ach,0ach,0ach,0ach,0bch,0bch,09ch,07ch,0bch,0bch	; 703e  .....\.......|..
	defb 0ach,0ach,0ach,0ach,08ch,05ch,0ach,0ach,0bch,0bch,0bch,0bch,09ch,07ch,0bch,0ach	; 704e  .....\.......|..

; ----------------------------------------------------------------------
; DATOS rotulo_del_marcador: "Picot!!" en cuatro trozos de 16 x 16, con sus
;   colores
;   0x705e..0x715e  (256 bytes)
DATA_rotulo_del_marcador:
	defb 001h,007h,00fh,01fh,01fh,03fh,03fh,07fh,0f8h,0fch,0feh,0ffh,09fh,00fh,01fh,0beh	; 705e  .....??.........
	defb 07fh,07eh,0feh,0fch,0fch,0f8h,070h,000h,0fch,0f8h,000h,000h,000h,000h,000h,000h	; 706e  .~....p.........
	defb 081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h	; 707e  ................
	defb 081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h,081h	; 708e  ................
	defb 000h,000h,007h,00fh,00fh,007h,000h,018h,000h,000h,000h,080h,080h,00ch,03eh,07fh	; 709e  ..............>.
	defb 03ch,07ch,07ch,0fch,0f8h,0f8h,070h,000h,0f3h,0e0h,0cch,0deh,0feh,0fch,070h,000h	; 70ae  <||...p.......p.
	defb 071h,071h,071h,071h,071h,071h,071h,071h,071h,071h,071h,071h,071h,051h,051h,051h	; 70be  qqqqqqqqqqqqqQQQ
	defb 071h,071h,071h,071h,071h,071h,071h,071h,051h,051h,051h,051h,051h,051h,051h,071h	; 70ce  qqqqqqqqQQQQQQQq
	defb 000h,000h,000h,000h,000h,00ch,03eh,07fh,000h,000h,000h,008h,01ch,0fch,0ffh,07fh	; 70de  ......>.........
	defb 0f7h,0e7h,0cfh,0deh,0feh,0fch,070h,000h,078h,078h,070h,0f0h,0feh,0fch,078h,000h	; 70ee  ......p.xxp...x.
	defb 021h,021h,021h,021h,021h,021h,021h,021h,021h,021h,091h,091h,091h,091h,091h,091h	; 70fe  !!!!!!!!!!......
	defb 021h,021h,021h,021h,021h,021h,021h,021h,091h,091h,091h,091h,091h,091h,091h,021h	; 710e  !!!!!!!!.......!
	defb 00eh,01fh,01fh,01fh,01eh,01eh,01ch,01ch,00eh,01fh,01fh,01fh,01fh,01eh,01eh,01ch	; 711e  ................
	defb 018h,000h,070h,0f8h,0f8h,0f8h,070h,000h,018h,000h,070h,0f8h,0f8h,0f8h,070h,000h	; 712e  ..p...p...p...p.
	defb 0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h	; 713e  ................
	defb 0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0e1h	; 714e  ................

; ----------------------------------------------------------------------
; DATOS sprite_del_grito: El bocadillo de Jean cuando llama
;   0x715e..0x717e  (32 bytes)
DATA_sprite_del_grito:
	defb 0ebh,0aah,0eah,08bh,000h,000h,020h,020h,010h,014h,00ch,00ah,082h,050h,028h,004h	; 715e  ......  .....P(.
	defb 077h,052h,052h,072h,000h,004h,008h,028h,030h,050h,040h,001h,00ah,014h,020h,040h	; 716e  wRRr...(0P@... @

; ----------------------------------------------------------------------
; DATOS dibujos_que_se_reflejan: Los cuarenta dibujos dobles que se copian
;   dados la vuelta
;   0x717e..0x71ce  (80 bytes)
DATA_dibujos_que_se_reflejan:
	defw 0abceh,0ac0eh,0ac4eh,0ac8eh,0acceh,0ad0eh,0ad4eh,0ad8eh	; 717e
	defw 0adceh,0ae0eh,0ae4eh,0ae8eh,0aeceh,0af0eh,0af4eh,0af8eh	; 718e
	defw 0afceh,0b08eh,0b14eh,0b18eh,0b34eh,0b38eh,0b3ceh,0b40eh	; 719e
	defw 0b90eh,0b24eh,0b28eh,0b2ceh,0b30eh,0b58eh,0b44eh,0b48eh	; 71ae
	defw 0b4ceh,0b50eh,0b74eh,0b7ceh,0b6ceh,0b70eh,0bb0eh,0bb4eh	; 71be

; ----------------------------------------------------------------------
; DATOS a_donde_van_reflejados: Y a que sitio de la RAM va cada uno
;   0x71ce..0x721e  (80 bytes)
DATA_a_donde_van_reflejados:
	defw 0e16ah,0e1aah,0e1eah,0e22ah,0e26ah,0e2aah,0e2eah,0e32ah	; 71ce
	defw 0e36ah,0e3aah,0e3eah,0e42ah,0e46ah,0e4aah,0e5aah,0e5eah	; 71de
	defw 0e62ah,0e4eah,0e52ah,0e56ah,0e66ah,0e6aah,0e6eah,0e72ah	; 71ee
	defw 0e76ah,0e7aah,0e7eah,0e82ah,0e86ah,0e8aah,0e8eah,0e92ah	; 71fe
	defw 0e96ah,0e9aah,0e9eah,0ea2ah,0ea6ah,0eaaah,0eaeah,0eb2ah	; 720e

; ----------------------------------------------------------------------
; DATOS bloques: El dibujo de cada bloque: 0 a 0x1E los de las salas, 0x20 y
;   0x21 el ladrillo, 0x2D y 0x2E las cajas, 0x32 a 0x39 las cosas; 0x3C, nada
;   0x721e..0x7298  (122 bytes)
DATA_bloques:
	defw 08d6fh,08dafh,08e2fh,08defh,08d2dh,08d2dh,08d4eh,08d4eh	; 721e
	defw 08fefh,08fefh,08eafh,08eefh,08fafh,08fafh,0906fh,0906fh	; 722e
	defw 08f6fh,08f6fh,090afh,090afh,087cch,087cch,0858ah,087cch	; 723e
	defw 085cah,0864ah,086cah,0870ah,088cch,0884ch,0701eh,087cch	; 724e
	defw 0878ch,087cch,0878ch,087cch,0874ah,0876bh,0880ch,0884ch	; 725e
	defw 088cch,0888ch,087cch,087cch,087cch,0892dh,088edh,00000h	; 726e
	defw 00000h,00000h,0896dh,089adh,089edh,08badh,08b2dh,08b6dh	; 727e
	defw 08aedh,08a2dh,00000h,00000h,0e12ah	; 728e

; ----------------------------------------------------------------------
; DATOS dibujos_de_chispa: Dos sprites por cada una de las veinte chispas
;   0x7298..0x72e8  (80 bytes)
DATA_dibujos_de_chispa:
	defw 08c4dh,08c6dh	; 7298  -> DATA_chispa_10_0 DATA_chispa_10_1
	defw 08c8dh,08cadh	; 729c  -> DATA_chispa_11_0 DATA_chispa_11_1
	defw 08e6fh,08e8fh	; 72a0  -> DATA_chispa_12_0 DATA_chispa_12_1
	defw 08ccdh,08ccdh	; 72a4  -> DATA_chispa_13_0 DATA_chispa_13_0
	defw 08bedh,08bedh	; 72a8  -> DATA_chispa_14_0 DATA_chispa_14_0
	defw 08bedh,08bedh	; 72ac  -> DATA_chispa_14_0 DATA_chispa_14_0
	defw 08c0dh,08c2dh	; 72b0  -> DATA_chispa_16_0 DATA_chispa_16_1
	defw 08c0dh,08c2dh	; 72b4  -> DATA_chispa_16_0 DATA_chispa_16_1
	defw 0902fh,0904fh	; 72b8  -> DATA_chispa_18_0 DATA_chispa_18_1
	defw 0902fh,0904fh	; 72bc  -> DATA_chispa_18_0 DATA_chispa_18_1
	defw 08cedh,08d0dh	; 72c0  -> DATA_chispa_1a_0 DATA_chispa_1a_1
	defw 08f2fh,08f4fh	; 72c4  -> DATA_chispa_1b_0 DATA_chispa_1b_1
	defw 091afh,091cfh	; 72c8  -> DATA_chispa_1c_0 DATA_chispa_1c_1
	defw 091cfh,091cfh	; 72cc  -> DATA_chispa_1c_1 DATA_chispa_1c_1
	defw 0910fh,0912fh	; 72d0  -> DATA_chispa_1e_0 DATA_chispa_1e_1
	defw 0912fh,0912fh	; 72d4  -> DATA_chispa_1e_1 DATA_chispa_1e_1
	defw 0918fh,0918fh	; 72d8  -> DATA_chispa_20_0 DATA_chispa_20_0
	defw 0918fh,0918fh	; 72dc  -> DATA_chispa_20_0 DATA_chispa_20_0
	defw 090efh,090efh	; 72e0  -> DATA_chispa_22_0 DATA_chispa_22_0
	defw 090efh,090efh	; 72e4  -> DATA_chispa_22_0 DATA_chispa_22_0

; ----------------------------------------------------------------------
; DATOS dibujos_de_especie: Seis sprites por especie; las bajas solo usan tres
;   0x72e8..0x739c  (180 bytes)
DATA_dibujos_de_especie:
	defw 0bc4eh,0bc6eh,0bc8eh,00000h,00000h,00000h	; 72e8
	defw 0bc4eh,0bc6eh,0bc8eh,00000h,00000h,00000h	; 72f4
	defw 0bc4eh,0bc6eh,0bc8eh,00000h,00000h,00000h	; 7300
	defw 0bd4eh,0bd0eh,0bd2eh,00000h,00000h,00000h	; 730c
	defw 0bd4eh,0bd0eh,0bd2eh,00000h,00000h,00000h	; 7318
	defw 0bbeeh,0bc0eh,0bc2eh,00000h,00000h,00000h	; 7324
	defw 0bb8eh,0bbaeh,0bbceh,00000h,00000h,00000h	; 7330
	defw 0bcaeh,0bcceh,0bceeh,00000h,00000h,00000h	; 733c
	defw 0bd4eh,0bd0eh,0bd2eh,00000h,00000h,00000h	; 7348
	defw 0bdaeh,0be2eh,0bdeeh,0bdceh,0be4eh,0be0eh	; 7354
	defw 0bdaeh,0be2eh,0bdeeh,0bdceh,0be4eh,0be0eh	; 7360
	defw 0bdaeh,0be2eh,0bdeeh,0bdceh,0be4eh,0be0eh	; 736c
	defw 0be6eh,0beaeh,0beeeh,0be8eh,0beceh,0bf0eh	; 7378
	defw 0be6eh,0beaeh,0beeeh,0be8eh,0beceh,0bf0eh	; 7384
	defw 0be6eh,0beaeh,0beeeh,0be8eh,0beceh,0bf0eh	; 7390

; ----------------------------------------------------------------------
; DATOS jean_salta_derecha: Los doce dibujos del salto
;   0x739c..0x73b4  (24 bytes)
DATA_jean_salta_derecha:
	defw 0abceh,0abceh,0abceh,0adceh,0adceh,0adceh,0adceh,0ae0eh,0ae0eh,0ae4eh,0ae4eh,0ae4eh	; 739c

; ----------------------------------------------------------------------
; DATOS jean_salta_izquierda
;   0x73b4..0x73cc  (24 bytes)
DATA_jean_salta_izquierda:
	defw 0e16ah,0e16ah,0e16ah,0e36ah,0e36ah,0e36ah,0e36ah,0e3aah,0e3aah,0e3eah,0e3eah,0e3eah	; 73b4

; ----------------------------------------------------------------------
; DATOS jean_andando: Cuatro por lado, y otros cuatro por lado gritando
;   0x73cc..0x73ec  (32 bytes)
DATA_jean_andando:
	defw 0e16ah,0e1aah,0e1eah,0e22ah	; 73cc
	defw 0abceh,0ac0eh,0ac4eh,0ac8eh	; 73d4  -> DATA_jean_00 DATA_jean_01 DATA_jean_02 DATA_jean_03
	defw 0e26ah,0e2aah,0e2eah,0e32ah	; 73dc
	defw 0acceh,0ad0eh,0ad4eh,0ad8eh	; 73e4  -> DATA_jean_04 DATA_jean_05 DATA_jean_06 DATA_jean_07

; ----------------------------------------------------------------------
; DATOS jean_aterrizando
;   0x73ec..0x73fa  (14 bytes)
DATA_jean_aterrizando:
	defw 0e4aah,0e4aah,0b08eh,00000h	; 73ec  -> 0xe4aa 0xe4aa DATA_jean_19 0x0000
	defw 0af0eh,0af0eh,0e4eah	; 73f4  -> DATA_jean_13 DATA_jean_13 0xe4ea

; ----------------------------------------------------------------------
; DATOS jean_empujando
;   0x73fa..0x740a  (16 bytes)
DATA_jean_empujando:
	defw 0e42ah,0e46ah,0e46ah,0b08eh	; 73fa  -> 0xe42a 0xe46a 0xe46a DATA_jean_19
	defw 0ae8eh,0aeceh,0aeceh,0e4eah	; 7402  -> DATA_jean_11 DATA_jean_12 DATA_jean_12 0xe4ea

; ----------------------------------------------------------------------
; DATOS jean_aplastado_dibujos
;   0x740a..0x741e  (20 bytes)
DATA_jean_aplastado_dibujos:
	defw 0af4eh,0af8eh,0afceh,0b00eh,0b04eh,0b00eh,0b04eh,0b00eh,0b04eh,0e12ah	; 740a

; ----------------------------------------------------------------------
; DATOS jean_golpeado_dibujos
;   0x741e..0x742e  (16 bytes)
DATA_jean_golpeado_dibujos:
	defw 0e5aah,0e5eah,0e62ah,0e62ah	; 741e
	defw 0af4eh,0af8eh,0afceh,0afceh	; 7426  -> DATA_jean_14 DATA_jean_15 DATA_jean_16 DATA_jean_16

; ----------------------------------------------------------------------
; DATOS jean_cae_muerto_dibujo
;   0x742e..0x7430  (2 bytes)
DATA_jean_cae_muerto_dibujo:
	defw 0afceh	; 742e  -> DATA_jean_16

; ----------------------------------------------------------------------
; DATOS jean_muerto_dibujo
;   0x7430..0x7432  (2 bytes)
DATA_jean_muerto_dibujo:
	defw 0b04eh	; 7430  -> DATA_jean_18

; ----------------------------------------------------------------------
; DATOS jean_cayendo
;   0x7432..0x7442  (16 bytes)
DATA_jean_cayendo:
	defw 0e3eah,0e3eah,0ae4eh,0ae4eh	; 7432  -> 0xe3ea 0xe3ea DATA_jean_10 DATA_jean_10
	defw 0e52ah,0e56ah,0b14eh,0b18eh	; 743a  -> 0xe52a 0xe56a DATA_jean_22 DATA_jean_23

; ----------------------------------------------------------------------
; DATOS jean_quieto_dibujos: Los cuatro segundos, gritando
;   0x7442..0x7452  (16 bytes)
DATA_jean_quieto_dibujos:
	defw 0b08eh,0b08eh,0e4eah,0e4eah	; 7442  -> DATA_jean_19 DATA_jean_19 0xe4ea 0xe4ea
	defw 0b0ceh,0b10eh,0b0ceh,0b10eh	; 744a  -> DATA_jean_20 DATA_jean_21 DATA_jean_20 DATA_jean_21

; ----------------------------------------------------------------------
; DATOS jean_montado_dibujos
;   0x7452..0x745a  (8 bytes)
DATA_jean_montado_dibujos:
	defw 0e4eah,0ae4eh,0b08eh,0e3eah	; 7452  -> 0xe4ea DATA_jean_10 DATA_jean_19 0xe3ea

; ----------------------------------------------------------------------
; DATOS jean_montado_aterriza
;   0x745a..0x7460  (6 bytes)
DATA_jean_montado_aterriza:
	defw 0b1ceh,0b1ceh,0b1ceh	; 745a  -> DATA_jean_24 DATA_jean_24 DATA_jean_24

; ----------------------------------------------------------------------
; DATOS jean_salto_recto: Tambien los del vuelo
;   0x7460..0x7474  (20 bytes)
DATA_jean_salto_recto:
	defw 0b08eh,0b08eh,0b20eh,0b20eh,0b20eh,0b20eh,0b08eh,0b1ceh,0b1ceh,0b1ceh	; 7460

; ----------------------------------------------------------------------
; DATOS picot_anda_derecha
;   0x7474..0x7484  (16 bytes)
DATA_picot_anda_derecha:
	defw 0b28eh,0b2ceh,0b30eh,0b24eh	; 7474  -> DATA_picot_01 DATA_picot_02 DATA_picot_03 DATA_picot_00
	defw 0b44eh,0b48eh,0b4ceh,0b50eh	; 747c  -> DATA_picot_08 DATA_picot_09 DATA_picot_10 DATA_picot_11

; ----------------------------------------------------------------------
; DATOS picot_anda_izquierda
;   0x7484..0x7494  (16 bytes)
DATA_picot_anda_izquierda:
	defw 0e7eah,0e82ah,0e86ah,0e7aah	; 7484
	defw 0e8eah,0e92ah,0e96ah,0e9aah	; 748c

; ----------------------------------------------------------------------
; DATOS picot_se_vuelve_1
;   0x7494..0x749a  (6 bytes)
DATA_picot_se_vuelve_1:
	defw 0b6ceh,0b70eh,0b6ceh	; 7494  -> DATA_picot_18 DATA_picot_19 DATA_picot_18

; ----------------------------------------------------------------------
; DATOS picot_se_vuelve_2
;   0x749a..0x74a0  (6 bytes)
DATA_picot_se_vuelve_2:
	defw 0ea6ah,0eaaah,0ea6ah	; 749a

; ----------------------------------------------------------------------
; DATOS picot_se_vuelve_3
;   0x74a0..0x74a6  (6 bytes)
DATA_picot_se_vuelve_3:
	defw 0b74eh,0b78eh,0b7ceh	; 74a0  -> DATA_picot_20 DATA_picot_21 DATA_picot_22

; ----------------------------------------------------------------------
; DATOS picot_se_vuelve_4
;   0x74a6..0x74ac  (6 bytes)
DATA_picot_se_vuelve_4:
	defw 0e9eah,0b78eh,0ea2ah	; 74a6  -> 0xe9ea DATA_picot_21 0xea2a

; ----------------------------------------------------------------------
; DATOS picot_flota_dibujos
;   0x74ac..0x74b4  (8 bytes)
DATA_picot_flota_dibujos:
	defw 0b5ceh,0b60eh,0b64eh,0b68eh	; 74ac  -> DATA_picot_14 DATA_picot_15 DATA_picot_16 DATA_picot_17

; ----------------------------------------------------------------------
; DATOS picot_cayendo
;   0x74b4..0x74bc  (8 bytes)
DATA_picot_cayendo:
	defw 0b54eh,0b58eh,0b54eh,0e8aah	; 74b4  -> DATA_picot_12 DATA_picot_13 DATA_picot_12 0xe8aa

; ----------------------------------------------------------------------
; DATOS picot_empujado
;   0x74bc..0x74cc  (16 bytes)
DATA_picot_empujado:
	defw 0e66ah,0e6aah,0e6eah,0e72ah	; 74bc
	defw 0b34eh,0b38eh,0b3ceh,0b40eh	; 74c4  -> DATA_picot_04 DATA_picot_05 DATA_picot_06 DATA_picot_07

; ----------------------------------------------------------------------
; DATOS picot_aterriza_dibujos
;   0x74cc..0x74d2  (6 bytes)
DATA_picot_aterriza_dibujos:
	defw 0b80eh,0b84eh,0b88eh	; 74cc  -> DATA_picot_23 DATA_picot_24 DATA_picot_25

; ----------------------------------------------------------------------
; DATOS picot_encima_dibujos
;   0x74d2..0x74ec  (26 bytes)
DATA_picot_encima_dibujos:
	defw 0b90eh,0b8ceh,0e76ah,0b8ceh,0b94eh,0b98eh,0b9ceh,0ba0eh,0ba4eh,0ba8eh,0baceh,0ba8eh,0baceh	; 74d2

; ----------------------------------------------------------------------
; DATOS final_picot_gira
;   0x74ec..0x74f4  (8 bytes)
DATA_final_picot_gira:
	defw 0bb0eh,0bb4eh,0eaeah,0eb2ah	; 74ec  -> DATA_picot_35 DATA_picot_36 0xeaea 0xeb2a

; ----------------------------------------------------------------------
; DATOS final_cambio: Picot, el resplandor y Marie
;   0x74f4..0x74fa  (6 bytes)
DATA_final_cambio:
	defw 0b54eh,0bf2eh,0914fh	; 74f4  -> DATA_picot_12 DATA_resplandor_dibujo DATA_marie

; ----------------------------------------------------------------------
; DATOS resplandor: Nada y el resplandor: volando se turnan
;   0x74fa..0x74fe  (4 bytes)
DATA_resplandor:
	defw 0e12ah,0bf2eh	; 74fa  -> 0xe12a DATA_resplandor_dibujo

; ----------------------------------------------------------------------
; DATOS picot_bota_dibujos
;   0x74fe..0x7516  (24 bytes)
DATA_picot_bota_dibujos:
	defw 06fdeh,06f1eh,06f5eh,06f5eh,06edeh,06f9eh,06f1eh,06f5eh,06edeh,06f9eh,06f9eh,06f1eh	; 74fe

; ----------------------------------------------------------------------
; DATOS picot_rodando_dibujos: Ocho por lado, y otros ocho con los de volverse
;   0x7516..0x7546  (48 bytes)
DATA_picot_rodando_dibujos:
	defw 06f5eh,06f5eh,06f1eh,06f1eh,06f9eh,06f9eh,06edeh,06edeh	; 7516
	defw 06edeh,06edeh,06f9eh,06f9eh,06f1eh,06f1eh,06f5eh,06f5eh	; 7526
	defw 0b74eh,0b78eh,0b74eh,0b7ceh,0e9eah,0b78eh,0e9eah,0ea2ah	; 7536

; ----------------------------------------------------------------------
; DATOS fuerza_de_las_especies: La de cada bicho, que son tambien las centenas
;   de puntos que da; en las chispas, las vueltas que espera
;   0x7546..0x756a  (36 bytes)
DATA_fuerza_de_las_especies:
	defb 007h,003h,009h,006h,004h,006h,007h,004h,007h,032h,023h,014h,028h,01eh,00fh,000h	; 7546  .........2#.(...
	defb 028h,014h,014h,028h,028h,028h,014h,014h,00ah,00ah,00ah,00ah,014h,014h,014h,014h,014h,014h,014h,014h	; 7556  (..(((..............

; ----------------------------------------------------------------------
; DATOS dano_de_las_especies: Lo que quita al tocar
;   0x756a..0x758e  (36 bytes)
DATA_dano_de_las_especies:
	defb 00eh,006h,012h,00ch,008h,00ch,00eh,008h,00eh,01eh,019h,014h,019h,014h,00fh,000h	; 756a  ................
	defb 019h,012h,012h,019h,019h,019h,012h,012h,014h,014h,014h,014h,019h,019h,040h,040h,019h,019h,019h,019h	; 757a  ..............@@....

; ----------------------------------------------------------------------
; DATOS ritmo_de_las_especies: Se mueve una de cada 2 elevado a esto
;   0x758e..0x75b2  (36 bytes)
DATA_ritmo_de_las_especies:
	defb 001h,001h,002h,002h,001h,001h,002h,001h,002h,002h,002h,001h,002h,002h,001h,000h	; 758e  ................
	defb 002h,000h,000h,001h,001h,001h,000h,000h,001h,001h,002h,002h,001h,001h,002h,002h,001h,001h,002h,002h	; 759e  ....................

; ----------------------------------------------------------------------
; DATOS chispas_en_x: Hacia donde sale cada chispa
;   0x75b2..0x75c6  (20 bytes)
DATA_chispas_en_x:
	defb 000h,000h,000h,000h,001h,0ffh,001h,0ffh,001h,0ffh,000h,000h,000h,000h,000h,000h,001h,0ffh,001h,0ffh	; 75b2  ....................

; ----------------------------------------------------------------------
; DATOS chispas_en_y
;   0x75c6..0x75da  (20 bytes)
DATA_chispas_en_y:
	defb 0feh,0feh,002h,002h,000h,000h,000h,000h,000h,000h,0feh,002h,0feh,002h,0feh,002h,000h,000h,000h,000h	; 75c6  ....................

; ----------------------------------------------------------------------
; DATOS ocho_bytes_sin_uso: Nadie los lee
;   0x75da..0x75e2  (8 bytes)
DATA_ocho_bytes_sin_uso:
	defb 011h,051h,081h,0d1h,021h,071h,0a1h,0f1h	; 75da  .Q..!q..

; ----------------------------------------------------------------------
; DATOS colores_de_picot: El color de su cuerpo segun el nivel, de 1 a 4; el
;   del 5 solo sale en la escena final, y el del 0, nunca
;   0x75e2..0x75e8  (6 bytes)
DATA_colores_de_picot:
	defb 006h,008h,007h,005h,002h,009h	; 75e2

; ----------------------------------------------------------------------
; DATOS sala_ex: El plano de todas las salas JX
;   0x75e8..0x760a  (34 bytes)
DATA_sala_ex:
	defb 000h,000h,000h,000h	; 75e8
	defw 01555h,00555h,00555h,04555h,04155h,00155h,01055h,01454h,05454h,05410h,05010h,04101h,00541h,00555h,01555h	; 75ec

; ----------------------------------------------------------------------
; DATOS lista_de_salas: Un byte por sala, 16 por piso: bit 7, reflejada; bit
;   6, un plano de los repetidos, con el grupo en los bits 4 y 5 y el guardian
;   en los cuatro bajos; si no, cual de los ocho planos del piso
;   0x760a..0x76aa  (160 bytes)
DATA_lista_de_salas:
	defb 000h,001h,047h,04fh,05fh,002h,003h,04eh,041h,004h,084h,048h,005h,048h,006h,007h	; 760a  ..GO_..NA..H.H..
	defb 007h,006h,0ffh,0dfh,0c0h,005h,004h,0d8h,0c4h,003h,002h,0d6h,0c6h,0cfh,001h,000h	; 761a  ................
	defb 007h,006h,0c5h,005h,004h,0efh,0ffh,003h,0c1h,002h,0f1h,0dfh,0cdh,0cfh,001h,000h	; 762a  ................
	defb 000h,001h,04fh,057h,07fh,002h,003h,058h,07fh,004h,06fh,05fh,005h,043h,006h,007h	; 763a  ..OW...X..o_.C..
	defb 000h,001h,04fh,05fh,07fh,002h,070h,003h,06fh,04fh,004h,005h,006h,042h,04eh,007h	; 764a  ..O_..p.oO...BN.
	defb 007h,006h,0efh,005h,0d2h,0c5h,004h,0ffh,0d5h,003h,0efh,0ffh,002h,0c7h,001h,000h	; 765a  ................
	defb 000h,001h,077h,07fh,002h,06fh,04ah,003h,04fh,056h,004h,005h,06fh,04fh,006h,007h	; 766a  ..w..oJ.OV..oO..
	defb 007h,006h,0c1h,0efh,005h,004h,0ffh,003h,0cbh,0ceh,0efh,002h,0ffh,0ddh,001h,000h	; 767a  ................
	defb 000h,001h,043h,05ch,07fh,06fh,002h,04fh,003h,050h,004h,005h,07fh,06fh,006h,007h	; 768a  ..C\.o.O.P...o..
	defb 000h,062h,001h,046h,002h,070h,003h,06fh,04ah,004h,005h,006h,0f5h,0dfh,0cfh,007h	; 769a  .b.F.p.oJ.......

; ----------------------------------------------------------------------
; DATOS plano_00: El 0 del piso 0
;   0x76aa..0x76cc  (34 bytes)
DATA_plano_00:
	defb 007h,099h,0e5h,089h	; 76aa
	defw 01555h,003ffh,003ffh,003ffh,003ffh,003ffh,003ffh,003ffh,003ffh,04000h,050ffh,058ffh,050ffh,050ffh,050ffh	; 76ae

; ----------------------------------------------------------------------
; DATOS plano_01: El 1 del piso 0
;   0x76cc..0x76ee  (34 bytes)
DATA_plano_01:
	defb 007h,099h,0e6h,074h	; 76cc
	defw 050ffh,050ffh,050ffh,050ffh,05000h,050ffh,040ffh,060ffh,040ffh,04000h,0813fh,001bfh,0813fh,00000h,00000h	; 76d0

; ----------------------------------------------------------------------
; DATOS plano_02: El 2 del piso 0
;   0x76ee..0x7710  (34 bytes)
DATA_plano_02:
	defb 005h,096h,0e8h,091h	; 76ee
	defw 05550h,00150h,00150h,08150h,00140h,00140h,00040h,06040h,05060h,0d000h,0d000h,0d600h,0f400h,0f400h,0f400h	; 76f2

; ----------------------------------------------------------------------
; DATOS plano_03: El 3 del piso 0
;   0x7710..0x7732  (34 bytes)
DATA_plano_03:
	defb 005h,096h,0f1h,07ch	; 7710
	defw 0f400h,0f400h,0f400h,0f400h,05400h,0d000h,0d000h,0d000h,0d000h,05080h,04000h,08000h,00800h,00000h,00000h	; 7714

; ----------------------------------------------------------------------
; DATOS plano_04: El 4 del piso 0
;   0x7732..0x7754  (34 bytes)
DATA_plano_04:
	defb 001h,09eh,000h,000h	; 7732
	defw 00000h,00000h,00001h,00001h,00005h,04005h,05001h,05c00h,04008h,07000h,04080h,05002h,05405h,05415h,05415h	; 7736

; ----------------------------------------------------------------------
; DATOS plano_05: El 5 del piso 0
;   0x7754..0x7776  (34 bytes)
DATA_plano_05:
	defb 008h,09eh,0e4h,074h	; 7754
	defw 00000h,00000h,0401ch,05058h,05140h,04180h,06000h,04000h,00000h,01800h,01400h,00580h,00970h,00000h,00000h	; 7758

; ----------------------------------------------------------------------
; DATOS plano_06: El 6 del piso 0
;   0x7776..0x7798  (34 bytes)
DATA_plano_06:
	defb 08ch,09eh,095h,07ch	; 7776
	defw 00000h,00000h,00250h,0025ch,0825ch,0825ch,0825ch,0825ch,0825ch,0825ch,08250h,05040h,05000h,05400h,05400h	; 777a

; ----------------------------------------------------------------------
; DATOS plano_07: El 7 del piso 0
;   0x7798..0x77ba  (34 bytes)
DATA_plano_07:
	defb 004h,098h,096h,099h	; 7798
	defw 05400h,05400h,05400h,0501fh,0581fh,04010h,06010h,043dfh,063dfh,00010h,08010h,003dfh,083dfh,00010h,01555h	; 779c

; ----------------------------------------------------------------------
; DATOS plano_08: El 0 del piso 1
;   0x77ba..0x77dc  (34 bytes)
DATA_plano_08:
	defb 08ch,096h,0e1h,099h	; 77ba
	defw 047d0h,047d0h,00942h,00902h,00a02h,04a02h,04a02h,00a02h,00a05h,0090bh,0f40bh,0d00bh,0400bh,0000bh,01555h	; 77be

; ----------------------------------------------------------------------
; DATOS plano_09: El 1 del piso 1
;   0x77dc..0x77fe  (34 bytes)
DATA_plano_09:
	defb 08ch,096h,0e3h,07dh	; 77dc
	defw 00000h,00000h,0782dh,0782dh,0782dh,0782dh,05000h,0400bh,04a0bh,04a0bh,00a0bh,00a00h,04a10h,04010h,047d0h	; 77e0

; ----------------------------------------------------------------------
; DATOS plano_0a: El 2 del piso 1
;   0x77fe..0x7820  (34 bytes)
DATA_plano_0a:
	defb 006h,09ah,095h,072h	; 77fe
	defw 00700h,00700h,00300h,081c0h,0c1e0h,0c1e0h,0e070h,07070h,07078h,07800h,05400h,05500h,05550h,05550h,05550h	; 7802

; ----------------------------------------------------------------------
; DATOS plano_0b: El 3 del piso 1
;   0x7820..0x7842  (34 bytes)
DATA_plano_0b:
	defb 006h,09ah,0c6h,032h	; 7820
	defw 00000h,00000h,07471h,07070h,07078h,07870h,07078h,0c870h,0c070h,0e1c0h,0c1c0h,0c1c0h,0c700h,00700h,00700h	; 7824

; ----------------------------------------------------------------------
; DATOS plano_0c: El 4 del piso 1
;   0x7842..0x7864  (34 bytes)
DATA_plano_0c:
	defb 008h,09eh,095h,022h	; 7842
	defw 00100h,0010ch,005b4h,046d4h,04558h,03541h,03505h,0b416h,01050h,03400h,03400h,03600h,04010h,05810h,05550h	; 7846

; ----------------------------------------------------------------------
; DATOS plano_0d: El 5 del piso 1
;   0x7864..0x7886  (34 bytes)
DATA_plano_0d:
	defb 00eh,09eh,08dh,043h	; 7864
	defw 00000h,00000h,00555h,00000h,05558h,06350h,04350h,04340h,04340h,00340h,00140h,00103h,00103h,00103h,00103h	; 7868

; ----------------------------------------------------------------------
; DATOS plano_0e: El 6 del piso 1
;   0x7886..0x78a8  (34 bytes)
DATA_plano_0e:
	defb 000h,09bh,0f1h,072h	; 7886
	defw 00150h,00050h,00a10h,04010h,07812h,07010h,04010h,04010h,04010h,07010h,07c00h,07f00h,07fd0h,07fd0h,05550h	; 788a

; ----------------------------------------------------------------------
; DATOS plano_0f: El 7 del piso 1
;   0x78a8..0x78ca  (34 bytes)
DATA_plano_0f:
	defb 000h,099h,0c2h,03bh	; 78a8
	defw 01555h,003ffh,003ffh,00111h,008ffh,000ffh,02011h,000bfh,0083fh,00201h,0202fh,00203h,00000h,00150h,00150h	; 78ac

; ----------------------------------------------------------------------
; DATOS plano_10: El 0 del piso 2
;   0x78ca..0x78ec  (34 bytes)
DATA_plano_10:
	defb 008h,09bh,096h,067h	; 78ca
	defw 0041ch,0541ch,0581ch,0401ch,0041ch,00600h,00400h,004c0h,005e0h,005c0h,00570h,00470h,00478h,00470h,01555h	; 78ce

; ----------------------------------------------------------------------
; DATOS plano_11: El 1 del piso 2
;   0x78ec..0x790e  (34 bytes)
DATA_plano_11:
	defb 008h,09bh,095h,047h	; 78ec
	defw 00000h,00000h,0601ch,0401ch,0411ch,0419ch,0501ch,0100ch,01800h,01060h,01040h,05400h,0041ch,0041ch,0541ch	; 78f0

; ----------------------------------------------------------------------
; DATOS plano_12: El 2 del piso 2
;   0x790e..0x7930  (34 bytes)
DATA_plano_12:
	defb 002h,09eh,096h,07ch	; 790e
	defw 003c0h,003c0h,00800h,0003ch,0103ch,01200h,09000h,00100h,00100h,00100h,00011h,00010h,05150h,05550h,05550h	; 7912

; ----------------------------------------------------------------------
; DATOS plano_13: El 3 del piso 2
;   0x7930..0x7952  (34 bytes)
DATA_plano_13:
	defb 000h,09eh,030h,044h	; 7930
	defw 00550h,00550h,0c543h,0c543h,05565h,04001h,04001h,05041h,05041h,04041h,00401h,00501h,01545h,00000h,00000h	; 7934

; ----------------------------------------------------------------------
; DATOS plano_14: El 4 del piso 2
;   0x7952..0x7974  (34 bytes)
DATA_plano_14:
	defb 003h,09eh,094h,099h	; 7952
	defw 00410h,00610h,00418h,08410h,00400h,00010h,00410h,00450h,00440h,00400h,0543fh,0503fh,0003fh,0003fh,0003fh	; 7956

; ----------------------------------------------------------------------
; DATOS plano_15: El 5 del piso 2
;   0x7974..0x7996  (34 bytes)
DATA_plano_15:
	defb 005h,099h,0f1h,072h	; 7974
	defw 00000h,00000h,00855h,0807dh,0007dh,0207dh,04055h,0d800h,0f400h,0f400h,0d010h,04010h,00010h,00410h,00410h	; 7978

; ----------------------------------------------------------------------
; DATOS plano_16: El 6 del piso 2
;   0x7996..0x79b8  (34 bytes)
DATA_plano_16:
	defb 088h,09eh,095h,092h	; 7996
	defw 04410h,04410h,00710h,04b1bh,0401bh,06710h,05710h,05810h,05060h,08040h,00400h,00600h,00570h,00000h,00000h	; 799a

; ----------------------------------------------------------------------
; DATOS plano_17: El 7 del piso 2
;   0x79b8..0x79da  (34 bytes)
DATA_plano_17:
	defb 088h,09eh,0e6h,034h	; 79b8
	defw 01555h,01050h,00000h,00500h,01550h,02560h,00000h,08000h,07800h,07720h,0771ch,0471ch,0441ch,04410h,04410h	; 79bc

; ----------------------------------------------------------------------
; DATOS plano_18: El 0 del piso 3
;   0x79da..0x79fc  (34 bytes)
DATA_plano_18:
	defb 007h,09eh,0e5h,08ah	; 79da
	defw 01555h,00000h,00007h,00077h,00377h,04364h,04046h,04046h,04004h,05404h,04504h,04980h,04140h,04140h,04540h	; 79de

; ----------------------------------------------------------------------
; DATOS plano_19: El 1 del piso 3
;   0x79fc..0x7a1e  (34 bytes)
DATA_plano_19:
	defb 007h,09eh,096h,04ah	; 79fc
	defw 04540h,04540h,04500h,0f500h,0f500h,0f540h,04160h,05058h,05410h,00510h,00108h,08010h,00054h,00000h,00000h	; 7a00

; ----------------------------------------------------------------------
; DATOS plano_1a: El 2 del piso 3
;   0x7a1e..0x7a40  (34 bytes)
DATA_plano_1a:
	defb 083h,096h,0c1h,058h	; 7a1e
	defw 05550h,07fd0h,043d0h,00340h,01040h,03400h,00d02h,00101h,00235h,00101h,00d02h,03402h,01002h,00000h,00000h	; 7a22

; ----------------------------------------------------------------------
; DATOS plano_1b: El 3 del piso 3
;   0x7a40..0x7a62  (34 bytes)
DATA_plano_1b:
	defb 082h,096h,0a6h,049h	; 7a40
	defw 00000h,00000h,04000h,0d001h,0f402h,0d021h,04002h,0d021h,0f402h,0f401h,0f402h,0d021h,04002h,00000h,00000h	; 7a44

; ----------------------------------------------------------------------
; DATOS plano_1c: El 4 del piso 3
;   0x7a62..0x7a84  (34 bytes)
DATA_plano_1c:
	defb 00ah,09eh,0f4h,071h	; 7a62
	defw 05550h,05bd0h,043d0h,04050h,04140h,04100h,00100h,00100h,00400h,00400h,00400h,00400h,00000h,05810h,05550h	; 7a66

; ----------------------------------------------------------------------
; DATOS plano_1d: El 5 del piso 3
;   0x7a84..0x7aa6  (34 bytes)
DATA_plano_1d:
	defb 003h,098h,0cbh,059h	; 7a84
	defw 05550h,05550h,01110h,00000h,08440h,04560h,0ccc0h,0eee0h,0ccc0h,00000h,03330h,03bb0h,03330h,00000h,00000h	; 7a88

; ----------------------------------------------------------------------
; DATOS plano_1e: El 6 del piso 3
;   0x7aa6..0x7ac8  (34 bytes)
DATA_plano_1e:
	defb 003h,09eh,0f5h,033h	; 7aa6
	defw 00000h,00000h,00055h,0405bh,04053h,06053h,04040h,05060h,01840h,01000h,05400h,00400h,05540h,00050h,05550h	; 7aaa

; ----------------------------------------------------------------------
; DATOS plano_1f: El 7 del piso 3
;   0x7ac8..0x7aea  (34 bytes)
DATA_plano_1f:
	defb 083h,099h,0e6h,04bh	; 7ac8
	defw 0ffd0h,0ffd0h,04010h,04000h,04080h,04080h,04002h,05081h,0d401h,0f502h,0fd41h,0ff41h,00081h,01002h,01555h	; 7acc

; ----------------------------------------------------------------------
; DATOS plano_20: El 0 del piso 4
;   0x7aea..0x7b0c  (34 bytes)
DATA_plano_20:
	defb 004h,098h,096h,084h	; 7aea
	defw 01555h,01410h,00000h,04140h,04550h,0ffd8h,0ffd0h,05550h,0ffd8h,0ffd0h,05558h,0ffd0h,0ffd0h,05550h,05550h	; 7aee

; ----------------------------------------------------------------------
; DATOS plano_21: El 1 del piso 4
;   0x7b0c..0x7b2e  (34 bytes)
DATA_plano_21:
	defb 004h,098h,0a5h,07dh	; 7b0c
	defw 0ffd0h,0ffd0h,05550h,00414h,08404h,00444h,08444h,00446h,00464h,08444h,00640h,00040h,08555h,00000h,00000h	; 7b10

; ----------------------------------------------------------------------
; DATOS plano_22: El 2 del piso 4
;   0x7b2e..0x7b50  (34 bytes)
DATA_plano_22:
	defb 080h,09eh,0e6h,029h	; 7b2e
	defw 05550h,05550h,05550h,05040h,08000h,0041ch,0155ch,0055ch,08000h,08100h,08000h,04010h,04050h,05550h,05550h	; 7b32

; ----------------------------------------------------------------------
; DATOS plano_23: El 3 del piso 4
;   0x7b50..0x7b72  (34 bytes)
DATA_plano_23:
	defb 000h,09eh,0e1h,045h	; 7b50
	defw 05550h,05550h,05400h,04000h,00100h,08143h,02143h,00143h,00003h,00050h,02050h,00000h,00210h,00010h,05550h	; 7b54

; ----------------------------------------------------------------------
; DATOS plano_24: El 4 del piso 4
;   0x7b72..0x7b94  (34 bytes)
DATA_plano_24:
	defb 002h,09eh,094h,078h	; 7b72
	defw 00000h,00000h,0005ch,00140h,00500h,00010h,05010h,05550h,05140h,04040h,00000h,0c002h,00780h,0041ch,01450h	; 7b76

; ----------------------------------------------------------------------
; DATOS plano_25: El 5 del piso 4
;   0x7b94..0x7bb6  (34 bytes)
DATA_plano_25:
	defb 002h,09eh,0eeh,02dh	; 7b94
	defw 01450h,00450h,00450h,0841ch,0241ch,0801ch,0041ch,0271ch,0801ch,0455ch,00140h,00900h,08100h,00100h,00100h	; 7b98

; ----------------------------------------------------------------------
; DATOS plano_26: El 6 del piso 4
;   0x7bb6..0x7bd8  (34 bytes)
DATA_plano_26:
	defb 002h,09eh,0f5h,064h	; 7bb6
	defw 00100h,00900h,00100h,00150h,0821ch,0001ch,04550h,00030h,01450h,0189ch,0001ch,01550h,003f0h,00000h,00000h	; 7bba

; ----------------------------------------------------------------------
; DATOS plano_27: El 7 del piso 4
;   0x7bd8..0x7bfa  (34 bytes)
DATA_plano_27:
	defb 082h,09eh,096h,047h	; 7bd8
	defw 00000h,00000h,00140h,00502h,00410h,00417h,01417h,01007h,00027h,04017h,05550h,00140h,00002h,01ffch,01555h	; 7bdc

; ----------------------------------------------------------------------
; DATOS plano_28: El 0 del piso 5
;   0x7bfa..0x7c1c  (34 bytes)
DATA_plano_28:
	defb 001h,09eh,095h,082h	; 7bfa
	defw 01114h,01114h,00114h,01000h,0001ch,00017h,00017h,00180h,00100h,00108h,00100h,00010h,01c00h,01c00h,01555h	; 7bfe

; ----------------------------------------------------------------------
; DATOS plano_29: El 1 del piso 5
;   0x7c1c..0x7c3e  (34 bytes)
DATA_plano_29:
	defb 08eh,09eh,0d3h,05bh	; 7c1c
	defw 00000h,00000h,06180h,06180h,06180h,061c7h,06017h,06150h,06100h,06100h,05515h,08000h,05514h,00114h,00114h	; 7c20

; ----------------------------------------------------------------------
; DATOS plano_2a: El 2 del piso 5
;   0x7c3e..0x7c60  (34 bytes)
DATA_plano_2a:
	defb 007h,09eh,0e6h,038h	; 7c3e
	defw 05550h,03690h,03680h,03600h,00503h,00143h,00103h,01010h,01450h,03540h,03680h,03600h,00515h,00000h,00000h	; 7c42

; ----------------------------------------------------------------------
; DATOS plano_2b: El 3 del piso 5
;   0x7c60..0x7c82  (34 bytes)
DATA_plano_2b:
	defb 086h,09eh,0e5h,026h	; 7c60
	defw 0003fh,0003fh,0203fh,01800h,01600h,00154h,06004h,00644h,00000h,01c5ch,00040h,00000h,005dch,00000h,00000h	; 7c64

; ----------------------------------------------------------------------
; DATOS plano_2c: El 4 del piso 5
;   0x7c82..0x7ca4  (34 bytes)
DATA_plano_2c:
	defb 005h,09eh,0f9h,064h	; 7c82
	defw 00000h,00000h,00155h,005ffh,00600h,00400h,00600h,08400h,00580h,00140h,08040h,04040h,05400h,05550h,05550h	; 7c86

; ----------------------------------------------------------------------
; DATOS plano_2d: El 5 del piso 5
;   0x7ca4..0x7cc6  (34 bytes)
DATA_plano_2d:
	defb 08bh,09eh,096h,073h	; 7ca4
	defw 05550h,05550h,00003h,01003h,00440h,04880h,04003h,04003h,04880h,00440h,00403h,00003h,04040h,04050h,05550h	; 7ca8

; ----------------------------------------------------------------------
; DATOS plano_2e: El 6 del piso 5
;   0x7cc6..0x7ce8  (34 bytes)
DATA_plano_2e:
	defb 002h,099h,0c4h,062h	; 7cc6
	defw 07fc0h,07fc0h,07cc0h,04000h,00088h,00000h,00202h,00010h,04010h,05050h,04040h,00400h,00500h,00140h,00000h	; 7cca

; ----------------------------------------------------------------------
; DATOS plano_2f: El 7 del piso 5
;   0x7ce8..0x7d0a  (34 bytes)
DATA_plano_2f:
	defb 002h,099h,095h,093h	; 7ce8
	defw 01555h,00000h,00080h,00008h,07e00h,07c00h,07c02h,07c20h,05000h,04088h,04800h,05400h,07fc0h,07fc0h,07fc0h	; 7cec

; ----------------------------------------------------------------------
; DATOS plano_30: El 0 del piso 6
;   0x7d0a..0x7d2c  (34 bytes)
DATA_plano_30:
	defb 008h,09eh,091h,06dh	; 7d0a
	defw 01555h,01b6fh,0180fh,01000h,01400h,00500h,00140h,04050h,05010h,05000h,04100h,06140h,04040h,06050h,05550h	; 7d0e

; ----------------------------------------------------------------------
; DATOS plano_31: El 1 del piso 6
;   0x7d2c..0x7d4e  (34 bytes)
DATA_plano_31:
	defb 008h,09eh,0a5h,027h	; 7d2c
	defw 05550h,03d50h,0bd00h,00180h,01100h,01900h,01000h,00000h,01800h,01060h,01157h,011f0h,00000h,0f7d0h,05550h	; 7d30

; ----------------------------------------------------------------------
; DATOS plano_32: El 2 del piso 6
;   0x7d4e..0x7d70  (34 bytes)
DATA_plano_32:
	defb 090h,09eh,096h,079h	; 7d4e
	defw 05550h,0aaa0h,00003h,04003h,05003h,00003h,02a80h,02a80h,00003h,00103h,00503h,00403h,04003h,05010h,05a90h	; 7d52

; ----------------------------------------------------------------------
; DATOS plano_33: El 3 del piso 6
;   0x7d70..0x7d92  (34 bytes)
DATA_plano_33:
	defb 000h,098h,0e5h,049h	; 7d70
	defw 00000h,00000h,00020h,00000h,04008h,05001h,0fcffh,0fcffh,0fcffh,04005h,08001h,00002h,02000h,00080h,00002h	; 7d74

; ----------------------------------------------------------------------
; DATOS plano_34: El 4 del piso 6
;   0x7d92..0x7db4  (34 bytes)
DATA_plano_34:
	defb 006h,099h,0c4h,067h	; 7d92
	defw 05550h,05410h,05400h,040f0h,063f0h,003f0h,083f0h,000f0h,003f0h,083f0h,04380h,05000h,05800h,05410h,05550h	; 7d96

; ----------------------------------------------------------------------
; DATOS plano_35: El 5 del piso 6
;   0x7db4..0x7dd6  (34 bytes)
DATA_plano_35:
	defb 006h,099h,0ffh,02bh	; 7db4
	defw 05550h,00000h,08000h,040ffh,048ffh,0503fh,0180fh,05603h,00400h,05580h,00120h,05542h,00060h,05550h,00010h	; 7db8

; ----------------------------------------------------------------------
; DATOS plano_36: El 6 del piso 6
;   0x7dd6..0x7df8  (34 bytes)
DATA_plano_36:
	defb 003h,09eh,0f1h,037h	; 7dd6
	defw 00000h,00000h,00d7fh,00d0fh,00d83h,00110h,00110h,04118h,06110h,04118h,06010h,04600h,06418h,04410h,04410h	; 7dda

; ----------------------------------------------------------------------
; DATOS plano_37: El 7 del piso 6
;   0x7df8..0x7e1a  (34 bytes)
DATA_plano_37:
	defb 08ah,09eh,095h,094h	; 7df8
	defw 04410h,04410h,00420h,0041ch,01700h,00700h,00570h,08080h,0005ch,01020h,0201ch,01420h,01800h,01500h,01555h	; 7dfc

; ----------------------------------------------------------------------
; DATOS plano_38: El 0 del piso 7
;   0x7e1a..0x7e3c  (34 bytes)
DATA_plano_38:
	defb 084h,09bh,086h,03ah	; 7e1a
	defw 05550h,05550h,05700h,00700h,00700h,05700h,07010h,07010h,07010h,07010h,00010h,00010h,00010h,02699h,01555h	; 7e1e

; ----------------------------------------------------------------------
; DATOS plano_39: El 1 del piso 7
;   0x7e3c..0x7e5e  (34 bytes)
DATA_plano_39:
	defb 008h,09eh,095h,078h	; 7e3c
	defw 00000h,00000h,00555h,08580h,00700h,0861ch,00010h,00700h,0801ch,00010h,00700h,08410h,00010h,07010h,05550h	; 7e40

; ----------------------------------------------------------------------
; DATOS plano_3a: El 2 del piso 7
;   0x7e5e..0x7e80  (34 bytes)
DATA_plano_3a:
	defb 081h,09eh,091h,054h	; 7e5e
	defw 05550h,05550h,08003h,04150h,04110h,08003h,04150h,04140h,04103h,08000h,04410h,04410h,08003h,05010h,05550h	; 7e62

; ----------------------------------------------------------------------
; DATOS plano_3b: El 3 del piso 7
;   0x7e80..0x7ea2  (34 bytes)
DATA_plano_3b:
	defb 00ah,098h,0fch,03bh	; 7e80
	defw 05550h,05550h,05500h,05400h,05000h,05040h,05040h,04040h,04050h,043d0h,003d0h,003d8h,003d5h,00000h,00000h	; 7e84

; ----------------------------------------------------------------------
; DATOS plano_3c: El 4 del piso 7
;   0x7ea2..0x7ec4  (34 bytes)
DATA_plano_3c:
	defb 008h,098h,0f5h,082h	; 7ea2
	defw 0ff40h,0ff40h,06040h,04060h,06040h,04060h,05000h,05800h,05000h,04100h,08100h,00100h,08100h,0fd50h,0fd50h	; 7ea6

; ----------------------------------------------------------------------
; DATOS plano_3d: El 5 del piso 7
;   0x7ec4..0x7ee6  (34 bytes)
DATA_plano_3d:
	defb 092h,098h,0b2h,084h	; 7ec4
	defw 05550h,0aa90h,00000h,00000h,00aa0h,01010h,00000h,00100h,02aa0h,00000h,00000h,0aa40h,0ff40h,0ff40h,0ff40h	; 7ec8

; ----------------------------------------------------------------------
; DATOS plano_3e: El 6 del piso 7
;   0x7ee6..0x7f08  (34 bytes)
DATA_plano_3e:
	defb 001h,09eh,095h,072h	; 7ee6
	defw 01111h,01111h,05155h,00ff0h,01550h,00552h,00040h,00020h,01002h,01400h,00488h,005ffh,00555h,00000h,00000h	; 7eea

; ----------------------------------------------------------------------
; DATOS plano_3f: El 7 del piso 7
;   0x7f08..0x7f2a  (34 bytes)
DATA_plano_3f:
	defb 08bh,09eh,096h,023h	; 7f08
	defw 01555h,00dddh,04011h,04400h,04440h,0444bh,044b0h,04b00h,04000h,00000h,02c00h,012c0h,0112ch,01112h,01111h	; 7f0c

; ----------------------------------------------------------------------
; DATOS plano_40: El 0 del piso 8
;   0x7f2a..0x7f4c  (34 bytes)
DATA_plano_40:
	defb 08ch,09eh,0e6h,069h	; 7f2a
	defw 01555h,00540h,00500h,00423h,040a3h,050a3h,040a3h,00800h,000e3h,004e3h,008e3h,008e3h,008e3h,00800h,00555h	; 7f2e

; ----------------------------------------------------------------------
; DATOS plano_41: El 1 del piso 8
;   0x7f4c..0x7f6e  (34 bytes)
DATA_plano_41:
	defb 001h,09eh,095h,028h	; 7f4c
	defw 00555h,001d4h,00007h,00470h,00727h,00004h,001c2h,01c1ch,00200h,00770h,00020h,01c04h,00070h,00000h,00000h	; 7f50

; ----------------------------------------------------------------------
; DATOS plano_42: El 2 del piso 8
;   0x7f6e..0x7f90  (34 bytes)
DATA_plano_42:
	defb 007h,099h,07ah,029h	; 7f6e
	defw 00000h,00000h,00150h,00120h,00180h,00100h,00180h,00000h,00000h,00000h,0400fh,0f00fh,0f80fh,00000h,00000h	; 7f72

; ----------------------------------------------------------------------
; DATOS plano_43: El 3 del piso 8
;   0x7f90..0x7fb2  (34 bytes)
DATA_plano_43:
	defb 081h,098h,096h,097h	; 7f90
	defw 00000h,00000h,0500fh,0810fh,08005h,08005h,0810fh,0000fh,0810fh,08005h,08005h,08005h,0510fh,00000h,00000h	; 7f94

; ----------------------------------------------------------------------
; DATOS plano_44: El 4 del piso 8
;   0x7fb2..0x7fd4  (34 bytes)
DATA_plano_44:
	defb 000h,09eh,0f4h,029h	; 7fb2
	defw 05550h,07fd0h,00000h,00000h,00000h,00000h,00000h,00000h,00002h,00002h,00008h,0d002h,0d020h,0d400h,0d400h	; 7fb6

; ----------------------------------------------------------------------
; DATOS plano_45: El 5 del piso 8
;   0x7fd4..0x7ff6  (34 bytes)
DATA_plano_45:
	defb 000h,09eh,0f5h,07ah	; 7fd4
	defw 01400h,03400h,03400h,03500h,02d00h,00d40h,08b50h,000d0h,02200h,08000h,00800h,05080h,05500h,05550h,05550h	; 7fd8

; ----------------------------------------------------------------------
; DATOS plano_46: El 6 del piso 8
;   0x7ff6..0x8018  (34 bytes)
DATA_plano_46:
	defb 004h,09eh,0f5h,025h	; 7ff6
	defw 00000h,00000h,04055h,05b40h,05344h,05b46h,05344h,05364h,04044h,06000h,06058h,04370h,00370h,00040h,00040h	; 7ffa

; ----------------------------------------------------------------------
; DATOS plano_47: El 7 del piso 8
;   0x8018..0x803a  (34 bytes)
DATA_plano_47:
	defb 08bh,09eh,0e6h,03dh	; 8018
	defw 00040h,00040h,04171h,00101h,011d2h,0211ch,01d00h,0101ch,02712h,0001ch,04800h,04710h,04892h,00051h,01555h	; 801c

; ----------------------------------------------------------------------
; DATOS plano_48: El 0 del piso 9
;   0x803a..0x805c  (34 bytes)
DATA_plano_48:
	defb 092h,09eh,0a5h,041h	; 803a
	defw 01555h,01400h,00000h,04000h,00a80h,02a80h,00003h,00003h,00003h,00003h,02a80h,02aa0h,00003h,00003h,0aaa0h	; 803e

; ----------------------------------------------------------------------
; DATOS plano_49: El 1 del piso 9
;   0x805c..0x807e  (34 bytes)
DATA_plano_49:
	defb 002h,098h,091h,05bh	; 805c
	defw 00000h,00000h,00002h,00020h,01008h,01580h,00000h,00002h,00000h,00441h,0f47dh,0f43dh,00441h,00000h,00000h	; 8060

; ----------------------------------------------------------------------
; DATOS plano_4a: El 2 del piso 9
;   0x807e..0x80a0  (34 bytes)
DATA_plano_4a:
	defb 006h,098h,0c6h,062h	; 807e
	defw 00015h,00018h,00c50h,00f40h,00f80h,00f00h,00000h,00000h,00000h,0f010h,0f018h,0f010h,0f610h,0f518h,0f550h	; 8082

; ----------------------------------------------------------------------
; DATOS plano_4b: El 3 del piso 9
;   0x80a0..0x80c2  (34 bytes)
DATA_plano_4b:
	defb 000h,09eh,0a1h,052h	; 80a0
	defw 05550h,05550h,00000h,00000h,00000h,00000h,01ddch,00000h,00778h,00000h,00220h,08008h,00202h,05550h,05550h	; 80a4

; ----------------------------------------------------------------------
; DATOS plano_4c: El 4 del piso 9
;   0x80c2..0x80e4  (34 bytes)
DATA_plano_4c:
	defb 009h,098h,000h,000h	; 80c2
	defw 00000h,00000h,0000fh,0000fh,00000h,0000fh,0000fh,0000fh,00000h,0000fh,0400fh,0400fh,06000h,0fc0fh,0fc0fh	; 80c6

; ----------------------------------------------------------------------
; DATOS plano_4d: El 5 del piso 9
;   0x80e4..0x8106  (34 bytes)
DATA_plano_4d:
	defb 005h,098h,0a7h,027h	; 80e4
	defw 0fc0fh,0fc0fh,00055h,01560h,01602h,01080h,01800h,01020h,01200h,01400h,00500h,00400h,04000h,05000h,0ffffh	; 80e8

; ----------------------------------------------------------------------
; DATOS plano_4e: El 6 del piso 9
;   0x8106..0x8128  (34 bytes)
DATA_plano_4e:
	defb 008h,098h,0b5h,064h	; 8106
	defw 0ffffh,0ffffh,04000h,04550h,04400h,06480h,08010h,00010h,00010h,09000h,01000h,00100h,00100h,00000h,05550h	; 810a

; ----------------------------------------------------------------------
; DATOS plano_4f: El 7 del piso 9
;   0x8128..0x814a  (34 bytes)
DATA_plano_4f:
	defb 08ah,09eh,096h,06bh	; 8128
	defw 00000h,00000h,00540h,04050h,05060h,08050h,08060h,05450h,04060h,04050h,04070h,00470h,007f0h,007f1h,00555h	; 812c

; ----------------------------------------------------------------------
; DATOS plano_50: Repetido, grupo 0
;   0x814a..0x816c  (34 bytes)
DATA_plano_50:
	defb 09ch,09dh,000h,09ch	; 814a
	defw 00000h,00000h,00155h,001a9h,001f9h,001e9h,001a9h,001e9h,001f9h,001fdh,001f9h,001a9h,00155h,00000h,00000h	; 814e

; ----------------------------------------------------------------------
; DATOS plano_51: Repetido, grupo 0
;   0x816c..0x818e  (34 bytes)
DATA_plano_51:
	defb 098h,096h,000h,09ch	; 816c
	defw 00000h,00000h,000afh,000afh,00000h,00000h,000abh,000abh,000abh,00000h,00000h,000afh,000afh,00000h,00000h	; 8170

; ----------------------------------------------------------------------
; DATOS plano_52: Repetido, grupo 0
;   0x818e..0x81b0  (34 bytes)
DATA_plano_52:
	defb 098h,09ch,000h,09ch	; 818e
	defw 00000h,00000h,00055h,00069h,00069h,00055h,0007dh,0007dh,0007dh,00055h,00069h,00069h,00055h,00000h,00000h	; 8192

; ----------------------------------------------------------------------
; DATOS plano_53: Repetido, grupo 0
;   0x81b0..0x81d2  (34 bytes)
DATA_plano_53:
	defb 099h,096h,000h,09ch	; 81b0
	defw 00000h,00000h,00055h,0007fh,000a8h,000a8h,000a8h,000a8h,0007fh,0007fh,0001fh,00007h,00001h,00000h,00000h	; 81b4

; ----------------------------------------------------------------------
; DATOS plano_54: Repetido, grupo 0
;   0x81d2..0x81f4  (34 bytes)
DATA_plano_54:
	defb 099h,09dh,000h,06ah	; 81d2
	defw 00000h,00000h,00002h,0400ah,0d02ah,0f42ah,0f42ah,0f42ah,0f42ah,0f42ah,0d02ah,0400ah,00002h,00000h,00000h	; 81d6

; ----------------------------------------------------------------------
; DATOS plano_55: Repetido, grupo 0
;   0x81f4..0x8216  (34 bytes)
DATA_plano_55:
	defb 086h,09eh,000h,000h	; 81f4
	defw 00000h,00000h,00015h,01015h,0172ah,00000h,015c0h,00000h,015c2h,00009h,05705h,05025h,04015h,00000h,00000h	; 81f8

; ----------------------------------------------------------------------
; DATOS plano_56: Repetido, grupo 0. No sale en ninguna sala
;   0x8216..0x8238  (34 bytes)
DATA_plano_56:
	defb 08eh,09eh,000h,000h	; 8216
	defw 00000h,00000h,04000h,05000h,05415h,08518h,08138h,06030h,08138h,08518h,05415h,05000h,04000h,00000h,00000h	; 821a

; ----------------------------------------------------------------------
; DATOS plano_57: Repetido, grupo 0
;   0x8238..0x825a  (34 bytes)
DATA_plano_57:
	defb 08bh,09eh,000h,000h	; 8238
	defw 00000h,00000h,02c00h,025c0h,0255ch,02557h,02540h,00000h,05540h,05557h,0555ch,055c0h,05c00h,00000h,00000h	; 823c

; ----------------------------------------------------------------------
; DATOS plano_58: Repetido, grupo 1
;   0x825a..0x827c  (34 bytes)
DATA_plano_58:
	defb 09ch,09dh,000h,04ch	; 825a
	defw 00000h,00000h,00155h,001e9h,04079h,04079h,0507dh,05019h,05419h,05405h,05500h,05500h,05540h,05550h,05550h	; 825e

; ----------------------------------------------------------------------
; DATOS plano_59: Repetido, grupo 1
;   0x827c..0x829e  (34 bytes)
DATA_plano_59:
	defb 099h,096h,000h,03ch	; 827c
	defw 00000h,00000h,00000h,04000h,05000h,05400h,05500h,05540h,0dfd0h,0da90h,0da90h,0da90h,0da90h,0da90h,0dfd0h	; 8280

; ----------------------------------------------------------------------
; DATOS plano_5a: Repetido, grupo 1
;   0x829e..0x82c0  (34 bytes)
DATA_plano_5a:
	defb 098h,09eh,000h,03bh	; 829e
	defw 00000h,00000h,00290h,00290h,00250h,00140h,04100h,05010h,0a4d0h,0a4d0h,0a4d0h,05010h,00000h,04010h,05550h	; 82a2

; ----------------------------------------------------------------------
; DATOS plano_5b: Repetido, grupo 1. No sale en ninguna sala
;   0x82c0..0x82e2  (34 bytes)
DATA_plano_5b:
	defb 09bh,096h,000h,03ch	; 82c0
	defw 00000h,00000h,00000h,04000h,0d155h,0d100h,0d100h,0d010h,0d010h,0dfd0h,0da90h,0da90h,0da90h,0da90h,0dfd0h	; 82c4

; ----------------------------------------------------------------------
; DATOS plano_5c: Repetido, grupo 1
;   0x82e2..0x8304  (34 bytes)
DATA_plano_5c:
	defb 09bh,09eh,000h,000h	; 82e2
	defw 00000h,00000h,00060h,0006ch,0606fh,0606ch,06060h,06000h,06000h,05600h,05600h,05600h,05600h,05550h,05550h	; 82e6

; ----------------------------------------------------------------------
; DATOS plano_5d: Repetido, grupo 1. No sale en ninguna sala
;   0x8304..0x8326  (34 bytes)
DATA_plano_5d:
	defb 08eh,09eh,000h,000h	; 8304
	defw 00000h,00000h,01400h,01400h,01040h,00050h,00000h,00017h,01407h,02007h,01500h,02007h,01517h,00010h,05550h	; 8308

; ----------------------------------------------------------------------
; DATOS plano_5e: Repetido, grupo 1. No sale en ninguna sala
;   0x8326..0x8348  (34 bytes)
DATA_plano_5e:
	defb 000h,09eh,000h,037h	; 8326
	defw 00000h,00000h,00500h,00500h,00410h,000d0h,000d0h,000d0h,000d0h,00403h,01403h,01003h,00003h,04010h,05550h	; 832a

; ----------------------------------------------------------------------
; DATOS plano_5f: Repetido, grupo 1. No sale en ninguna sala
;   0x8348..0x836a  (34 bytes)
DATA_plano_5f:
	defb 096h,09eh,000h,04ch	; 8348
	defw 00000h,00000h,01000h,00100h,00153h,00003h,00103h,00240h,00293h,00003h,00403h,00900h,00a40h,00a90h,05550h	; 834c

; ----------------------------------------------------------------------
; DATOS plano_60: Repetido, grupo 2
;   0x836a..0x838c  (34 bytes)
DATA_plano_60:
	defb 086h,099h,000h,000h	; 836a
	defw 05550h,05550h,05550h,05540h,05500h,05400h,05000h,04000h,00000h,00aa9h,007fdh,007fdh,007fdh,007fdh,007fdh	; 836e

; ----------------------------------------------------------------------
; DATOS plano_61: Repetido, grupo 2
;   0x838c..0x83ae  (34 bytes)
DATA_plano_61:
	defb 088h,098h,000h,000h	; 838c
	defw 05550h,05550h,05550h,06220h,00000h,08880h,04550h,04fd0h,08fd0h,00fd0h,02fd0h,01fd0h,00550h,00000h,00000h	; 8390

; ----------------------------------------------------------------------
; DATOS plano_62: Repetido, grupo 2
;   0x83ae..0x83d0  (34 bytes)
DATA_plano_62:
	defb 099h,09eh,000h,03ch	; 83ae
	defw 05550h,05550h,05400h,05513h,04010h,00690h,01690h,01690h,01690h,01690h,00690h,04290h,05150h,00000h,00003h	; 83b2

; ----------------------------------------------------------------------
; DATOS plano_63: Repetido, grupo 2. No sale en ninguna sala
;   0x83d0..0x83f2  (34 bytes)
DATA_plano_63:
	defb 08eh,09eh,000h,000h	; 83d0
	defw 05550h,05550h,08010h,04510h,04400h,04540h,04135h,08035h,04135h,044d5h,080d5h,044d5h,04515h,00000h,00000h	; 83d4

; ----------------------------------------------------------------------
; DATOS plano_64: Repetido, grupo 2
;   0x83f2..0x8414  (34 bytes)
DATA_plano_64:
	defb 084h,09eh,000h,000h	; 83f2
	defw 05550h,05550h,09990h,00000h,00000h,00000h,00070h,04070h,06000h,05400h,05600h,05540h,05540h,00000h,00000h	; 83f6

; ----------------------------------------------------------------------
; DATOS plano_65: Repetido, grupo 2
;   0x8414..0x8436  (34 bytes)
DATA_plano_65:
	defb 08eh,09eh,000h,000h	; 8414
	defw 05550h,08010h,05400h,0801ch,05410h,0801ch,04000h,0001ch,01410h,0201ch,01500h,00010h,0155dh,00000h,00000h	; 8418

; ----------------------------------------------------------------------
; DATOS plano_66: Repetido, grupo 2
;   0x8436..0x8458  (34 bytes)
DATA_plano_66:
	defb 08eh,09eh,000h,000h	; 8436
	defw 05550h,05550h,05550h,08000h,05570h,055c0h,08000h,05700h,055c0h,08000h,05700h,08000h,05c00h,00000h,00000h	; 843a

; ----------------------------------------------------------------------
; DATOS plano_67: Repetido, grupo 2
;   0x8458..0x847a  (34 bytes)
DATA_plano_67:
	defb 08eh,09eh,000h,000h	; 8458
	defw 05550h,05550h,05550h,00550h,00040h,01007h,01507h,01540h,01550h,00557h,04157h,08000h,05557h,00000h,00000h	; 845c

; ----------------------------------------------------------------------
; DATOS plano_68: Repetido, grupo 3
;   0x847a..0x849c  (34 bytes)
DATA_plano_68:
	defb 099h,09eh,000h,03bh	; 847a
	defw 05550h,05550h,04000h,05010h,04000h,0041ch,01900h,02a70h,01900h,0041ch,04000h,05010h,04000h,05550h,05550h	; 847e

; ----------------------------------------------------------------------
; DATOS plano_69: Repetido, grupo 3
;   0x849c..0x84be  (34 bytes)
DATA_plano_69:
	defb 099h,09eh,000h,05ch	; 849c
	defw 05550h,05550h,00000h,01410h,01010h,01110h,00110h,04110h,05503h,0a903h,0a903h,0a900h,0a900h,0a950h,05550h	; 84a0

; ----------------------------------------------------------------------
; DATOS plano_6a: Repetido, grupo 3
;   0x84be..0x84e0  (34 bytes)
DATA_plano_6a:
	defb 08eh,09eh,000h,000h	; 84be
	defw 05550h,05550h,05550h,08000h,05570h,05570h,08000h,055c0h,055c0h,08000h,05570h,05570h,08000h,05550h,05550h	; 84c2

; ----------------------------------------------------------------------
; DATOS plano_6b: Repetido, grupo 3
;   0x84e0..0x8502  (34 bytes)
DATA_plano_6b:
	defb 098h,09eh,000h,09ah	; 84e0
	defw 05550h,05550h,04000h,00000h,05000h,05fffh,00000h,00aaah,00aaah,00aaah,00000h,005c0h,04000h,05c50h,05550h	; 84e4

; ----------------------------------------------------------------------
; DATOS plano_6c: Repetido, grupo 3
;   0x8502..0x8524  (34 bytes)
DATA_plano_6c:
	defb 080h,09eh,000h,000h	; 8502
	defw 05550h,05550h,08000h,04000h,04000h,04470h,04470h,08000h,0411ch,0411ch,04000h,04000h,08000h,05550h,05550h	; 8506

; ----------------------------------------------------------------------
; DATOS plano_6d: Repetido, grupo 3
;   0x8524..0x8546  (34 bytes)
DATA_plano_6d:
	defb 08eh,09eh,000h,000h	; 8524
	defw 05550h,05550h,08000h,05c10h,08001h,05c51h,08001h,05c51h,08001h,05700h,08000h,055c0h,08000h,05550h,05550h	; 8528

; ----------------------------------------------------------------------
; DATOS plano_6e: Repetido, grupo 3
;   0x8546..0x8568  (34 bytes)
DATA_plano_6e:
	defb 08ch,09eh,000h,000h	; 8546
	defw 05550h,05410h,05010h,04100h,04140h,06050h,06010h,06010h,05810h,05803h,05803h,05603h,05603h,05610h,05550h	; 854a

; ----------------------------------------------------------------------
; DATOS plano_6f: Repetido, grupo 3
;   0x8568..0x858a  (34 bytes)
DATA_plano_6f:
	defb 000h,09eh,000h,04ch	; 8568
	defw 05550h,04050h,00050h,01050h,01440h,00447h,04407h,04540h,04550h,00557h,01400h,00005h,04040h,05550h,05550h	; 856c

; ----------------------------------------------------------------------
; DATOS bloque_16
;   0x858a..0x85ca  (64 bytes)
DATA_bloque_16:
	defb 0e0h,0e0h,0d0h,038h,09ch,08eh,086h,081h	; 858a  ...8....
	defb 007h,007h,00bh,01ch,039h,071h,0e1h,0c1h	; 8592  ....9q..
	defb 083h,087h,08eh,09ch,0b8h,0d0h,0e0h,0e0h	; 859a  ........
	defb 081h,061h,0f1h,039h,01dh,00bh,007h,007h	; 85a2  .a.9....
	defb 078h,071h,071h,081h,081h,081h,081h,081h	; 85aa  xqq.....
	defb 078h,071h,071h,081h,081h,081h,081h,081h	; 85b2  xqq.....
	defb 081h,081h,081h,081h,081h,0f1h,071h,078h	; 85ba  ......qx
	defb 081h,081h,081h,081h,081h,0f1h,071h,078h	; 85c2  ......qx

; ----------------------------------------------------------------------
; DATOS bloque_18
;   0x85ca..0x860a  (64 bytes)
DATA_bloque_18:
	defb 007h,007h,007h,0dbh,0dbh,0ddh,0eeh,0f1h	; 85ca  ........
	defb 0ffh,00fh,00fh,06bh,06bh,05bh,0a7h,013h	; 85d2  ...kk[..
	defb 0e8h,0e5h,0e2h,0f4h,0ffh,007h,007h,007h	; 85da  ........
	defb 003h,037h,00fh,07fh,0ffh,0ffh,00fh,00fh	; 85e2  .7......
	defb 0feh,09dh,054h,078h,078h,078h,078h,07dh	; 85ea  ..Txxxx}
	defb 0f1h,0b9h,075h,078h,078h,078h,07dh,07dh	; 85f2  ..uxxx}}
	defb 07dh,07dh,07dh,07dh,07dh,0feh,09dh,054h	; 85fa  }}}}}..T
	defb 07dh,07dh,07dh,07dh,071h,0f1h,0b9h,075h	; 8602  }}}}q..u

; ----------------------------------------------------------------------
; DATOS bloque_18_segundo
;   0x860a..0x864a  (64 bytes)
DATA_bloque_18_segundo:
	defb 007h,007h,007h,0dbh,0dbh,0eah,0e6h,0c9h	; 860a  ........
	defb 0ffh,00fh,00fh,06bh,06bh,0dbh,0d7h,01fh	; 8612  ...kk...
	defb 0c4h,0c0h,0e2h,0fch,0ffh,007h,007h,007h	; 861a  ........
	defb 0a7h,007h,037h,00fh,0ffh,0ffh,00fh,00fh	; 8622  ..7.....
	defb 0feh,09dh,054h,078h,078h,078h,07dh,07dh	; 862a  ..Txxx}}
	defb 0f1h,0b9h,075h,078h,078h,078h,078h,07dh	; 8632  ..uxxxx}
	defb 07dh,07dh,07dh,07dh,07dh,0feh,09dh,054h	; 863a  }}}}}..T
	defb 07dh,07dh,07dh,07dh,071h,0f1h,0b9h,075h	; 8642  }}}}q..u

; ----------------------------------------------------------------------
; DATOS bloque_19
;   0x864a..0x868a  (64 bytes)
DATA_bloque_19:
	defb 03fh,060h,043h,047h,046h,046h,047h,047h	; 864a  ?`CGFFGG
	defb 0feh,003h,0c1h,0a1h,0b1h,0f1h,0f1h,0f9h	; 8652  ........
	defb 04fh,040h,060h,03fh,080h,0ffh,03ch,0ffh	; 865a  O@`?..<.
	defb 001h,001h,003h,0feh,001h,0ffh,03ch,0ffh	; 8662  ......<.
	defb 0feh,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h	; 866a  ........
	defb 0feh,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h	; 8672  ........
	defb 0f5h,0f5h,0f5h,0f5h,0e1h,0e1h,04eh,0e1h	; 867a  ......N.
	defb 0f5h,0f5h,0f5h,0feh,0e1h,0e1h,08eh,0e1h	; 8682  ........

; ----------------------------------------------------------------------
; DATOS bloque_19_segundo
;   0x868a..0x86ca  (64 bytes)
DATA_bloque_19_segundo:
	defb 03fh,060h,041h,042h,046h,047h,047h,04fh	; 868a  ?`ABFGGO
	defb 0feh,003h,0e1h,0f1h,0d1h,0d1h,0f1h,0f1h	; 8692  ........
	defb 040h,040h,060h,03fh,080h,0ffh,03ch,0ffh	; 869a  @@`?..<.
	defb 079h,001h,003h,0feh,001h,0ffh,03ch,0ffh	; 86a2  y.....<.
	defb 0feh,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h	; 86aa  ........
	defb 0feh,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h	; 86b2  ........
	defb 0f5h,0f5h,0f5h,0f5h,0e1h,0e1h,08eh,0e1h	; 86ba  ........
	defb 0f5h,0f5h,0f5h,0feh,0e1h,0e1h,04eh,0e1h	; 86c2  ......N.

; ----------------------------------------------------------------------
; DATOS bloque_1a
;   0x86ca..0x870a  (64 bytes)
DATA_bloque_1a:
	defb 07fh,001h,001h,001h,001h,001h,041h,041h	; 86ca  ......AA
	defb 07fh,001h,001h,001h,001h,001h,041h,041h	; 86d2  ......AA
	defb 041h,041h,001h,001h,001h,001h,001h,001h	; 86da  AA......
	defb 041h,041h,001h,001h,001h,001h,001h,001h	; 86e2  AA......
	defb 0f1h,0f7h,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h	; 86ea  ........
	defb 0f1h,0f7h,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h	; 86f2  ........
	defb 0f5h,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h,017h	; 86fa  ........
	defb 0f5h,0f5h,0f5h,0f5h,0f5h,0f5h,0f5h,017h	; 8702  ........

; ----------------------------------------------------------------------
; DATOS bloque_1b
;   0x870a..0x874a  (64 bytes)
DATA_bloque_1b:
	defb 01fh,07fh,0ffh,080h,01fh,01fh,00fh,00fh	; 870a  ........
	defb 0f8h,0feh,0b7h,087h,0b7h,0b7h,087h,0b7h	; 8712  ........
	defb 00fh,00fh,00fh,00fh,00fh,0ffh,0ffh,0ffh	; 871a  ........
	defb 0b7h,087h,0b7h,0b7h,087h,0b7h,0b7h,0b7h	; 8722  ........
	defb 071h,071h,078h,07fh,075h,075h,075h,075h	; 872a  qqx.uuuu
	defb 0f1h,071h,078h,078h,078h,078h,078h,078h	; 8732  .qxxxxxx
	defb 075h,075h,075h,075h,075h,058h,051h,051h	; 873a  uuuuuXQQ
	defb 078h,078h,078h,078h,078h,058h,058h,058h	; 8742  xxxxxXXX

; ----------------------------------------------------------------------
; DATOS bloque_24
;   0x874a..0x876b  (33 bytes)
DATA_bloque_24:
	defb 0ffh,055h,0c0h,05fh,0d4h,05dh,0d7h,05dh	; 874a  .U._.].]
	defb 0ffh,055h,003h,0f9h,02bh,039h,0abh,039h	; 8752  .U..+9.9
	defb 0d7h,05dh,0d7h,05dh,0d7h,05dh,0d7h,05fh	; 875a  .].].]._
	defb 0abh,039h,0abh,039h,0abh,039h,0abh,0f9h	; 8762  .9.9.9..
	defb 0f0h	; 876a

; ----------------------------------------------------------------------
; DATOS bloque_25
;   0x876b..0x878c  (33 bytes)
DATA_bloque_25:
	defb 0ffh,055h,0c0h,040h,0c0h,040h,0c0h,040h	; 876b  .U.@.@.@
	defb 0ffh,055h,003h,001h,003h,001h,003h,001h	; 8773  .U......
	defb 0c0h,040h,0c0h,040h,0c0h,040h,0c0h,040h	; 877b  .@.@.@.@
	defb 003h,001h,003h,001h,003h,001h,003h,001h	; 8783  ........
	defb 0f0h	; 878b

; ----------------------------------------------------------------------
; DATOS bloque_20: Tambien bloque_22
;   0x878c..0x87cc  (64 bytes)
DATA_bloque_20:
	defb 0ffh,092h,0dbh,0ffh,000h,0ffh,07fh,03fh	; 878c  .......?
	defb 0ffh,049h,06dh,0ffh,000h,0ffh,0feh,0fch	; 8794  .Im.....
	defb 01fh,00fh,0f0h,0e0h,0c0h,080h,000h,000h	; 879c  ........
	defb 0f8h,0f0h,00fh,007h,003h,001h,000h,000h	; 87a4  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f5h,0f5h,0f5h	; 87ac  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f7h,0f7h,0f7h	; 87b4  ........
	defb 0f5h,0f5h,054h,054h,054h,054h,054h,0f1h	; 87bc  ..TTTTT.
	defb 0f7h,0f7h,074h,074h,074h,074h,074h,0f1h	; 87c4  ..ttttt.

; ----------------------------------------------------------------------
; DATOS bloque_14: Tambien bloque_15, bloque_17, bloque_1f, bloque_21,
;   bloque_23, bloque_2a, bloque_2b, bloque_2c
;   0x87cc..0x880c  (64 bytes)
DATA_bloque_14:
	defb 0ffh,0ffh,000h,07eh,05ah,07eh,05ah,07eh	; 87cc  ...~Z~Z~
	defb 0ffh,0ffh,000h,0ffh,0feh,0feh,000h,07eh	; 87d4  .......~
	defb 05ah,07eh,000h,0ffh,0feh,0feh,0feh,000h	; 87dc  Z~......
	defb 05ah,07eh,07eh,07eh,07eh,05ah,07eh,000h	; 87e4  Z~~~~Z~.
	defb 0f1h,0e1h,0e1h,0f1h,0e1h,0e1h,0e1h,0e1h	; 87ec  ........
	defb 0f1h,0efh,0e1h,0f1h,0efh,0efh,0e1h,0f1h	; 87f4  ........
	defb 0e1h,0e1h,0e1h,0feh,0efh,0efh,0efh,0e1h	; 87fc  ........
	defb 0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h	; 8804  ........

; ----------------------------------------------------------------------
; DATOS bloque_26
;   0x880c..0x884c  (64 bytes)
DATA_bloque_26:
	defb 0bbh,0bbh,083h,083h,083h,083h,0bbh,0bbh	; 880c  ........
	defb 0bbh,0bbh,083h,083h,083h,083h,0bbh,0bbh	; 8814  ........
	defb 0bbh,0bbh,083h,083h,083h,083h,0bbh,0bbh	; 881c  ........
	defb 0bbh,0bbh,083h,083h,083h,083h,0bbh,0bbh	; 8824  ........
	defb 0e5h,0e5h,0e5h,0e5h,0e5h,0e5h,0e5h,0e5h	; 882c  ........
	defb 0e5h,0e5h,0e5h,0e5h,0e5h,0e5h,0e5h,0e5h	; 8834  ........
	defb 0e5h,0e5h,0e5h,0e5h,0e5h,0e5h,0e5h,0e5h	; 883c  ........
	defb 0e5h,0e5h,0e5h,0e5h,0e5h,0e5h,0e5h,0e5h	; 8844  ........

; ----------------------------------------------------------------------
; DATOS bloque_1d: Tambien bloque_27
;   0x884c..0x888c  (64 bytes)
DATA_bloque_1d:
	defb 083h,083h,083h,083h,083h,07ch,083h,0ffh	; 884c  .....|..
	defb 083h,083h,083h,083h,083h,07ch,083h,0ffh	; 8854  .....|..
	defb 083h,083h,083h,083h,083h,07ch,083h,0ffh	; 885c  .....|..
	defb 083h,083h,083h,083h,083h,07ch,083h,0ffh	; 8864  .....|..
	defb 067h,067h,067h,067h,067h,0f6h,061h,067h	; 886c  ggggg.ag
	defb 067h,067h,067h,067h,067h,0f6h,061h,067h	; 8874  ggggg.ag
	defb 067h,067h,067h,067h,067h,0f6h,061h,067h	; 887c  ggggg.ag
	defb 067h,067h,067h,067h,067h,0f6h,061h,067h	; 8884  ggggg.ag

; ----------------------------------------------------------------------
; DATOS bloque_29
;   0x888c..0x88cc  (64 bytes)
DATA_bloque_29:
	defb 0f7h,0f7h,0f7h,000h,0fdh,0fdh,0fdh,0fdh	; 888c  ........
	defb 0dfh,0dfh,0dfh,000h,0feh,0feh,0feh,0feh	; 8894  ........
	defb 000h,0ffh,0feh,0feh,0feh,0feh,0feh,000h	; 889c  ........
	defb 000h,07fh,07fh,07fh,07fh,07fh,07fh,000h	; 88a4  ........
	defb 0f1h,0e1h,0e1h,0e1h,0f1h,0e1h,0e1h,0e1h	; 88ac  ........
	defb 0f1h,0e1h,0e1h,0e1h,0f1h,0e1h,0e1h,0e1h	; 88b4  ........
	defb 0e1h,0f1h,0efh,0efh,0efh,0efh,0efh,0e1h	; 88bc  ........
	defb 0e1h,0f1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h	; 88c4  ........

; ----------------------------------------------------------------------
; DATOS bloque_1c: Tambien bloque_28
;   0x88cc..0x88ed  (33 bytes)
DATA_bloque_1c:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 88cc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 88d4  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 88dc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 88e4  ........
	defb 070h	; 88ec

; ----------------------------------------------------------------------
; DATOS bloque_2e
;   0x88ed..0x892d  (64 bytes)
DATA_bloque_2e:
	defb 000h,00fh,01fh,03fh,07fh,0f0h,0f0h,0f0h	; 88ed  ...?....
	defb 000h,0f0h,0f8h,0fch,0feh,00fh,00fh,00fh	; 88f5  ........
	defb 0f0h,0f0h,0f0h,0f0h,0ffh,07fh,03fh,01fh	; 88fd  ......?.
	defb 00fh,00fh,00fh,00fh,0ffh,0feh,0fch,0f8h	; 8905  ........
	defb 0d1h,0f1h,0d1h,0d1h,0d1h,0dfh,0d6h,0d6h	; 890d  ........
	defb 0d1h,0f1h,0d1h,0d1h,0d1h,0dfh,0d6h,0d6h	; 8915  ........
	defb 0d6h,0d6h,0d6h,0d1h,0d1h,0d1h,0d1h,061h	; 891d  .......a
	defb 0d6h,0d6h,0d6h,0d1h,0d1h,0d1h,0d1h,061h	; 8925  .......a

; ----------------------------------------------------------------------
; DATOS bloque_2d
;   0x892d..0x896d  (64 bytes)
DATA_bloque_2d:
	defb 000h,03fh,07fh,0f8h,0ffh,0f8h,0ffh,0f8h	; 892d  .?......
	defb 000h,0fch,0feh,0e0h,0ffh,0e0h,0ffh,0e0h	; 8935  ........
	defb 0ffh,0f8h,0ffh,0f8h,0ffh,0f8h,07fh,03fh	; 893d  .......?
	defb 0ffh,0e0h,0ffh,0e0h,0ffh,0e0h,0feh,0fch	; 8945  ........
	defb 0f1h,0f1h,0f1h,045h,0f1h,045h,0f1h,045h	; 894d  ...E.E.E
	defb 0f1h,0f1h,0f1h,057h,0f1h,057h,0f1h,057h	; 8955  ...W.W.W
	defb 0f1h,045h,0f1h,045h,0f1h,045h,0e1h,0e1h	; 895d  .E.E.E..
	defb 0f1h,057h,0f1h,057h,0f1h,057h,0f1h,0f1h	; 8965  .W.W.W..

; ----------------------------------------------------------------------
; DATOS cosa_1_dibujo
;   0x896d..0x89ad  (64 bytes)
DATA_cosa_1_dibujo:
	defb 000h,07fh,07fh,000h,03fh,03fh,000h,007h	; 896d  ....??..
	defb 000h,0feh,0feh,000h,0fch,0fch,000h,0e0h	; 8975  ........
	defb 007h,007h,03fh,03fh,000h,07fh,07fh,000h	; 897d  ..??....
	defb 0e0h,0e0h,0fch,0fch,000h,0feh,0feh,000h	; 8985  ........
	defb 0d1h,0f1h,0d1h,0d1h,0f1h,0d1h,0a1h,0a1h	; 898d  ........
	defb 0d1h,0f1h,0d1h,0d1h,0f1h,0d1h,0b1h,0b1h	; 8995  ........
	defb 0a1h,0a1h,0f1h,0d1h,0d1h,0f1h,0d1h,0d1h	; 899d  ........
	defb 0b1h,0b1h,0f1h,0d1h,0d1h,0f1h,0d1h,0d1h	; 89a5  ........

; ----------------------------------------------------------------------
; DATOS cosa_2_dibujo
;   0x89ad..0x89ed  (64 bytes)
DATA_cosa_2_dibujo:
	defb 07fh,080h,03fh,03fh,037h,02bh,01ah,03dh	; 89ad  ..??7+.=
	defb 0feh,001h,0fch,0bch,058h,054h,0ech,0fch	; 89b5  ....XT..
	defb 03fh,07fh,000h,0ffh,0c4h,0c4h,0c4h,07fh	; 89bd  ?.......
	defb 0fch,0feh,001h,0ffh,0c3h,0c3h,0c3h,0feh	; 89c5  ........
	defb 071h,07fh,01fh,04fh,04fh,04fh,04fh,04fh	; 89cd  q..OOOOO
	defb 071h,07fh,01fh,04fh,04fh,04fh,04fh,04fh	; 89d5  q..OOOOO
	defb 04fh,0f1h,071h,071h,078h,078h,071h,071h	; 89dd  O.qqxxqq
	defb 04fh,0f1h,071h,071h,07ah,07ah,071h,071h	; 89e5  O.qqzzqq

; ----------------------------------------------------------------------
; DATOS cosa_3_dibujo
;   0x89ed..0x8a2d  (64 bytes)
DATA_cosa_3_dibujo:
	defb 000h,000h,003h,00fh,01fh,03ch,038h,070h	; 89ed  .....<8p
	defb 000h,000h,0c0h,0f0h,0f8h,03ch,01ch,00eh	; 89f5  .....<..
	defb 070h,07fh,03fh,03bh,03bh,03bh,03bh,01dh	; 89fd  p.?;;;;.
	defb 00eh,0feh,0fch,0bch,0bch,0bch,0bch,0d8h	; 8a05  ........
	defb 031h,031h,0f1h,031h,031h,031h,031h,031h	; 8a0d  11.11111
	defb 031h,031h,0f1h,031h,031h,031h,031h,031h	; 8a15  11.11111
	defb 031h,031h,081h,0a1h,0a1h,0a1h,0a1h,0a1h	; 8a1d  11......
	defb 031h,031h,081h,0a1h,0a1h,0a1h,0a1h,0a1h	; 8a25  11......

; ----------------------------------------------------------------------
; DATOS cosa_8_dibujo
;   0x8a2d..0x8a6d  (64 bytes)
DATA_cosa_8_dibujo:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 8a2d  ........
	defb 000h,000h,000h,000h,000h,000h,01ch,07eh	; 8a35  .......~
	defb 001h,007h,01fh,07fh,07fh,03fh,01ch,000h	; 8a3d  .....?..
	defb 0f0h,0c0h,0c0h,000h,000h,000h,000h,000h	; 8a45  ........
	defb 0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h	; 8a4d  ........
	defb 0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h	; 8a55  ........
	defb 0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h	; 8a5d  ........
	defb 0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h	; 8a65  ........

; ----------------------------------------------------------------------
; DATOS tarjeta_id_izquierda
;   0x8a6d..0x8aad  (64 bytes)
DATA_tarjeta_id_izquierda:
	defb 0ffh,0ffh,0ffh,0ffh,0f0h,0f0h,0fch,0fch	; 8a6d  ........
	defb 0ffh,0ffh,0ffh,0ffh,00fh,00fh,03fh,03fh	; 8a75  ......??
	defb 0fch,0fch,0f0h,0f0h,0ffh,0ffh,0ffh,0ffh	; 8a7d  ........
	defb 03fh,03fh,00fh,00fh,0ffh,0ffh,0ffh,0ffh	; 8a85  ??......
	defb 0f1h,0b1h,0a1h,0d1h,0dfh,0dah,0dfh,0dah	; 8a8d  ........
	defb 0f1h,0b1h,0a1h,0d1h,0dfh,0dah,0dfh,0dah	; 8a95  ........
	defb 0dah,0dah,0dfh,0dah,0d1h,0f1h,0b1h,0a1h	; 8a9d  ........
	defb 0dah,0dah,0dfh,0dah,0d1h,0f1h,0b1h,0a1h	; 8aa5  ........

; ----------------------------------------------------------------------
; DATOS tarjeta_id_derecha
;   0x8aad..0x8aed  (64 bytes)
DATA_tarjeta_id_derecha:
	defb 0ffh,0ffh,0ffh,0ffh,0e1h,0e1h,0e1h,0e1h	; 8aad  ........
	defb 0ffh,0ffh,0ffh,0ffh,01fh,00fh,00fh,007h	; 8ab5  ........
	defb 0e1h,0e1h,0e1h,0ffh,0ffh,0ffh,0ffh,0ffh	; 8abd  ........
	defb 007h,00fh,01fh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8ac5  ........
	defb 0f1h,0b1h,0a1h,0d1h,0dfh,0dah,0dah,0dah	; 8acd  ........
	defb 0f1h,0b1h,0a1h,0d1h,0dfh,0dah,0dah,0dah	; 8ad5  ........
	defb 0dah,0dah,0dah,0d1h,0d1h,0f1h,0b1h,0a1h	; 8add  ........
	defb 0dah,0dah,0dah,0d1h,0d1h,0f1h,0b1h,0a1h	; 8ae5  ........

; ----------------------------------------------------------------------
; DATOS cosa_7_dibujo
;   0x8aed..0x8b2d  (64 bytes)
DATA_cosa_7_dibujo:
	defb 004h,010h,087h,027h,017h,042h,02fh,01fh	; 8aed  ...'.B/.
	defb 080h,028h,0e4h,0e8h,0e2h,0c8h,0f2h,0f9h	; 8af5  .(......
	defb 097h,057h,017h,033h,091h,051h,018h,04fh	; 8afd  .W.3.Q.O
	defb 0f8h,0fdh,0f8h,0f9h,0fah,0f8h,01ah,0f1h	; 8b05  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h	; 8b0d  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h	; 8b15  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h	; 8b1d  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h	; 8b25  ........

; ----------------------------------------------------------------------
; DATOS cosa_5_dibujo
;   0x8b2d..0x8b6d  (64 bytes)
DATA_cosa_5_dibujo:
	defb 000h,007h,00fh,00fh,003h,01fh,03eh,03eh	; 8b2d  ......>>
	defb 000h,0e0h,0f0h,0f0h,0c0h,0f8h,07ch,07ch	; 8b35  ......||
	defb 030h,03eh,03eh,03ch,03dh,03dh,03dh,01fh	; 8b3d  0>><===.
	defb 00ch,07ch,07ch,03ch,0bch,0bch,0bch,0f8h	; 8b45  .||<....
	defb 071h,0f1h,091h,091h,061h,071h,071h,071h	; 8b4d  q...aqqq
	defb 071h,0f1h,091h,091h,061h,071h,071h,071h	; 8b55  q...aqqq
	defb 071h,071h,071h,071h,071h,071h,071h,071h	; 8b5d  qqqqqqqq
	defb 071h,071h,071h,071h,071h,071h,071h,071h	; 8b65  qqqqqqqq

; ----------------------------------------------------------------------
; DATOS cosa_6_dibujo
;   0x8b6d..0x8bad  (64 bytes)
DATA_cosa_6_dibujo:
	defb 000h,007h,00fh,00fh,003h,01fh,03fh,03ch	; 8b6d  ......?<
	defb 000h,0e0h,0f0h,0f0h,0c0h,0f8h,0fch,03ch	; 8b75  .......<
	defb 038h,038h,038h,038h,038h,030h,03fh,01fh	; 8b7d  888880?.
	defb 01ch,01ch,01ch,01ch,01ch,00ch,0fch,0f8h	; 8b85  ........
	defb 091h,0f1h,091h,091h,061h,091h,091h,091h	; 8b8d  ....a...
	defb 091h,0f1h,091h,091h,061h,091h,091h,091h	; 8b95  ....a...
	defb 091h,091h,091h,091h,091h,091h,091h,091h	; 8b9d  ........
	defb 091h,091h,091h,091h,091h,091h,091h,091h	; 8ba5  ........

; ----------------------------------------------------------------------
; DATOS cosa_4_dibujo
;   0x8bad..0x8bed  (64 bytes)
DATA_cosa_4_dibujo:
	defb 000h,007h,00fh,00fh,003h,01fh,03ch,039h	; 8bad  ......<9
	defb 000h,0e0h,0f0h,0f0h,0c0h,0f8h,03ch,09ch	; 8bb5  ......<.
	defb 031h,037h,031h,033h,032h,022h,030h,01fh	; 8bbd  17132"0.
	defb 08ch,0ech,08ch,0cch,04ch,044h,00ch,0f8h	; 8bc5  ....LD..
	defb 031h,0f1h,091h,091h,061h,031h,031h,031h	; 8bcd  1...a111
	defb 031h,0f1h,091h,091h,061h,031h,031h,031h	; 8bd5  1...a111
	defb 031h,031h,031h,031h,031h,031h,031h,031h	; 8bdd  11111111
	defb 031h,031h,031h,031h,031h,031h,031h,031h	; 8be5  11111111

; ----------------------------------------------------------------------
; DATOS chispa_14_0: Tambien chispa_14_1, chispa_15_0, chispa_15_1
;   0x8bed..0x8c0d  (32 bytes)
DATA_chispa_14_0:
	defb 000h,031h,07bh,06bh,0d6h,0c6h,0c6h,0c6h	; 8bed  .1{k....
	defb 0c6h,0c6h,0c6h,0d6h,06bh,07bh,031h,000h	; 8bf5  ....k{1.
	defb 000h,08ch,0deh,05ah,0b7h,033h,033h,033h	; 8bfd  ...Z.333
	defb 033h,033h,033h,0b7h,05ah,0deh,08ch,000h	; 8c05  333.Z...

; ----------------------------------------------------------------------
; DATOS chispa_16_0: Tambien chispa_17_0
;   0x8c0d..0x8c2d  (32 bytes)
DATA_chispa_16_0:
	defb 000h,000h,050h,028h,002h,006h,01eh,073h	; 8c0d  ..P(...s
	defb 083h,004h,020h,040h,020h,042h,001h,002h	; 8c15  .. @ B..
	defb 040h,020h,042h,024h,002h,014h,070h,0f0h	; 8c1d  @ B$..p.
	defb 067h,07ch,0e0h,080h,004h,002h,004h,002h	; 8c25  g|......

; ----------------------------------------------------------------------
; DATOS chispa_16_1: Tambien chispa_17_1
;   0x8c2d..0x8c4d  (32 bytes)
DATA_chispa_16_1:
	defb 000h,000h,020h,040h,022h,046h,00eh,01bh	; 8c2d  .. @"F..
	defb 037h,006h,00ch,000h,020h,010h,020h,010h	; 8c35  7... . .
	defb 020h,040h,022h,041h,002h,031h,060h,0e0h	; 8c3d   @"A.1`.
	defb 0cch,0f8h,0e2h,0c4h,082h,024h,010h,020h	; 8c45  .....$. 

; ----------------------------------------------------------------------
; DATOS chispa_10_0
;   0x8c4d..0x8c6d  (32 bytes)
DATA_chispa_10_0:
	defb 000h,000h,000h,001h,001h,001h,00bh,01bh	; 8c4d  ........
	defb 01fh,03eh,07bh,07eh,077h,03ah,01dh,00fh	; 8c55  .>{~w:..
	defb 080h,080h,0c8h,0c8h,0d8h,0fch,0fch,0fch	; 8c5d  ........
	defb 0beh,0eeh,0feh,0b6h,0deh,0ach,058h,0f0h	; 8c65  ......X.

; ----------------------------------------------------------------------
; DATOS chispa_10_1
;   0x8c6d..0x8c8d  (32 bytes)
DATA_chispa_10_1:
	defb 000h,000h,000h,000h,000h,000h,001h,001h	; 8c6d  ........
	defb 013h,01bh,03fh,07bh,06fh,03dh,03ah,00fh	; 8c75  ..?{o=:.
	defb 000h,000h,000h,000h,080h,080h,090h,0d0h	; 8c7d  ........
	defb 0d8h,0f8h,07ch,0f6h,0feh,05ch,0bch,0f0h	; 8c85  ..|..\..

; ----------------------------------------------------------------------
; DATOS chispa_11_0
;   0x8c8d..0x8cad  (32 bytes)
DATA_chispa_11_0:
	defb 000h,01ah,03dh,00dh,022h,04dh,0ceh,0ech	; 8c8d  ..=."M..
	defb 041h,014h,022h,075h,03bh,031h,005h,000h	; 8c95  A."u;1..
	defb 080h,0d0h,0dah,0dch,0a8h,012h,047h,0efh	; 8c9d  ......G.
	defb 0eeh,094h,030h,038h,089h,090h,038h,030h	; 8ca5  ..08..80

; ----------------------------------------------------------------------
; DATOS chispa_11_1
;   0x8cad..0x8ccd  (32 bytes)
DATA_chispa_11_1:
	defb 000h,008h,019h,003h,045h,0d0h,04ch,016h	; 8cad  ....E.L.
	defb 084h,061h,02bh,060h,00ch,026h,008h,002h	; 8cb5  .a+`.&..
	defb 080h,000h,050h,038h,028h,001h,084h,02ch	; 8cbd  ..P8(..,
	defb 08ch,028h,042h,068h,0a4h,014h,0c0h,060h	; 8cc5  .(Bh...`

; ----------------------------------------------------------------------
; DATOS chispa_13_0: Tambien chispa_13_1
;   0x8ccd..0x8ced  (32 bytes)
DATA_chispa_13_0:
	defb 00fh,02eh,077h,079h,0bfh,0dfh,0deh,0eeh	; 8ccd  ..wy....
	defb 07fh,03dh,0f6h,0cfh,07fh,07fh,036h,00ch	; 8cd5  .=....6.
	defb 090h,07ch,0fah,0e6h,0bdh,07fh,0e7h,0fbh	; 8cdd  .|......
	defb 07bh,0ffh,0efh,075h,0feh,0beh,034h,0f0h	; 8ce5  {..u..4.

; ----------------------------------------------------------------------
; DATOS chispa_1a_0
;   0x8ced..0x8d0d  (32 bytes)
DATA_chispa_1a_0:
	defb 000h,000h,000h,000h,000h,000h,000h,080h	; 8ced  ........
	defb 060h,038h,01eh,02fh,057h,02bh,051h,070h	; 8cf5  `8./W+Qp
	defb 000h,000h,000h,000h,000h,000h,000h,001h	; 8cfd  ........
	defb 006h,01ch,078h,0f4h,0eah,0d4h,08ah,016h	; 8d05  ..x.....

; ----------------------------------------------------------------------
; DATOS chispa_1a_1
;   0x8d0d..0x8d2d  (32 bytes)
DATA_chispa_1a_1:
	defb 010h,018h,00ch,00eh,007h,007h,013h,01bh	; 8d0d  ........
	defb 00dh,00eh,017h,037h,02bh,053h,071h,051h	; 8d15  ...7+SqQ
	defb 008h,018h,030h,070h,0e0h,0e0h,0c8h,0d8h	; 8d1d  ..0p....
	defb 0b0h,070h,0e8h,0ech,0d4h,0cah,08eh,08ah	; 8d25  .p......

; ----------------------------------------------------------------------
; DATOS bloque_04: Tambien bloque_05
;   0x8d2d..0x8d4e  (33 bytes)
DATA_bloque_04:
	defb 083h,0a6h,0b7h,0b4h,0b7h,0b7h,0b4h,0b7h	; 8d2d  ........
	defb 0c1h,065h,0edh,02dh,0adh,0edh,02dh,0adh	; 8d35  .e.-..-.
	defb 0b7h,0b7h,0b7h,0b4h,0b7h,0b7h,0a6h,083h	; 8d3d  ........
	defb 0adh,0adh,0edh,02dh,0adh,0edh,065h,0c1h	; 8d45  ...-..e.
	defb 070h	; 8d4d

; ----------------------------------------------------------------------
; DATOS bloque_06: Tambien bloque_07
;   0x8d4e..0x8d6f  (33 bytes)
DATA_bloque_06:
	defb 0efh,028h,0eah,02fh,0eah,02ah,0eah,02fh	; 8d4e  .(./.*./
	defb 0f7h,014h,097h,0d4h,097h,094h,097h,0f4h	; 8d56  ........
	defb 0e8h,02ah,0eah,02ah,0efh,02ah,0eah,02fh	; 8d5e  .*.*.*./
	defb 017h,094h,097h,094h,0d7h,094h,097h,0f4h	; 8d66  ........
	defb 030h	; 8d6e

; ----------------------------------------------------------------------
; DATOS bloque_00
;   0x8d6f..0x8daf  (64 bytes)
DATA_bloque_00:
	defb 02ah,02ah,02ah,02ah,02ah,0e0h,07fh,000h	; 8d6f  *****...
	defb 0aah,0aah,0aah,0aah,0aah,007h,0feh,000h	; 8d77  ........
	defb 07fh,0ffh,0e4h,0c0h,0e4h,07fh,03fh,01fh	; 8d7f  ......?.
	defb 0feh,0ffh,067h,003h,067h,0feh,0fch,0f8h	; 8d87  ..g.g...
	defb 0f1h,081h,081h,081h,081h,071h,071h,081h	; 8d8f  .....qq.
	defb 0f1h,081h,081h,081h,081h,071h,071h,081h	; 8d97  .....qq.
	defb 081h,081h,087h,081h,087h,081h,061h,061h	; 8d9f  ......aa
	defb 081h,081h,087h,081h,087h,081h,081h,061h	; 8da7  .......a

; ----------------------------------------------------------------------
; DATOS bloque_01
;   0x8daf..0x8def  (64 bytes)
DATA_bloque_01:
	defb 0ffh,000h,07fh,07fh,03fh,01fh,000h,0ffh	; 8daf  ....?...
	defb 0ffh,000h,0feh,0feh,0fch,0f8h,000h,0ffh	; 8db7  ........
	defb 048h,06fh,06dh,06ah,06dh,06ah,06dh,0ffh	; 8dbf  Homjmjm.
	defb 012h,0dah,05ah,0dah,05ah,0dah,05ah,0ffh	; 8dc7  ..Z.Z.Z.
	defb 0f1h,0f1h,021h,021h,0e1h,0e1h,0f1h,0b1h	; 8dcf  ..!!....
	defb 0f1h,0f1h,031h,031h,0e1h,0e1h,0f1h,0b1h	; 8dd7  ..11....
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0b1h	; 8ddf  ........
	defb 0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0f1h,0b1h	; 8de7  ........

; ----------------------------------------------------------------------
; DATOS bloque_03
;   0x8def..0x8e2f  (64 bytes)
DATA_bloque_03:
	defb 0ffh,0ffh,0c0h,0f6h,0edh,0dbh,0f6h,0edh	; 8def  ........
	defb 0ffh,0ffh,003h,0d3h,0b3h,063h,0d3h,0b3h	; 8df7  .....c..
	defb 0dbh,0f6h,0edh,0ffh,01fh,07fh,03fh,0ffh	; 8dff  ......?.
	defb 063h,0d3h,0b3h,0ffh,0f8h,0feh,0fch,0ffh	; 8e07  c.......
	defb 0f1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h	; 8e0f  ........
	defb 0f1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h,0e1h	; 8e17  ........
	defb 0e1h,0e1h,0e1h,0e1h,041h,0e1h,041h,0e1h	; 8e1f  ....A.A.
	defb 0e1h,0e1h,0e1h,0e1h,051h,0e1h,051h,0e1h	; 8e27  ....Q.Q.

; ----------------------------------------------------------------------
; DATOS bloque_02
;   0x8e2f..0x8e6f  (64 bytes)
DATA_bloque_02:
	defb 0fbh,0fbh,0f8h,0fbh,0fbh,003h,0f8h,0fbh	; 8e2f  ........
	defb 0b7h,0b7h,007h,0efh,0efh,0efh,003h,0fbh	; 8e37  ........
	defb 000h,00fh,0c0h,03fh,07fh,0ffh,07fh,03fh	; 8e3f  ...?...?
	defb 000h,00fh,003h,0fch,0feh,0ffh,0feh,0fch	; 8e47  ........
	defb 0f1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h	; 8e4f  ........
	defb 0f1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h,0b1h	; 8e57  ........
	defb 0b1h,086h,061h,0f1h,0f1h,0f1h,0b1h,0b1h	; 8e5f  ..a.....
	defb 0b1h,0f9h,0f1h,0f1h,0f1h,0f1h,0b1h,0b1h	; 8e67  ........

; ----------------------------------------------------------------------
; DATOS chispa_12_0
;   0x8e6f..0x8e8f  (32 bytes)
DATA_chispa_12_0:
	defb 01fh,001h,007h,01fh,07fh,01fh,00fh,00fh	; 8e6f  ........
	defb 01fh,00fh,03fh,01fh,007h,003h,00fh,07fh	; 8e77  ..?.....
	defb 0fch,0feh,0f8h,0e0h,080h,0e0h,0f0h,0fch	; 8e7f  ........
	defb 0f0h,0c0h,0e0h,0f0h,0feh,0fch,0f0h,0e0h	; 8e87  ........

; ----------------------------------------------------------------------
; DATOS chispa_12_1
;   0x8e8f..0x8eaf  (32 bytes)
DATA_chispa_12_1:
	defb 007h,00fh,03fh,07fh,00fh,007h,003h,00fh	; 8e8f  ..?.....
	defb 03fh,00fh,007h,001h,007h,01fh,07fh,03fh	; 8e97  ?......?
	defb 0feh,0f0h,0c0h,0e0h,0f8h,0fch,0f0h,0f8h	; 8e9f  ........
	defb 0f0h,0f0h,0f8h,0feh,0f8h,0e0h,080h,0f8h	; 8ea7  ........

; ----------------------------------------------------------------------
; DATOS bloque_0a
;   0x8eaf..0x8eef  (64 bytes)
DATA_bloque_0a:
	defb 070h,0e4h,0fch,0ffh,078h,0ffh,080h,0aah	; 8eaf  p...x...
	defb 00eh,03ch,03fh,0ffh,01eh,0ffh,001h,055h	; 8eb7  .<?....U
	defb 0bbh,0aah,0bbh,0aah,0bbh,0aah,0bbh,0ffh	; 8ebf  ........
	defb 0ddh,055h,0ddh,055h,0ddh,055h,0ddh,0ffh	; 8ec7  .U.U.U..
	defb 0f1h,08fh,081h,081h,081h,0a1h,031h,031h	; 8ecf  ......11
	defb 0f1h,08fh,081h,081h,081h,0a1h,031h,031h	; 8ed7  ......11
	defb 031h,031h,031h,031h,031h,031h,031h,0a1h	; 8edf  1111111.
	defb 031h,031h,031h,031h,031h,031h,031h,0a1h	; 8ee7  1111111.

; ----------------------------------------------------------------------
; DATOS bloque_0b
;   0x8eef..0x8f2f  (64 bytes)
DATA_bloque_0b:
	defb 071h,0fbh,0fbh,0bah,079h,0bah,079h,0bah	; 8eef  q...y.y.
	defb 0c0h,0e0h,0e0h,0efh,0efh,0efh,0e0h,0e6h	; 8ef7  ........
	defb 0fbh,0bah,071h,08eh,0ffh,092h,0dbh,0ffh	; 8eff  ..q.....
	defb 0e6h,0e6h,0c6h,03fh,0ffh,049h,06dh,0ffh	; 8f07  ...?.Im.
	defb 08dh,081h,021h,081h,081h,081h,081h,081h	; 8f0f  ..!.....
	defb 08dh,08dh,021h,081h,081h,081h,081h,081h	; 8f17  ..!.....
	defb 021h,081h,081h,0d1h,0d1h,0d1h,0d1h,0d1h	; 8f1f  !.......
	defb 021h,081h,081h,0d1h,0d1h,0d1h,0d1h,0d1h	; 8f27  !.......

; ----------------------------------------------------------------------
; DATOS chispa_1b_0
;   0x8f2f..0x8f4f  (32 bytes)
DATA_chispa_1b_0:
	defb 07fh,0ffh,07fh,0ffh,07fh,0ffh,07fh,0ffh	; 8f2f  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 8f37  ........
	defb 0feh,0ffh,0feh,0ffh,0feh,0ffh,0feh,0ffh	; 8f3f  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 8f47  ........

; ----------------------------------------------------------------------
; DATOS chispa_1b_1
;   0x8f4f..0x8f6f  (32 bytes)
DATA_chispa_1b_1:
	defb 07fh,0ffh,07fh,0ffh,07fh,0ffh,07fh,0ffh	; 8f4f  ........
	defb 07fh,0ffh,07fh,0ffh,07fh,0ffh,07fh,0ffh	; 8f57  ........
	defb 0feh,0ffh,0feh,0ffh,0feh,0ffh,0feh,0ffh	; 8f5f  ........
	defb 0feh,0ffh,0feh,0ffh,0feh,0ffh,0feh,0ffh	; 8f67  ........

; ----------------------------------------------------------------------
; DATOS bloque_10: Tambien bloque_11
;   0x8f6f..0x8faf  (64 bytes)
DATA_bloque_10:
	defb 070h,08fh,09fh,0ffh,070h,007h,060h,067h	; 8f6f  p...p.`g
	defb 00eh,0f1h,0f9h,0ffh,00eh,0e0h,006h,0e6h	; 8f77  ........
	defb 070h,08fh,09fh,0ffh,070h,007h,060h,067h	; 8f7f  p...p.`g
	defb 00eh,0f1h,0f9h,0ffh,00eh,0e0h,006h,0e6h	; 8f87  ........
	defb 0f1h,0feh,0e1h,0e1h,0e1h,081h,081h,081h	; 8f8f  ........
	defb 0f1h,0feh,0e1h,0e1h,0e1h,081h,081h,081h	; 8f97  ........
	defb 0f1h,0feh,0e1h,0e1h,0e1h,081h,081h,081h	; 8f9f  ........
	defb 0f1h,0feh,0e1h,0e1h,0e1h,081h,081h,081h	; 8fa7  ........

; ----------------------------------------------------------------------
; DATOS bloque_0c: Tambien bloque_0d
;   0x8faf..0x8fef  (64 bytes)
DATA_bloque_0c:
	defb 00eh,01bh,01bh,01fh,00eh,0aeh,0aeh,0aeh	; 8faf  ........
	defb 00eh,01bh,01bh,01fh,00eh,0aeh,0aeh,0aeh	; 8fb7  ........
	defb 0aeh,0aeh,0aeh,00eh,01fh,01bh,01bh,00eh	; 8fbf  ........
	defb 0aeh,0aeh,0aeh,00eh,01fh,01bh,01bh,00eh	; 8fc7  ........
	defb 0e1h,0e8h,0e6h,0e1h,0e1h,0e8h,0e8h,0e8h	; 8fcf  ........
	defb 0e1h,0e8h,0e6h,0e1h,0e1h,0e8h,0e8h,0e8h	; 8fd7  ........
	defb 0e8h,0e8h,0e8h,0e1h,0e1h,0e8h,0e6h,0e1h	; 8fdf  ........
	defb 0e8h,0e8h,0e8h,0e1h,0e1h,0e8h,0e6h,0e1h	; 8fe7  ........

; ----------------------------------------------------------------------
; DATOS bloque_08: Tambien bloque_09
;   0x8fef..0x902f  (64 bytes)
DATA_bloque_08:
	defb 090h,093h,092h,093h,093h,0f8h,090h,090h	; 8fef  ........
	defb 009h,0c9h,049h,0c9h,0c9h,03fh,009h,009h	; 8ff7  ..I..?..
	defb 093h,092h,093h,093h,0f8h,090h,090h,090h	; 8fff  ........
	defb 0c9h,049h,0c9h,0c9h,03fh,009h,009h,009h	; 9007  .I..?...
	defb 0f1h,0f7h,0f7h,0f7h,0f7h,0f4h,0f7h,0f7h	; 900f  ........
	defb 0f1h,0f7h,0f7h,0f7h,0f7h,0f4h,0f7h,0f7h	; 9017  ........
	defb 0f5h,0f5h,0f5h,0f5h,0f4h,0f5h,0f5h,0f1h	; 901f  ........
	defb 0f5h,0f5h,0f5h,0f5h,0f4h,0f5h,0f5h,0f1h	; 9027  ........

; ----------------------------------------------------------------------
; DATOS chispa_18_0: Tambien chispa_19_0
;   0x902f..0x904f  (32 bytes)
DATA_chispa_18_0:
	defb 000h,0e0h,0f8h,0fch,0feh,0feh,0ffh,0ffh	; 902f  ........
	defb 0ffh,0ffh,0feh,0feh,0fch,0f8h,0e0h,000h	; 9037  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 903f  ........
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 9047  ........

; ----------------------------------------------------------------------
; DATOS chispa_18_1: Tambien chispa_19_1
;   0x904f..0x906f  (32 bytes)
DATA_chispa_18_1:
	defb 000h,003h,00fh,01fh,03fh,03fh,07fh,07fh	; 904f  ....??..
	defb 07fh,07fh,03fh,03fh,01fh,00fh,003h,000h	; 9057  ..??....
	defb 000h,0e0h,0f8h,0fch,0feh,0feh,0ffh,0ffh	; 905f  ........
	defb 0ffh,0ffh,0feh,0feh,0fch,0f8h,0e0h,000h	; 9067  ........

; ----------------------------------------------------------------------
; DATOS bloque_0e: Tambien bloque_0f
;   0x906f..0x90af  (64 bytes)
DATA_bloque_0e:
	defb 01eh,0deh,0deh,01eh,03fh,0a1h,03dh,03dh	; 906f  ....?.==
	defb 01eh,0deh,0deh,01eh,03fh,0a1h,03dh,03dh	; 9077  ....?.==
	defb 03dh,03dh,0bdh,03fh,01eh,0deh,0deh,01eh	; 907f  ==.?....
	defb 03dh,03dh,0bdh,03fh,01eh,0deh,0deh,01eh	; 9087  ==.?....
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0f1h,0a1h,0a1h	; 908f  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h	; 9097  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h	; 909f  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h,0a1h	; 90a7  ........

; ----------------------------------------------------------------------
; DATOS bloque_12: Tambien bloque_13
;   0x90af..0x90ef  (64 bytes)
DATA_bloque_12:
	defb 00fh,0f8h,0ffh,0ffh,0ffh,00fh,060h,064h	; 90af  ......`d
	defb 0f0h,01fh,0dfh,0dfh,0ffh,0f0h,006h,026h	; 90b7  .......&
	defb 00fh,0f8h,0ffh,0ffh,0ffh,00fh,060h,064h	; 90bf  ......`d
	defb 0f0h,01fh,0dfh,0dfh,0dfh,0f0h,006h,026h	; 90c7  .......&
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0f1h,0f1h,0a1h	; 90cf  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0f1h,0f1h,0a1h	; 90d7  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0f1h,0f1h,0a1h	; 90df  ........
	defb 0a1h,0a1h,0a1h,0a1h,0a1h,0f1h,0f1h,0a1h	; 90e7  ........

; ----------------------------------------------------------------------
; DATOS chispa_22_0: Tambien chispa_22_1, chispa_23_0, chispa_23_1
;   0x90ef..0x910f  (32 bytes)
DATA_chispa_22_0:
	defb 022h,022h,077h,077h,0ddh,0ddh,001h,000h	; 90ef  ""ww....
	defb 000h,001h,0ddh,0ddh,077h,077h,022h,022h	; 90f7  ....ww""
	defb 020h,020h,070h,070h,0f8h,0f8h,0f8h,0fch	; 90ff    pp....
	defb 0feh,0fch,0f8h,0f8h,070h,070h,020h,020h	; 9107  ....pp  

; ----------------------------------------------------------------------
; DATOS chispa_1e_0
;   0x910f..0x912f  (32 bytes)
DATA_chispa_1e_0:
	defb 000h,000h,003h,00fh,03fh,0f0h,03fh,00fh	; 910f  ....?.?.
	defb 03fh,0f0h,03fh,00fh,03fh,0f0h,03fh,00fh	; 9117  ?.?.?.?.
	defb 000h,080h,0c0h,0f0h,0fch,00fh,0fch,0f0h	; 911f  ........
	defb 0fch,00fh,0fch,0f0h,0fch,00fh,0fch,0f0h	; 9127  ........

; ----------------------------------------------------------------------
; DATOS chispa_1e_1: Tambien chispa_1f_0, chispa_1f_1
;   0x912f..0x914f  (32 bytes)
DATA_chispa_1e_1:
	defb 00fh,03fh,0f0h,03fh,00fh,03fh,0f0h,03fh	; 912f  .?.?.?.?
	defb 00fh,03fh,0f0h,03fh,00fh,003h,000h,000h	; 9137  .?.?....
	defb 0f0h,0fch,00fh,0fch,0f0h,0fch,00fh,0fch	; 913f  ........
	defb 0f0h,0fch,00fh,0fch,0f0h,0c0h,080h,000h	; 9147  ........

; ----------------------------------------------------------------------
; DATOS marie
;   0x914f..0x918f  (64 bytes)
DATA_marie:
	defb 000h,000h,001h,001h,002h,003h,001h,002h	; 914f  ........
	defb 006h,01ch,018h,000h,000h,000h,003h,000h	; 9157  ........
	defb 000h,000h,000h,0c0h,0a0h,0e0h,0c0h,020h	; 915f  ....... 
	defb 030h,01ch,00ch,000h,000h,000h,060h,000h	; 9167  0.....`.
	defb 000h,003h,007h,007h,00ch,00ch,000h,003h	; 916f  ........
	defb 003h,002h,003h,007h,00fh,01fh,000h,007h	; 9177  ........
	defb 000h,0e0h,0f0h,0f8h,018h,01ch,000h,0e0h	; 917f  ........
	defb 0e0h,0a0h,0e0h,0f0h,0f8h,0fch,000h,070h	; 9187  .......p

; ----------------------------------------------------------------------
; DATOS chispa_20_0: Tambien chispa_20_1, chispa_21_0, chispa_21_1
;   0x918f..0x91af  (32 bytes)
DATA_chispa_20_0:
	defb 0feh,0e0h,0ffh,0f8h,0ffh,0feh,0ffh,0ffh	; 918f  ........
	defb 0ffh,0ffh,0ffh,0fch,0ffh,0f8h,0ffh,0e0h	; 9197  ........
	defb 000h,000h,0c0h,000h,0f0h,000h,0fch,000h	; 919f  ........
	defb 0feh,000h,0fch,000h,0f0h,000h,080h,000h	; 91a7  ........

; ----------------------------------------------------------------------
; DATOS chispa_1c_0
;   0x91af..0x91cf  (32 bytes)
DATA_chispa_1c_0:
	defb 000h,000h,002h,002h,00ah,00ah,02ah,02ah	; 91af  ......**
	defb 02bh,0afh,0bfh,0bfh,0ffh,0ffh,0ffh,0ffh	; 91b7  +.......
	defb 000h,080h,0a0h,0a0h,0a8h,0a8h,0a8h,0aah	; 91bf  ........
	defb 0eah,0fah,0fah,0feh,0ffh,0ffh,0ffh,0ffh	; 91c7  ........

; ----------------------------------------------------------------------
; DATOS chispa_1c_1: Tambien chispa_1d_0, chispa_1d_1
;   0x91cf..0x91ef  (32 bytes)
DATA_chispa_1c_1:
	defb 0ffh,0ffh,0ffh,0bfh,0bfh,0afh,0afh,02bh	; 91cf  .......+
	defb 02ah,02ah,00ah,00ah,002h,002h,000h,000h	; 91d7  **......
	defb 0ffh,0ffh,0ffh,0feh,0feh,0fah,0fah,0eah	; 91df  ........
	defb 0aah,0a8h,0a8h,0a8h,0a0h,0a0h,080h,000h	; 91e7  ........

; ----------------------------------------------------------------------
; DATOS direcciones_vram: Nombres, colores, dibujos, sprites y dibujos de los
;   sprites
;   0x91ef..0x91f9  (10 bytes)
DATA_direcciones_vram:
	defw 01800h,02000h,00000h,01b00h,03800h	; 91ef

; ----------------------------------------------------------------------
; DATOS bloques_animados: Los dos dibujos de los bloques 0x18 y 0x19
;   0x91f9..0x9201  (8 bytes)
DATA_bloques_animados:
	defw 085cah,0860ah	; 91f9  -> DATA_bloque_18 DATA_bloque_18_segundo
	defw 0864ah,0868ah	; 91fd  -> DATA_bloque_19 DATA_bloque_19_segundo

; ======================================================================
; CODIGO 0x9201..0x9300  (255 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== SPRITES =====
; ----------------------------------------------------------------------
mueve_los_bichos:		; Todos los de la sala, cada uno a su ritmo
	xor a			;9201
otro_bicho_que_mover:
	ld hl,0ecf2h		;9202   ; cuantos bichos hay en la sala
	cp (hl)			;9205   ; contra cuantos bichos hay en la sala
	ret nc			;9206   ; ya estan todos
	ld l,a			;9207
	ld h,000h		;9208
	add hl,hl			;920a   ; por 20
	add hl,hl			;920b   ; por 4
	ld c,l			;920c
	ld b,h			;920d
	add hl,hl			;920e   ; por 4
	add hl,hl			;920f   ; por 16
	add hl,bc			;9210
	ld bc,0ec45h		;9211   ; mas 4: por 20
	add hl,bc			;9214
	ld (0ece5h),hl		;9215   ; guarda el bicho que toca
	ld bc,0000ch		;9218   ; la fuerza
	add hl,bc			;921b
	push af			;921c
	ld a,(hl)			;921d
	ld (0ecefh),a		;921e   ; guarda la fuerza del bicho
	or a			;9221   ; 0: ya no esta
	jp z,bicho_siguiente		;9222
	ld a,(0ec1dh)		;9225   ; la cosa 3
	push af			;9228
	ld hl,(0ece5h)		;9229   ; el bicho que toca
	ld bc,0000ah		;922c   ; la especie
	add hl,bc			;922f
	ld l,(hl)			;9230   ; su especie
	ld h,000h		;9231
	ld bc,0758eh		;9233   ; cada cuantas vueltas se mueve su especie
	add hl,bc			;9236
	ld a,(hl)			;9237
	pop bc			;9238   ; si anda lento, el doble de vueltas
	call por_potencia		;9239   ; el doble con la cosa 3
	ld d,a			;923c
	ld hl,(0ece5h)		;923d   ; el bicho que toca
	ld bc,00009h		;9240   ; vueltas hasta que se mueve
	add hl,bc			;9243
	inc (hl)			;9244   ; una vuelta mas
	ld a,(hl)			;9245   ; cuantas lleva
	dec a			;9246
	cp d			;9247   ; todavia no le toca
	jp c,bicho_siguiente		;9248
	ld hl,(0ece5h)		;924b   ; el bicho que toca
	ld bc,00009h		;924e   ; vueltas hasta que se mueve
	add hl,bc			;9251
	ld (hl),000h		;9252   ; a cero, y le toca
	ld hl,(0ece5h)		;9254   ; el bicho que toca
	call mueve_el_bicho		;9257   ; lo mueve; 0 si acaba de morir
	or a			;925a
	jp z,ha_muerto		;925b
	ld a,(0ece9h)		;925e   ; la especie del bicho
	cp 010h		;9261   ; las chispas
	jp c,pinta_este_bicho		;9263
	ld a,(0ecefh)		;9266   ; la fuerza del bicho
	dec a			;9269   ; solo se ven cuando han salido
	jp z,pinta_este_bicho		;926a
	ld hl,(0ece5h)		;926d   ; el bicho que toca
	ld bc,00006h		;9270   ; el rumbo
	add hl,bc			;9273
	ld a,(hl)			;9274
	cp 014h		;9275   ; mira si es otra cosa que 0x14
	jp nz,quita_este_bicho		;9277
pinta_este_bicho:
	ld hl,(0ece5h)		;927a   ; el bicho que toca
	call pinta_el_bicho		;927d   ; lo pone a medio camino entre donde estaba y donde esta: la otra mitad la hace 0x9670
	jp bicho_siguiente		;9280
quita_este_bicho:
	ld hl,(0ece5h)		;9283   ; el bicho que toca
	call quita_los_sprites		;9286   ; los del bicho HL, fuera del campo
	jp bicho_siguiente		;9289
ha_muerto:
	ld hl,(0ece5h)		;928c   ; el bicho que toca
	call quita_los_sprites		;928f   ; los del bicho HL, fuera del campo
	ld a,(0ece9h)		;9292   ; la especie del bicho
	cp 010h		;9295   ; mira si es 0x10 o mas
	jp nc,bicho_siguiente		;9297   ; las chispas no sueltan nada
	ld hl,(0ece5h)		;929a   ; el bicho que toca
	ex de,hl			;929d
	ld hl,(0ece7h)		;929e   ; el bicho que guarda la cosa, o 0
	ld a,e			;92a1
	cp l			;92a2
	jp nz,mira_si_guardaba		;92a3
	ld a,d			;92a6
	cp h			;92a7
mira_si_guardaba:
	jp nz,bicho_siguiente		;92a8   ; si era el que guardaba la cosa
	ld a,(0eceah)		;92ab   ; la x del bicho
	ld (0eb77h),a		;92ae   ; guarda la x de la cosa
	ld a,(0ecebh)		;92b1   ; la y del bicho
	ld (0eb78h),a		;92b4   ; guarda la y de la cosa
	call ensena_la_cosa		;92b7   ; la suelta donde ha muerto
bicho_siguiente:
	pop af			;92ba
	inc a			;92bb
	jp otro_bicho_que_mover		;92bc   ; y otra vuelta
pinta_o_quita_todos:		; Con A = 1 pinta todos los bichos; con 0, los quita
	ld (0ecf3h),a		;92bf   ; guarda si se pintan o se quitan los bichos
	ld hl,0ec45h		;92c2   ; los bichos y las chispas de la sala, 20 bytes cada uno
	ld (0ece5h),hl		;92c5   ; guarda el bicho que toca
	xor a			;92c8
otro_que_pintar:
	ld hl,0ecf2h		;92c9   ; cuantos bichos hay en la sala
	cp (hl)			;92cc   ; contra cuantos bichos hay en la sala
	ret nc			;92cd   ; ya estan todos
	ld hl,(0ece5h)		;92ce   ; el bicho que toca
	ld bc,0000ch		;92d1   ; la fuerza
	add hl,bc			;92d4
	push af			;92d5
	ld a,(hl)			;92d6
	or a			;92d7   ; los muertos, no
	jp z,siguiente_que_pintar		;92d8
	ld a,(0ecf3h)		;92db   ; si se pintan o se quitan los bichos
	or a			;92de   ; mira si es cero
	jp z,quita_uno		;92df
	ld hl,(0ece5h)		;92e2   ; el bicho que toca
	call pinta_el_bicho		;92e5   ; lo pone a medio camino entre donde estaba y donde esta: la otra mitad la hace 0x9670
	jp siguiente_que_pintar		;92e8
quita_uno:
	ld hl,(0ece5h)		;92eb   ; el bicho que toca
	call quita_los_sprites		;92ee   ; los del bicho HL, fuera del campo
siguiente_que_pintar:
	pop af			;92f1
	inc a			;92f2
	ld hl,(0ece5h)		;92f3   ; el bicho que toca
	ld bc,00014h		;92f6   ; 20 bytes por bicho
	add hl,bc			;92f9
	ld (0ece5h),hl		;92fa   ; guarda el bicho que toca
	jp otro_que_pintar		;92fd   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS colores_de_la_barra: Rojo, amarillo, cian y verde
;   0x9300..0x9304  (4 bytes)
DATA_colores_de_la_barra:
	defb 081h,0a1h,071h,021h	; 9300

; ======================================================================
; CODIGO 0x9304..0x97a4  (1184 bytes)
; ======================================================================


pinta_la_barra:		; La barra de la fila A: E puntos, 16 por casilla, cuatro casillas
	ld (0ecf4h),a		;9304   ; guarda la fila de la barra
	ld c,e			;9307
	ld b,000h		;9308
	ld e,c			;930a
	ld d,b			;930b
	ex de,hl			;930c
	ld (0ecf6h),hl		;930d   ; guarda lo que queda de barra
	xor a			;9310
otra_casilla:
	cp 004h		;9311   ; cuatro
	ret nc			;9313
	push af			;9314
	ld hl,(0ecf6h)		;9315   ; lo que queda de barra
	ex de,hl			;9318
	ld hl,00000h		;9319
	call compara_con_signo		;931c   ; queda algo?
	jp nc,casilla_vacia		;931f
	ld a,081h		;9322   ; 0x81: la casilla llena
	ld hl,0fff0h		;9324
	add hl,de			;9327   ; dieciseis menos
	ld (0ecf6h),hl		;9328   ; guarda lo que queda de barra
	jp pinta_la_casilla		;932b
casilla_vacia:
	ld a,020h		;932e
pinta_la_casilla:
	ld (0ecf5h),a		;9330   ; la letra de esa casilla de la barra: 0x20
	pop af			;9333
	ld l,a			;9334
	ld h,000h		;9335
	ld bc,09300h		;9337   ; su color
	add hl,bc			;933a
	ld l,(hl)			;933b
	push af			;933c
	push hl			;933d
	ld hl,(0ecf4h)		;933e   ; la fila de la barra
	ld c,l			;9341   ; la fila
	add a,01bh		;9342   ; desde la columna 27
	ld e,a			;9344   ; la columna
	ld a,(0ecf5h)		;9345   ; la letra de esa casilla de la barra
	call pinta_una_letra		;9348   ; la letra A en la fila C y la columna E
	pop bc			;934b   ; fuera los parametros de la pila
	pop af			;934c
	inc a			;934d
	jp otra_casilla		;934e   ; y otra vuelta
pinta_a_jean:		; Sus dos sprites, el del grito y sus dibujos, en las dos tablas
	ld hl,(091f5h)		;9351
	ld a,(0ec26h)		;9354   ; la y de Jean, en cuartos de celda
	ld (0ec28h),a		;9357   ; donde queda pintado
	add a,a			;935a   ; cuatro puntos por cuarto de celda
	add a,a			;935b
	add a,00fh		;935c   ; y 16 de margen
	push hl			;935e
	ld l,a			;935f
	ld a,l			;9360
	ld (0ecf9h),a		;9361   ; guarda la y del sprite de Jean
	ld a,(0ec2dh)		;9364   ; llamando
	or a			;9367
	jp z,sin_grito		;9368
	ld a,l			;936b
	sub 010h		;936c   ; el grito, encima de la cabeza
	jp coloca_los_sprites_de_jean		;936e
sin_grito:
	ld a,0bfh		;9371   ; 191: fuera del campo
coloca_los_sprites_de_jean:
	ld (0ecfah),a		;9373   ; la y del sprite que grita: 0xBF
	ld a,(0ec25h)		;9376   ; la x de Jean, en cuartos de celda
	ld (0ec27h),a		;9379   ; guarda la x donde esta pintado Jean
	add a,a			;937c   ; por 4
	add a,a			;937d
	add a,008h		;937e   ; ocho puntos de margen
	ld (0ecf8h),a		;9380   ; guarda la x del sprite de Jean
	xor a			;9383
	pop hl			;9384
otra_tabla_de_sprites:
	cp 002h		;9385   ; las dos: 0x1B00 y 0x1B80
	jp nc,dibujos_de_jean		;9387
	ld (0ecfbh),hl		;938a   ; guarda la tabla de sprites de Jean
	push af			;938d
	ld hl,(0ecf9h)		;938e   ; la y
	ld e,l			;9391   ; el byte
	push hl			;9392
	ld hl,(0ecfbh)		;9393   ; la tabla de sprites de Jean
	push hl			;9396
	call escribe_vram		;9397   ; E, en la direccion HL de la VRAM
	ld hl,0ecf8h		;939a   ; la x del sprite de Jean
	ld e,(hl)			;939d
	pop hl			;939e
	ld (0ecfbh),hl		;939f   ; guarda la tabla de sprites de Jean
	inc hl			;93a2
	ld a,e			;93a3
	ld (0ecf8h),a		;93a4   ; guarda la x del sprite de Jean
	call escribe_vram		;93a7   ; la x
	pop de			;93aa
	ld hl,(0ecfbh)		;93ab   ; la tabla de sprites de Jean
	push hl			;93ae
	inc hl			;93af   ; cuatro bytes mas alla
	inc hl			;93b0
	inc hl			;93b1
	inc hl			;93b2
	call escribe_vram		;93b3   ; el segundo sprite, encima del primero
	ld hl,0ecf8h		;93b6   ; la x del sprite de Jean
	ld e,(hl)			;93b9
	pop hl			;93ba
	ld (0ecfbh),hl		;93bb   ; guarda la tabla de sprites de Jean
	ld bc,00005h		;93be
	add hl,bc			;93c1
	push de			;93c2
	call escribe_vram		;93c3   ; E, en la direccion HL de la VRAM
	ld a,(0ecfah)		;93c6   ; la y del grito
	ld e,a			;93c9   ; el byte
	ld hl,(0ecfbh)		;93ca   ; la tabla de sprites de Jean
	ld (0ecfbh),hl		;93cd   ; guarda la tabla de sprites de Jean
	ld bc,00030h		;93d0   ; el grito va en el sprite 12
	add hl,bc			;93d3
	call escribe_vram		;93d4   ; E, en la direccion HL de la VRAM
	pop de			;93d7
	ld hl,(0ecfbh)		;93d8   ; y su x
	ld bc,00031h		;93db
	add hl,bc			;93de
	call escribe_vram		;93df   ; E, en la direccion HL de la VRAM
	pop af			;93e2
	inc a			;93e3
	ld hl,(091f5h)		;93e4
	ld bc,000a0h		;93e7   ; 160: 128 de la otra tabla y 32, porque ahi van en otro orden
	add hl,bc			;93ea
	jp otra_tabla_de_sprites		;93eb   ; y otra vuelta
dibujos_de_jean:
	ld bc,00040h		;93ee   ; 64 bytes: los sprites 0 y 1
	ld hl,(091f7h)		;93f1
	ex de,hl			;93f4
	ld hl,(0ec23h)		;93f5   ; el dibujo de Jean
	ld (0ec21h),hl		;93f8   ; guarda el dibujo de Jean que hay en la VRAM
	call copia_a_vram		;93fb   ; BC bytes de HL (memoria) a DE (VRAM)
	ret			;93fe
pinta_a_picot_y_bloques:		; Los dos sprites de Picot, sus dibujos y los bloques que se mueven
	ld a,(0ec32h)		;93ff   ; la x de Picot
	cp 039h		;9402   ; 0x39 o mas: escondido
	jp c,coloca_los_sprites_de_picot		;9404
	ld a,02ch		;9407
	ld (0ec33h),a		;9409   ; la y de Picot: 0x2C
coloca_los_sprites_de_picot:
	ld hl,(091f5h)		;940c
	ld bc,00008h		;940f   ; detras de los dos de Jean
	add hl,bc			;9412
	ld a,(0ec33h)		;9413   ; la y de Picot
	ld (0ec35h),a		;9416   ; guarda la y donde esta pintado Picot
	add a,a			;9419   ; cuatro puntos por cuarto de celda
	add a,a			;941a
	add a,00fh		;941b
	ld (0ecfeh),a		;941d   ; guarda la y del sprite de Picot
	ld a,(0ec32h)		;9420   ; la x de Picot
	ld (0ec34h),a		;9423   ; guarda la x donde esta pintado Picot
	add a,a			;9426   ; por 4
	add a,a			;9427
	add a,008h		;9428   ; ocho puntos de margen
	ld (0ecfdh),a		;942a   ; guarda la x del sprite de Picot
	xor a			;942d
otra_tabla_para_picot:
	cp 002h		;942e   ; las dos tablas
	jp nc,dibujos_de_picot		;9430
	push af			;9433
	ld a,(0ecfeh)		;9434   ; la y
	ld e,a			;9437   ; el byte
	push af			;9438
	push hl			;9439
	call escribe_vram		;943a   ; E, en la direccion HL de la VRAM
	ld hl,0ecfdh		;943d   ; la x
	ld e,(hl)			;9440
	pop hl			;9441
	ld (0ed00h),hl		;9442   ; guarda la tabla de sprites de Picot
	inc hl			;9445   ; el byte siguiente
	ld a,e			;9446
	ld (0ecfdh),a		;9447   ; guarda la x del sprite de Picot
	call escribe_vram		;944a   ; E, en la direccion HL de la VRAM
	pop de			;944d
	ld e,d			;944e   ; el byte
	ld hl,(0ed00h)		;944f   ; la tabla de sprites de Picot
	push hl			;9452
	inc hl			;9453   ; el sprite 3
	inc hl			;9454
	inc hl			;9455
	inc hl			;9456
	call escribe_vram		;9457   ; E, en la direccion HL de la VRAM
	ld hl,0ecfdh		;945a   ; la x del sprite de Picot
	ld e,(hl)			;945d
	pop hl			;945e
	ld bc,00005h		;945f   ; y su x
	add hl,bc			;9462
	call escribe_vram		;9463   ; E, en la direccion HL de la VRAM
	pop af			;9466
	inc a			;9467
	ld hl,(091f5h)		;9468
	ld bc,000a8h		;946b   ; los de la segunda
	add hl,bc			;946e
	jp otra_tabla_para_picot		;946f   ; y otra vuelta
dibujos_de_picot:
	ld hl,(091f7h)		;9472
	ld bc,00040h		;9475   ; los sprites 2 y 3
	add hl,bc			;9478   ; los dibujos 8 a 15
	ex de,hl			;9479
	ld bc,00040h		;947a
	ld hl,(0ec30h)		;947d   ; el dibujo de Picot
	ld (0ec2eh),hl		;9480   ; guarda el dibujo de Picot que hay en la VRAM
	call copia_a_vram		;9483   ; BC bytes de HL (memoria) a DE (VRAM)
	ld l,000h		;9486   ; el segundo bloque y el tercero
	ld e,0c8h		;9488
	ld a,(0e00fh)		;948a   ; el segundo bloque de la sala, o una especie
	ld (0ecffh),a		;948d   ; guarda el bloque que se anima
otro_bloque_animado:
	ld a,l			;9490
	cp 002h		;9491
	ret nc			;9493
	ld a,(0ecffh)		;9494   ; el bloque que se anima
	and 07fh		;9497   ; sin el bit 7
	sub 018h		;9499   ; los bloques 0x18 y 0x19 tienen dos dibujos
	push hl			;949b
	cp 002h		;949c   ; los demas no se mueven
	jp nc,bloque_animado_siguiente		;949e
	push de			;94a1
	push af			;94a2
	ld a,(0ec37h)		;94a3   ; segun el paso de Picot
	and 001h		;94a6
	ld l,a			;94a8
	ld h,000h		;94a9   ; a 16 bits
	add hl,hl			;94ab
	ex de,hl			;94ac
	pop af			;94ad
	ld l,a			;94ae
	ld h,000h		;94af
	add hl,hl			;94b1   ; cuatro bytes por bloque
	add hl,hl			;94b2
	ld bc,091f9h		;94b3   ; los dos dibujos de cada uno
	add hl,bc			;94b6
	add hl,de			;94b7   ; mas el paso
	ld a,(hl)			;94b8   ; los dos bytes de la tabla, en HL
	inc hl			;94b9
	ld h,(hl)			;94ba
	ld l,a			;94bb   ; su direccion
	pop de			;94bc
	call carga_un_bloque		;94bd   ; lo carga
bloque_animado_siguiente:
	pop hl			;94c0
	inc l			;94c1
	ld e,0cch		;94c2   ; el tercero va desde el caracter 0xCC
	ld a,(0e010h)		;94c4   ; el tercer bloque de la sala, o una especie
	ld (0ecffh),a		;94c7   ; guarda el bloque que se anima
	jp otro_bloque_animado		;94ca   ; y otra vuelta
quita_los_sprites:		; Los del bicho HL, fuera del campo
	xor a			;94cd
	push hl			;94ce
	ld bc,00010h		;94cf   ; 16 mas alla
	add hl,bc			;94d2   ; su numero
	ld l,(hl)			;94d3
	ld h,000h		;94d4
	add hl,hl			;94d6   ; por 4
	add hl,hl			;94d7
	ex de,hl			;94d8
	pop bc			;94d9
otro_sprite_que_quitar:
	cp 002h		;94da
	ret nc			;94dc
	ld l,c			;94dd
	ld h,b			;94de
	ld (0ed02h),hl		;94df   ; guarda el bicho que se quita
	ld hl,(091f5h)		;94e2
	add hl,de			;94e5
	ld bc,00010h		;94e6   ; los bichos empiezan en el sprite 4
	add hl,bc			;94e9
	push de			;94ea
	ld e,0bfh		;94eb   ; 191: debajo del campo
	ld (0ed04h),a		;94ed   ; cual de los dos
	call escribe_vram		;94f0   ; E, en la direccion HL de la VRAM
	ld bc,0009ch		;94f3   ; en la otra tabla van al reves, para que no falten siempre los mismos
	pop de			;94f6
	ld a,c			;94f7   ; 156 menos el sitio
	sub e			;94f8
	ld c,a			;94f9
	ld a,b			;94fa
	sbc a,d			;94fb
	ld b,a			;94fc
	ld hl,(091f5h)		;94fd
	add hl,bc			;9500
	push de			;9501
	ld e,0bfh		;9502   ; el byte
	call escribe_vram		;9504   ; E, en la direccion HL de la VRAM
	ld hl,(0ed02h)		;9507   ; el bicho que se quita
	ld c,l			;950a
	ld b,h			;950b
	ld hl,0000ah		;950c   ; la especie
	add hl,bc			;950f
	ld a,(hl)			;9510   ; su especie
	cp 009h		;9511   ; las especies altas
	jp c,un_sprite_por_bicho		;9513
	ld hl,0000ah		;9516   ; la especie
	add hl,bc			;9519
	ld a,(hl)			;951a
	cp 00fh		;951b   ; mira si es menos de 0x0F
	jp c,dos_sprites_por_bicho		;951d
un_sprite_por_bicho:
	ld a,001h		;9520
	jp siguiente_que_quitar		;9522
dos_sprites_por_bicho:
	xor a			;9525
siguiente_que_quitar:
	ld hl,(0ed04h)		;9526   ; cual de sus sprites
	add a,l			;9529   ; en la segunda tabla
	inc a			;952a
	pop de			;952b
	ld hl,00010h		;952c   ; cuatro sprites mas alla
	add hl,de			;952f
	ex de,hl			;9530
	jp otro_sprite_que_quitar		;9531   ; y otra vuelta
pinta_el_bicho:		; Lo pone a medio camino entre donde estaba y donde esta: la otra mitad la hace 0x9670
	push hl			;9534
	inc hl			;9535
	inc hl			;9536
	inc hl			;9537
	inc hl			;9538
	ld c,(hl)			;9539   ; la x pintada
	ld b,000h		;953a
	pop hl			;953c
	ld a,(hl)			;953d
	ld (0ed05h),hl		;953e   ; guarda el bicho que se pinta
	ld l,a			;9541
	ld h,000h		;9542
	ld a,l			;9544   ; cuanto se ha movido en x
	sub c			;9545
	ld l,a			;9546
	ld a,h			;9547
	sbc a,b			;9548
	ld h,a			;9549
	ld de,00002h		;954a
	ld b,c			;954d
	push bc			;954e   ; guarda la de antes
	call divide_con_signo		;954f   ; entre dos
	ld a,l			;9552
	ld hl,(0ed05h)		;9553   ; el bicho que se pinta
	ex de,hl			;9556
	ld hl,00011h		;9557   ; media distancia en x
	add hl,de			;955a
	ld (hl),a			;955b
	ld hl,00005h		;955c   ; la y donde esta pintado
	add hl,de			;955f
	ld c,(hl)			;9560   ; la y pintada
	ld b,000h		;9561
	ld hl,00001h		;9563   ; la y
	add hl,de			;9566
	ld l,(hl)			;9567
	ld h,000h		;9568
	ld a,l			;956a   ; cuanto se ha movido en y
	sub c			;956b
	ld l,a			;956c
	ld a,h			;956d
	sbc a,b			;956e
	ld h,a			;956f
	ex de,hl			;9570
	ld (0ed05h),hl		;9571   ; guarda el bicho que se pinta
	ex de,hl			;9574
	ld de,00002h		;9575
	ld b,c			;9578
	push bc			;9579
	call divide_con_signo		;957a   ; entre dos
	ld a,l			;957d
	ld hl,(0ed05h)		;957e   ; el bicho que se pinta
	ex de,hl			;9581
	ld hl,00012h		;9582   ; media distancia en y
	add hl,de			;9585
	ld (hl),a			;9586
	pop af			;9587
	add a,a			;9588   ; a puntos
	add a,a			;9589
	add a,00fh		;958a   ; 16 de margen
	ld (0ed0dh),a		;958c   ; guarda la y del sprite del bicho
	pop af			;958f
	add a,a			;9590   ; por 4
	add a,a			;9591
	add a,008h		;9592
	ld (0ed0ch),a		;9594   ; ocho de margen
	ld hl,0000fh		;9597   ; el dibujo
	add hl,de			;959a
	push de			;959b
	ld a,(hl)			;959c
	ld (0ed0eh),a		;959d   ; el dibujo
	ld hl,(091f5h)		;95a0
	push hl			;95a3
	ld hl,00010h		;95a4
	add hl,de			;95a7
	ld l,(hl)			;95a8   ; su numero
	ld h,000h		;95a9
	add hl,hl			;95ab   ; por 4
	add hl,hl			;95ac   ; por 4
	ld bc,00010h		;95ad   ; los bichos empiezan en el sprite 4
	add hl,bc			;95b0
	pop de			;95b1
	add hl,de			;95b2   ; en la primera tabla
	ld (0ed07h),hl		;95b3   ; guarda su sitio en la tabla de sprites
	xor a			;95b6
	ld (0ed0bh),a		;95b7   ; que mitad del bicho se pinta: a cero
otra_mitad_del_bicho:
	cp 002h		;95ba
	jp nc,apunta_donde_esta		;95bc
	push af			;95bf
	xor a			;95c0
en_las_dos_tablas:
	cp 002h		;95c1
	jp nc,mira_si_es_alto		;95c3
	push af			;95c6
	ld a,(0ed0dh)		;95c7   ; la y
	ld e,a			;95ca   ; el byte
	push hl			;95cb
	call escribe_vram		;95cc   ; E, en la direccion HL de la VRAM
	ld a,(0ed0ch)		;95cf   ; la x
	ld e,a			;95d2
	pop hl			;95d3
	push hl			;95d4
	inc hl			;95d5
	call escribe_vram		;95d6   ; E, en la direccion HL de la VRAM
	ld a,(0ed0eh)		;95d9   ; el dibujo
	ld e,a			;95dc
	pop hl			;95dd
	ld (0ed09h),hl		;95de   ; guarda el sprite que se escribe
	inc hl			;95e1
	inc hl			;95e2
	call escribe_vram		;95e3   ; E, en la direccion HL de la VRAM
	pop af			;95e6
	inc a			;95e7
	push af			;95e8
	ld hl,(0ed05h)		;95e9   ; el bicho que se pinta
	ld bc,00010h		;95ec   ; 16 mas alla
	add hl,bc			;95ef
	ld a,(0ed0bh)		;95f0   ; el numero de sprite
	add a,a			;95f3   ; por 4
	add a,a			;95f4
	add a,(hl)			;95f5
	ld l,a			;95f6
	ld h,000h		;95f7
	add hl,hl			;95f9   ; cuatro bytes por sprite
	add hl,hl			;95fa
	add hl,hl			;95fb
	ld bc,0008ch		;95fc   ; el mismo sprite en la segunda tabla
	ld a,c			;95ff   ; 140 menos el sitio
	sub l			;9600
	ld l,a			;9601
	ld a,b			;9602
	sbc a,h			;9603
	ld h,a			;9604
	ex de,hl			;9605
	ld hl,(0ed09h)		;9606   ; el sprite que se escribe
	ex de,hl			;9609
	add hl,de			;960a
	pop af			;960b
	jp en_las_dos_tablas		;960c   ; y otra vuelta
mira_si_es_alto:
	ld hl,(0ed05h)		;960f   ; el bicho que se pinta
	ex de,hl			;9612
	ld hl,0000ah		;9613   ; la especie
	add hl,de			;9616
	ld a,(hl)			;9617   ; su especie
	cp 009h		;9618   ; las especies 9 a 14, otro sprite encima
	jp c,bicho_de_un_sprite		;961a
	ld hl,0000ah		;961d   ; la especie
	add hl,de			;9620
	ld a,(hl)			;9621
	cp 00fh		;9622   ; mira si es menos de 0x0F
	jp c,bicho_de_dos		;9624
bicho_de_un_sprite:
	ld a,001h		;9627
	jp la_mitad_de_arriba		;9629
bicho_de_dos:
	xor a			;962c
la_mitad_de_arriba:
	pop hl			;962d
	ld l,h			;962e
	add a,l			;962f
	inc a			;9630
	ld (0ed0bh),a		;9631   ; guarda que mitad del bicho se pinta
	push af			;9634
	ld a,(0ed0dh)		;9635   ; la y del sprite del bicho
	sub 010h		;9638   ; 16 puntos mas arriba
	ld (0ed0dh),a		;963a   ; guarda la y del sprite del bicho
	ld a,(0ed0eh)		;963d   ; el dibujo del bicho
	push af			;9640
	cp 018h		;9641   ; los dibujos de la cabeza van tres antes
	jp nc,dibujo_de_la_cabeza		;9643
	xor a			;9646
	jp pon_el_dibujo_de_la_cabeza		;9647
dibujo_de_la_cabeza:
	ld a,00ch		;964a
pon_el_dibujo_de_la_cabeza:
	ld b,a			;964c
	pop af			;964d
	sub b			;964e
	ld (0ed0eh),a		;964f   ; guarda el dibujo del bicho
	ld hl,(0ed07h)		;9652   ; cuatro sprites mas alla
	ex de,hl			;9655
	ld hl,00010h		;9656
	add hl,de			;9659
	pop af			;965a
	jp otra_mitad_del_bicho		;965b   ; y otra vuelta
apunta_donde_esta:
	pop de			;965e   ; desde la proxima vez, saldra de aqui
	ld hl,00001h		;965f   ; la y
	add hl,de			;9662
	ld a,(hl)			;9663
	ld hl,00005h		;9664   ; la y donde esta pintado
	add hl,de			;9667
	ld (hl),a			;9668
	ld a,(de)			;9669
	ld hl,00004h		;966a   ; la x donde esta pintado
	add hl,de			;966d
	ld (hl),a			;966e
	ret			;966f
corre_el_bicho:		; La segunda mitad del movimiento, leyendo de la VRAM donde estaba
	ld (0ed0fh),hl		;9670   ; guarda el bicho que se corre
	ld bc,00010h		;9673   ; 16 mas alla
	add hl,bc			;9676
	ld l,(hl)			;9677
	ld h,000h		;9678
	add hl,hl			;967a   ; por 4
	add hl,hl			;967b   ; por 4
	ex de,hl			;967c
	ld hl,(091f5h)		;967d
	add hl,de			;9680
	ld bc,00010h		;9681   ; 16 mas alla
	add hl,bc			;9684
	ld (0ed11h),hl		;9685   ; guarda su sitio en la tabla de sprites
	xor a			;9688   ; desde la mitad de abajo
	ld (0ed14h),a		;9689   ; que mitad del bicho se corre: a cero
otra_mitad_que_correr:
	cp 002h		;968c
	ret nc			;968e
	push af			;968f
	xor a			;9690
en_las_dos_tablas_2:
	cp 002h		;9691
	jp nc,mira_si_es_alto_2		;9693
	push hl			;9696
	ld (0ed13h),a		;9697   ; guarda cual de las dos tablas
	call lee_vram		;969a   ; la y que hay puesta
	pop hl			;969d
	push hl			;969e
	cp 0bfh		;969f   ; 191: no se ve
	jp z,corre_en_la_otra_tabla		;96a1
	push hl			;96a4
	ld hl,(0ed0fh)		;96a5   ; el bicho que se corre
	ld (0ed0fh),hl		;96a8   ; guarda el bicho que se corre
	ld bc,00012h		;96ab   ; lo que le falta en y
	add hl,bc			;96ae
	add a,(hl)			;96af
	ld e,a			;96b0
	pop hl			;96b1
	push hl			;96b2
	call escribe_vram		;96b3   ; la y nueva
	pop hl			;96b6
	push hl			;96b7
	inc hl			;96b8
	call lee_vram		;96b9   ; la x que hay puesta
	ld hl,(0ed0fh)		;96bc   ; el bicho que se corre
	ex de,hl			;96bf
	ld hl,00011h		;96c0   ; y en x
	add hl,de			;96c3
	add a,(hl)			;96c4
	ld e,a			;96c5
	pop hl			;96c6
	inc hl			;96c7
	call escribe_vram		;96c8   ; la x nueva
corre_en_la_otra_tabla:
	ld a,(0ed13h)		;96cb   ; cual de las dos tablas
	inc a			;96ce
	ld (0ed13h),a		;96cf   ; guarda cual de las dos tablas
	ld hl,(0ed0fh)		;96d2   ; el bicho que se corre
	ld bc,00010h		;96d5   ; 16 mas alla
	add hl,bc			;96d8
	ld a,(0ed14h)		;96d9   ; que mitad del bicho se corre
	add a,a			;96dc   ; por 4
	add a,a			;96dd
	add a,(hl)			;96de
	ld l,a			;96df
	ld h,000h		;96e0
	add hl,hl			;96e2   ; por 8
	add hl,hl			;96e3
	add hl,hl			;96e4   ; cuatro bytes por sprite
	ld bc,0008ch		;96e5   ; el mismo sprite en la segunda tabla
	ld a,c			;96e8
	sub l			;96e9   ; 140 menos el sitio
	ld l,a			;96ea
	ld a,b			;96eb
	sbc a,h			;96ec
	ld h,a			;96ed
	pop de			;96ee
	add hl,de			;96ef
	ld a,(0ed13h)		;96f0   ; cual de las dos tablas
	jp en_las_dos_tablas_2		;96f3   ; y otra vuelta
mira_si_es_alto_2:
	ld hl,(0ed0fh)		;96f6   ; el bicho que se corre
	ex de,hl			;96f9
	ld hl,0000ah		;96fa   ; la especie
	add hl,de			;96fd
	ld a,(hl)			;96fe
	cp 009h		;96ff   ; mira si es menos de 9
	jp c,corre_uno		;9701
	ld hl,0000ah		;9704   ; la especie
	add hl,de			;9707
	ld a,(hl)			;9708
	cp 00fh		;9709   ; mira si es menos de 0x0F
	jp c,corre_dos		;970b
corre_uno:
	ld a,001h		;970e
	jp sigue_corriendo		;9710
corre_dos:
	xor a			;9713
sigue_corriendo:
	pop hl			;9714
	ld l,h			;9715
	add a,l			;9716
	inc a			;9717
	ld (0ed14h),a		;9718   ; guarda que mitad del bicho se corre
	ld hl,(0ed11h)		;971b   ; su sitio en la tabla de sprites
	ex de,hl			;971e
	ld hl,00010h		;971f
	add hl,de			;9722
	jp otra_mitad_que_correr		;9723   ; y otra vuelta

; ----------------------------------------------------------------------
; ===== BIBLIOTECA: NUMEROS, LETRAS Y BLOQUES =====
; ----------------------------------------------------------------------
numero_a_texto:		; HL con C cifras, en DE, con ceros delante
	ld (0ed15h),hl		;9726   ; guarda donde se escribe el numero
	ld hl,0fff6h		;9729   ; diez bytes de pila
	add hl,sp			;972c   ; en la pila
	ld sp,hl			;972d
	ld hl,(0ed15h)		;972e   ; donde se escribe el numero
	xor a			;9731
	ld (0ed17h),a		;9732   ; las cifras que lleva: a cero
	push de			;9735
	ld b,c			;9736
	push bc			;9737
otra_cifra:
	ld de,0000ah		;9738   ; entre diez
	push hl			;973b
	call divide_16		;973c   ; la cifra es el resto
	ld a,e			;973f   ; el resto
	add a,030h		;9740   ; a texto
	ld b,a			;9742
	ld a,(0ed17h)		;9743   ; la cifra que toca
	inc a			;9746
	ld (0ed17h),a		;9747   ; guarda las cifras que lleva
	dec a			;974a
	ld l,a			;974b
	ld h,000h		;974c
	ex de,hl			;974e
	ld hl,00006h		;974f
	add hl,sp			;9752   ; en la pila
	add hl,de			;9753   ; en la pila
	ld (hl),b			;9754
	pop hl			;9755
	ld de,0000ah		;9756   ; y otra vez, por el cociente
	call divide_16		;9759   ; HL entre DE sin signo: el cociente en HL y el resto en DE
	ld a,l			;975c
	sub 001h		;975d   ; mientras no llegue a cero
	ld a,h			;975f
	sbc a,000h		;9760
	jp nc,otra_cifra		;9762
	pop af			;9765
	ld hl,0ed17h		;9766   ; lo que sobra hasta las cifras pedidas
	ld c,(hl)			;9769
	sub c			;976a
	ld l,a			;976b
	pop de			;976c
ceros_delante:
	dec l			;976d   ; los que falten
	ld a,l			;976e
	inc a			;976f
	jp z,da_la_vuelta		;9770
	ld a,030h		;9773
	ld (de),a			;9775
	inc de			;9776
	jp ceros_delante		;9777   ; y otra vuelta
da_la_vuelta:
	dec c			;977a   ; las cifras salieron al reves
	ld a,c			;977b
	inc a			;977c
	jp z,cierra_el_numero		;977d
	ld b,000h		;9780
	ld hl,00000h		;9782
	add hl,sp			;9785   ; desde la pila
	add hl,bc			;9786
	ld a,(hl)			;9787
	ld (de),a			;9788
	inc de			;9789
	jp da_la_vuelta		;978a   ; y otra vuelta
cierra_el_numero:
	xor a			;978d   ; el cero del final
	ld (de),a			;978e
	pop bc			;978f
	pop bc			;9790
	pop bc			;9791
	pop bc			;9792
	pop bc			;9793
	ret			;9794
limpia_la_pantalla:
	ld a,002h		;9795   ; no hace falta: pon_screen2 no mira A
	call pon_screen2		;9797   ; SCREEN 2 en limpio
	ld c,001h		;979a   ; negro
	ld e,001h		;979c
	ld a,00fh		;979e   ; letra blanca
	call pon_colores		;97a0   ; letra A, fondo E y borde C
	ret			;97a3

; ----------------------------------------------------------------------
; DATOS trozos_del_dibujo: Los cuatro trozos de un dibujo de 16 x 16: arriba y
;   abajo, y sus colores
;   0x97a4..0x97ac  (8 bytes)
DATA_trozos_del_dibujo:
	defw 00000h,00100h,02000h,02100h	; 97a4

; ======================================================================
; CODIGO 0x97ac..0x9828  (124 bytes)
; ======================================================================


pinta_un_dibujo:		; El dibujo BC de 16 x 16 en la fila A y la columna E
	ld l,c			;97ac
	ld h,b			;97ad
	push hl			;97ae
	ld b,e			;97af
	ld c,000h		;97b0
	ld l,a			;97b2
	ld h,000h		;97b3   ; la fila, por 256
	add hl,hl			;97b5   ; ocho puntos por caracter
	add hl,hl			;97b6
	add hl,hl			;97b7
	add hl,bc			;97b8
	ex de,hl			;97b9
	xor a			;97ba
	pop hl			;97bb   ; desde el primero
otro_trozo:
	cp 004h		;97bc   ; cuatro
	ret nc			;97be
	ld (0ed18h),hl		;97bf   ; guarda el dibujo de 16 x 16 que se copia
	ld l,a			;97c2
	ld h,000h		;97c3
	add hl,hl			;97c5   ; dos bytes por trozo
	ld bc,097a4h		;97c6   ; a donde va cada uno
	add hl,bc			;97c9
	push af			;97ca
	ld a,(hl)			;97cb   ; los dos bytes de la tabla, en HL
	inc hl			;97cc
	ld h,(hl)			;97cd
	ld l,a			;97ce
	add hl,de			;97cf   ; su direccion en la VRAM
	push hl			;97d0
	ld hl,(0ed18h)		;97d1   ; el dibujo de 16 x 16 que se copia
	ld bc,00010h		;97d4   ; 16 bytes
	ex de,hl			;97d7
	ld (0ed1ah),hl		;97d8   ; guarda a donde va
	ex de,hl			;97db
	pop de			;97dc
	ld (0ed18h),hl		;97dd   ; guarda el dibujo de 16 x 16 que se copia
	call copia_a_vram		;97e0   ; BC bytes de HL (memoria) a DE (VRAM)
	pop af			;97e3
	inc a			;97e4
	ld hl,(0ed18h)		;97e5   ; 16 bytes mas alla
	ld bc,00010h		;97e8   ; 16 mas alla
	add hl,bc			;97eb
	ex de,hl			;97ec
	ld hl,(0ed1ah)		;97ed   ; a donde va
	ex de,hl			;97f0
	jp otro_trozo		;97f1   ; y otra vuelta
pon_un_sprite:		; Sprite A: y C, x E, y en la pila el dibujo y el color
	ld hl,(091f5h)		;97f4
	push de			;97f7
	ex de,hl			;97f8
	ld l,a			;97f9
	ld h,000h		;97fa
	add hl,hl			;97fc   ; cuatro bytes por sprite
	add hl,hl			;97fd
	add hl,de			;97fe
	ld e,c			;97ff   ; el byte
	inc hl			;9800
	ld (0ed1ch),hl		;9801   ; guarda el sprite que se rellena
	dec hl			;9804   ; la y
	call escribe_vram		;9805   ; E, en la direccion HL de la VRAM
	pop de			;9808
	ld hl,(0ed1ch)		;9809   ; el sprite que se rellena
	inc hl			;980c
	push hl			;980d
	dec hl			;980e
	call escribe_vram		;980f   ; la x
	ld hl,00004h		;9812
	add hl,sp			;9815   ; detras de la direccion de vuelta
	ld e,(hl)			;9816
	pop hl			;9817
	inc hl			;9818
	push hl			;9819
	dec hl			;981a
	call escribe_vram		;981b   ; el dibujo
	ld hl,00006h		;981e
	add hl,sp			;9821   ; el color
	ld e,(hl)			;9822
	pop hl			;9823
	call escribe_vram		;9824   ; el ultimo byte
	ret			;9827

; ----------------------------------------------------------------------
; DATOS calle: La calle de la primera pantalla, un caracter por celda: 0xD0
;   cielo, 0xCC y 0xC8 edificios, 0xC0 nada, 0xD4 suelo y 0xC4 la pared de la
;   torre. El 0x68 del final de fila no se ve
;   0x9828..0x98c8  (160 bytes)
DATA_calle:
	defb 0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0c4h,068h	; 9828  ...............h
	defb 0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0d0h,0c4h,068h	; 9838  ...............h
	defb 0cch,0d0h,0d0h,0d0h,0d0h,0cch,0d0h,0d0h,0d0h,0cch,0cch,0d0h,0d0h,0d0h,0c4h,068h	; 9848  ...............h
	defb 0c8h,0cch,0d0h,0cch,0cch,0cch,0d0h,0d0h,0d0h,0cch,0cch,0c8h,0cch,0d0h,0c4h,068h	; 9858  ...............h
	defb 0c8h,0cch,0c8h,0c8h,0cch,0cch,0d0h,0cch,0c8h,0cch,0c8h,0c8h,0c8h,0d0h,0c4h,068h	; 9868  ...............h
	defb 0c8h,0c8h,0c8h,0c8h,0c8h,0c8h,0d0h,0c8h,0c8h,0c8h,0c8h,0c8h,0c8h,0d0h,0c4h,068h	; 9878  ...............h
	defb 0c8h,0c8h,0c8h,0c8h,0c8h,0c8h,0d0h,0c8h,0c8h,0c8h,0c8h,0c8h,0c8h,0d0h,0c4h,068h	; 9888  ...............h
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c4h,068h	; 9898  ...............h
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,068h	; 98a8  ...............h
	defb 0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,0d4h,068h	; 98b8  ...............h

; ======================================================================
; CODIGO 0x98c8..0x9aa3  (475 bytes)
; ======================================================================


pinta_la_calle:
	ld hl,0e06ah		;98c8   ; dos veces la misma direccion
	ld hl,0e06ah		;98cb   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	ld de,000c0h		;98ce   ; 192 celdas
	ld c,09eh		;98d1   ; macizas
	call rellena		;98d3   ; DE bytes de valor C desde HL
	ld a,010h		;98d6
	ld hl,09828h		;98d8   ; desde la fila 1
otra_celda_de_la_calle:
	cp 0b0h		;98db   ; hasta la fila 10
	ret nc			;98dd
	ld (0ed1eh),a		;98de   ; la celda de la calle: 0x10
	push af			;98e1
	ld a,(hl)			;98e2
	inc hl			;98e3
	ld (0ed1fh),hl		;98e4   ; guarda por donde va el mapa de la calle
	ld c,a			;98e7
	push af			;98e8
	ld a,(0ed1eh)		;98e9   ; la celda de la calle
	push af			;98ec
	rrca			;98ed   ; la fila
	rrca			;98ee
	rrca			;98ef
	and 01fh		;98f0
	and 0feh		;98f2
	ld e,a			;98f4   ; dos caracteres por celda
	pop af			;98f5
	and 00fh		;98f6   ; la columna
	add a,a			;98f8
	call pinta_un_bloque		;98f9   ; la pinta
	pop af			;98fc
	pop hl			;98fd
	ld l,h			;98fe
	ld h,l			;98ff
	push hl			;9900
	cp 0c0h		;9901   ; donde no hay nada
	jp nz,celda_siguiente_de_la_calle		;9903
	ld h,000h		;9906   ; su celda
	ld bc,0e06ah		;9908   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	add hl,bc			;990b   ; su celda en el mapa
	ld (hl),03dh		;990c   ; se puede andar
celda_siguiente_de_la_calle:
	pop af			;990e
	inc a			;990f
	ld hl,(0ed1fh)		;9910   ; por donde va el mapa de la calle
	jp otra_celda_de_la_calle		;9913   ; y otra vuelta
pinta_una_letra:		; La letra A en la fila C y la columna E; el color, en la pila
	ld b,c			;9916   ; la fila, por 256
	ld c,000h		;9917
	ld l,e			;9919
	ld h,000h		;991a   ; la columna, por 8
	add hl,hl			;991c   ; por 8
	add hl,hl			;991d
	add hl,hl			;991e
	add hl,bc			;991f   ; mas la fila
	ld e,l			;9920
	ld d,h			;9921
	push hl			;9922
	sub 020h		;9923   ; desde el espacio
	ld l,a			;9925   ; el numero de letra
	ld h,000h		;9926
	add hl,hl			;9928   ; ocho bytes por letra
	add hl,hl			;9929
	add hl,hl			;992a
	ld bc,06b86h		;992b   ; el juego de letras
	add hl,bc			;992e
	ld bc,00008h		;992f   ; ocho bytes
	call copia_a_vram		;9932   ; el dibujo
	ld hl,00004h		;9935   ; el color
	add hl,sp			;9938   ; el color, de la pila
	ld c,(hl)			;9939
	ld hl,(091f1h)		;993a
	pop de			;993d
	add hl,de			;993e
	ld de,00008h		;993f   ; los ocho bytes de la misma tinta
	call rellena_vram		;9942   ; DE bytes de valor C desde HL
	ret			;9945
pinta_un_texto:		; El texto HL, hasta el cero, en la fila C y la columna E; el color, en la pila
	ld a,e			;9946
	ld (0ed23h),a		;9947   ; guarda la columna de la letra
	ld (0ed21h),hl		;994a   ; guarda la letra que toca
otra_letra:
	ld hl,(0ed21h)		;994d   ; la letra que toca
	ld a,(hl)			;9950
	inc hl			;9951
	ld (0ed21h),hl		;9952   ; guarda la letra que toca
	or a			;9955   ; cero: se acabo
	ret z			;9956
	ld hl,00002h		;9957
	add hl,sp			;995a   ; el color, para la letra
	ld l,(hl)			;995b
	push hl			;995c
	push af			;995d
	ld a,(0ed23h)		;995e   ; la columna siguiente
	inc a			;9961
	ld (0ed23h),a		;9962   ; guarda la columna de la letra
	dec a			;9965
	ld e,a			;9966
	pop af			;9967
	ld hl,0ed24h		;9968   ; el color de la letra
	ld (hl),c			;996b
	call pinta_una_letra		;996c   ; la letra A en la fila C y la columna E
	pop bc			;996f   ; fuera los parametros de la pila
	ld hl,0ed24h		;9970   ; el color de la letra
	ld c,(hl)			;9973
	jp otra_letra		;9974   ; y otra vuelta
pinta_un_numero:		; HL con C cifras en la columna E; en la pila, la fila y el color
	push bc			;9977   ; seis bytes para el texto
	push bc			;9978
	push bc			;9979
	ld a,c			;997a
	ld (0ed25h),a		;997b   ; guarda la fila del numero
	ld c,e			;997e
	push hl			;997f
	ld hl,00002h		;9980
	add hl,sp			;9983   ; en la pila
	ex de,hl			;9984
	pop hl			;9985
	call numero_a_texto		;9986   ; a texto
	ld hl,0000ah		;9989
	add hl,sp			;998c   ; en la pila
	ld l,(hl)			;998d
	push hl			;998e
	ld hl,0ed25h		;998f   ; la fila del numero
	ld e,(hl)			;9992   ; la columna
	ld hl,0000ah		;9993
	add hl,sp			;9996   ; en la pila
	ld c,(hl)			;9997   ; la fila
	ld hl,00002h		;9998
	add hl,sp			;999b   ; en la pila
	call pinta_un_texto		;999c   ; el texto HL, hasta el cero, en la fila C y la columna E
	pop bc			;999f   ; fuera los parametros de la pila
	pop bc			;99a0
	pop bc			;99a1
	pop bc			;99a2
	ret			;99a3
pinta_un_bloque:		; El bloque de 2 x 2 caracteres C en la columna A y la fila E del campo
	ld b,c			;99a4
	push bc			;99a5
	ld c,a			;99a6
	pop af			;99a7
	ld hl,(091efh)		;99a8   ; la tabla de nombres
	push hl			;99ab
	ld b,000h		;99ac
	ld l,e			;99ae
	ld h,000h		;99af
	add hl,hl			;99b1   ; 32 por fila
	add hl,hl			;99b2
	add hl,hl			;99b3
	add hl,hl			;99b4
	add hl,hl			;99b5
	add hl,bc			;99b6   ; mas la columna
	ld bc,00041h		;99b7   ; el campo empieza en la fila 2 y la columna 1
	add hl,bc			;99ba
	pop de			;99bb
	add hl,de			;99bc   ; la direccion
	ld e,a			;99bd   ; el byte
	push hl			;99be
	push af			;99bf
	call escribe_vram		;99c0   ; el primero
	pop de			;99c3
	ld e,d			;99c4
	inc e			;99c5   ; el caracter siguiente, al lado
	pop hl			;99c6
	inc hl			;99c7
	push hl			;99c8
	push de			;99c9
	call escribe_vram		;99ca   ; el segundo
	pop de			;99cd
	inc e			;99ce
	pop hl			;99cf
	ld bc,0001fh		;99d0   ; y los otros dos, en la fila de abajo
	add hl,bc			;99d3
	push hl			;99d4
	push de			;99d5
	call escribe_vram		;99d6   ; el tercero
	pop de			;99d9
	inc e			;99da
	pop hl			;99db
	inc hl			;99dc
	call escribe_vram		;99dd   ; el cuarto
	ret			;99e0
sonido_y_espera:		; Un paso del sonido, y cinco vueltas de espera en las que corre los bichos la otra mitad
	call suena		;99e1   ; el sonido va a una nota por vuelta del juego, no con la interrupcion
	xor a			;99e4
otra_espera:
	cp 005h		;99e5   ; cinco
	ret nc			;99e7
	ld hl,0012ch		;99e8   ; 300 vueltas en vacio
	ld (0ed26h),hl		;99eb   ; guarda la espera que queda, contando los bichos que faltan
	push af			;99ee
	xor a			;99ef
otro_bicho_en_la_espera:
	cp 008h		;99f0   ; ocho como mucho
	jp nc,gasta_lo_que_queda		;99f2
	ld hl,0ecf2h		;99f5   ; cuantos bichos hay en la sala
	push af			;99f8
	cp (hl)			;99f9   ; cuantos bichos
	jp nc,siguiente_en_la_espera		;99fa
	ld l,a			;99fd
	ld h,000h		;99fe   ; por 20
	add hl,hl			;9a00   ; por 4
	add hl,hl			;9a01
	ld c,l			;9a02
	ld b,h			;9a03
	add hl,hl			;9a04   ; por 16
	add hl,hl			;9a05
	add hl,bc			;9a06   ; mas 4: por 20
	ld bc,0ec45h		;9a07   ; los bichos y las chispas de la sala, 20 bytes cada uno
	add hl,bc			;9a0a
	ld (0ece5h),hl		;9a0b   ; guarda el bicho que toca
	ld bc,0000ch		;9a0e   ; la fuerza
	add hl,bc			;9a11
	ld a,(hl)			;9a12
	ld (0ecefh),a		;9a13   ; guarda la fuerza del bicho
	or a			;9a16
	jp z,siguiente_en_la_espera		;9a17   ; los que ya no estan
	ld a,(0ec1dh)		;9a1a   ; la cosa 3
	push af			;9a1d
	ld hl,(0ece5h)		;9a1e   ; el bicho que toca
	ld bc,0000ah		;9a21   ; la especie
	add hl,bc			;9a24
	ld l,(hl)			;9a25   ; su especie
	ld h,000h		;9a26
	ld bc,0758eh		;9a28   ; cada cuantas vueltas le toca
	add hl,bc			;9a2b
	ld a,(hl)			;9a2c
	pop bc			;9a2d   ; con la cosa 3, el doble de vueltas
	call por_potencia		;9a2e   ; A por dos, B veces
	ld d,a			;9a31
	ld hl,(0ece5h)		;9a32   ; el bicho que toca
	ld bc,00013h		;9a35
	add hl,bc			;9a38
	inc (hl)			;9a39   ; uno mas
	ld a,(hl)			;9a3a   ; una vuelta mas
	dec a			;9a3b
	cp d			;9a3c
	jp c,siguiente_en_la_espera		;9a3d   ; todavia no
	ld hl,(0ece5h)		;9a40   ; el bicho que toca
	ld bc,00013h		;9a43
	add hl,bc			;9a46
	ld (hl),000h		;9a47
	ld hl,(0ece5h)		;9a49   ; a cero, y le toca
	ld bc,0000ah		;9a4c   ; la especie
	add hl,bc			;9a4f
	ld a,(hl)			;9a50
	cp 010h		;9a51   ; las chispas
	jp c,corre_este		;9a53
	ld a,(0ecefh)		;9a56   ; la fuerza del bicho
	dec a			;9a59   ; solo si han salido
	jp z,corre_este		;9a5a
	ld hl,(0ece5h)		;9a5d   ; el bicho que toca
	ld bc,00006h		;9a60   ; el rumbo
	add hl,bc			;9a63
	ld a,(hl)			;9a64   ; muriendo
	cp 014h		;9a65   ; mira si es otra cosa que 0x14
	jp nz,espera_por_el		;9a67
corre_este:
	ld hl,(0ece5h)		;9a6a   ; el bicho que toca
	call corre_el_bicho		;9a6d   ; la segunda mitad del movimiento, leyendo de la VRAM donde estaba
	jp descuenta_su_tiempo		;9a70
espera_por_el:
	ld hl,(0ed26h)		;9a73   ; la espera que queda, contando los bichos que faltan
	ld bc,00014h		;9a76   ; 20 bytes por bicho
	add hl,bc			;9a79   ; 20 vueltas mas: no se ha corrido
	ld (0ed26h),hl		;9a7a   ; guarda la espera que queda, contando los bichos que faltan
descuenta_su_tiempo:
	ld hl,(0ed26h)		;9a7d   ; la espera que queda, contando los bichos que faltan
	ld bc,0ffd8h		;9a80   ; 40 vueltas menos por bicho: asi tarda casi lo mismo con muchos que con pocos
	add hl,bc			;9a83
	ld (0ed26h),hl		;9a84   ; guarda la espera que queda, contando los bichos que faltan
siguiente_en_la_espera:
	pop af			;9a87
	inc a			;9a88
	jp otro_bicho_en_la_espera		;9a89   ; y otra vuelta
gasta_lo_que_queda:
	ld hl,(0ed26h)		;9a8c   ; la espera que queda, contando los bichos que faltan
	dec hl			;9a8f
	ld (0ed26h),hl		;9a90   ; guarda la espera que queda, contando los bichos que faltan
	inc hl			;9a93
	ex de,hl			;9a94
	ld hl,00000h		;9a95
	call compara_con_signo		;9a98   ; hasta pasar de cero
	jp c,gasta_lo_que_queda		;9a9b
	pop af			;9a9e
	inc a			;9a9f
	jp otra_espera		;9aa0   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS notas: Los periodos del PSG, de semitono en semitono. Las ultimas, a
;   cero
;   0x9aa3..0x9b23  (128 bytes)
DATA_notas:
	defw 006aeh,0064eh,005f4h,0059eh,0054dh,00501h,004b9h,00475h	; 9aa3
	defw 00435h,003f9h,003c0h,0038ah,00357h,00327h,002fah,002cfh	; 9ab3
	defw 002a7h,00281h,0025dh,0023bh,0021bh,001fch,001e0h,001c5h	; 9ac3
	defw 001ach,00194h,0017dh,00168h,00153h,00140h,0012eh,0011dh	; 9ad3
	defw 0010dh,000feh,000f0h,000e2h,000d6h,000cah,000beh,000b4h	; 9ae3
	defw 000aah,000a0h,00097h,0008fh,00087h,0007fh,00078h,00071h	; 9af3
	defw 0006bh,00065h,0005fh,0005ah,00055h,00050h,0004ch,00047h	; 9b03
	defw 00043h,00040h,0003ch,00039h,00035h,00000h,00000h,00000h	; 9b13

; ----------------------------------------------------------------------
; DATOS listas_de_sonido: Un byte por nota: 0 a 0x3E, una nota; 0x3F, fin;
;   0x40 mas n, cuanto dura cada nota; 0x80 mas n, silencio; 0xC0, vuelta a
;   empezar
;   0x9b23..0x9cd3  (432 bytes)
DATA_listas_de_sonido:
	defb 03fh,080h,0c0h,027h,028h,03fh,01eh,01fh,03fh,00bh,00ah,00ah,00ah,03fh,032h,033h	; 9b23  ?..'(?..?....?23
	defb 034h,035h,03fh,03bh,03ch,080h,01fh,024h,028h,02bh,080h,028h,024h,080h,01fh,024h	; 9b33  45?;<..$(+.($..$
	defb 080h,028h,01dh,022h,026h,029h,080h,026h,022h,080h,01dh,022h,080h,026h,01fh,024h	; 9b43  .(."&).&"..".&.$
	defb 028h,02bh,080h,028h,024h,080h,01fh,024h,080h,028h,080h,080h,080h,024h,028h,02bh	; 9b53  (+.($..$.(...$(+
	defb 045h,030h,03fh,027h,028h,080h,01ch,01fh,024h,028h,080h,024h,01fh,080h,01ch,01fh	; 9b63  E0?'(...$(.$....
	defb 080h,024h,01ah,01dh,022h,026h,080h,022h,01dh,080h,01ah,01dh,080h,022h,01ch,01fh	; 9b73  .$.."&."....."..
	defb 024h,028h,080h,024h,01fh,080h,01ch,01fh,080h,024h,080h,080h,080h,01ch,01dh,01ah	; 9b83  $(.$.....$......
	defb 045h,01ch,03fh,01eh,01fh,080h,013h,080h,00ch,015h,080h,00ch,016h,080h,00ch,015h	; 9b93  E.?.............
	defb 080h,00ch,00eh,080h,007h,010h,080h,007h,011h,080h,007h,010h,080h,007h,013h,080h	; 9ba3  ................
	defb 00ch,015h,080h,00ch,016h,080h,00ch,015h,080h,00ch,080h,080h,080h,007h,009h,00bh	; 9bb3  ................
	defb 045h,00ch,03fh,02bh,02ah,02bh,02ch,0c0h,032h,031h,030h,02fh,02eh,03fh,028h,026h	; 9bc3  E.?+*+,.210/.?(&
	defb 028h,029h,028h,028h,026h,026h,024h,026h,028h,026h,024h,023h,021h,020h,050h,021h	; 9bd3  ()((&&$&(&$#! P!
	defb 03fh,024h,023h,024h,026h,021h,021h,023h,023h,021h,021h,023h,023h,021h,021h,01ah	; 9be3  ?$#$&!!##!!##!!.
	defb 01ah,050h,018h,03fh,022h,01fh,01ch,03fh,041h,015h,017h,018h,01dh,01ch,01ah,01ch	; 9bf3  .P.?"..?A.......
	defb 010h,015h,010h,00ch,010h,047h,009h,03fh,041h,005h,081h,011h,00dh,00eh,00fh,00ah	; 9c03  .....G.?A.......
	defb 081h,016h,014h,013h,012h,03fh,041h,024h,083h,024h,085h,029h,081h,029h,083h,03fh	; 9c13  .....?A$.$.).).?
	defb 041h,02dh,083h,02dh,085h,032h,081h,032h,083h,03fh,041h,00ch,028h,018h,00ch,026h	; 9c23  A-.-.2.2.?A.(..&
	defb 015h,016h,024h,018h,024h,015h,016h,024h,026h,016h,018h,00ch,028h,018h,00ch,026h	; 9c33  ..$.$..$&...(..&
	defb 015h,016h,024h,018h,024h,015h,016h,024h,026h,016h,018h,00ch,023h,018h,00ch,021h	; 9c43  ..$.$..$&...#..!
	defb 015h,017h,01fh,018h,01fh,015h,017h,01fh,021h,017h,018h,00ch,023h,018h,00ch,021h	; 9c53  ........!...#..!
	defb 015h,017h,01fh,018h,01fh,015h,017h,01fh,021h,017h,018h,03fh,041h,081h,021h,083h	; 9c63  ........!..?A.!.
	defb 021h,083h,021h,081h,021h,083h,021h,021h,083h,081h,021h,083h,021h,083h,021h,081h	; 9c73  !.!.!.!!..!.!.!.
	defb 021h,083h,021h,021h,083h,081h,01fh,083h,01fh,083h,01fh,081h,01fh,083h,01fh,01fh	; 9c83  !.!!............
	defb 083h,081h,01fh,083h,01fh,083h,01fh,081h,01fh,083h,01fh,01fh,083h,03fh,041h,081h	; 9c93  .............?A.
	defb 01dh,083h,01dh,083h,01dh,081h,01dh,083h,01dh,01dh,083h,081h,01dh,083h,01dh,083h	; 9ca3  ................
	defb 01dh,081h,01dh,083h,01dh,01dh,083h,081h,01ch,083h,01ch,083h,01ch,081h,01ch,083h	; 9cb3  ................
	defb 01ch,01ch,083h,081h,01ch,083h,01ch,083h,01ch,081h,01ch,083h,01ch,01ch,083h,03fh	; 9cc3  ...............?

; ----------------------------------------------------------------------
; DATOS sonidos: Las listas de las tres voces de cada uno de los seis sonidos.
;   Los que no usan la voz 0 o la 1 llevan ahi una lista de relleno que nadie
;   lee
;   0x9cd3..0x9cf7  (36 bytes)
DATA_sonidos:
	defw 09b36h,09b66h,09b96h	; 9cd3
	defw 09bfbh,09be4h,09bd1h	; 9cd9
	defw 09b24h,09b26h,09b29h	; 9cdf
	defw 09b24h,09b2ch,09b31h	; 9ce5
	defw 09b24h,09b24h,09bf7h	; 9ceb
	defw 09b24h,09b24h,09bcbh	; 9cf1

; ----------------------------------------------------------------------
; DATOS musicas: Y las de las dos musicas: andando, y rodando o volando
;   0x9cf7..0x9d03  (12 bytes)
DATA_musicas:
	defw 09c2dh,09c6fh,09ca1h	; 9cf7
	defw 09c0bh,09c19h,09c23h	; 9cfd

; ======================================================================
; CODIGO 0x9d03..0x9f9d  (666 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== SONIDO =====
; El sonido no va en la interrupcion: avanza un paso por cada vuelta del juego.
; ----------------------------------------------------------------------
calla:		; El PSG callado y los tres tonos abiertos
	call calla_psg		;9d03   ; el PSG, como al encender
	ld e,000h		;9d06   ; el valor
	ld a,008h		;9d08   ; el registro
	call escribe_psg		;9d0a   ; E, en el registro A del PSG
	ld e,000h		;9d0d   ; el valor
	ld a,009h		;9d0f   ; el registro
	call escribe_psg		;9d11   ; E, en el registro A del PSG
	ld e,000h		;9d14   ; el valor
	ld a,00ah		;9d16   ; el registro
	call escribe_psg		;9d18   ; E, en el registro A del PSG
	ld e,0b8h		;9d1b   ; las tres voces, solo tono
	ld a,007h		;9d1d   ; el registro
	call escribe_psg		;9d1f   ; E, en el registro A del PSG
	ld a,002h		;9d22   ; las tres
otra_voz_callada:
	or a			;9d24
	jp z,nada_suena		;9d25
	ld l,a			;9d28
	ld h,000h		;9d29   ; el sitio de esa voz
	ld bc,0ed2ah		;9d2b   ; lo que dura cada nota, por voz
	add hl,bc			;9d2e
	ld (hl),000h		;9d2f
	ld l,a			;9d31
	ld h,000h		;9d32
	ld bc,0ed2dh		;9d34   ; lo que le queda
	add hl,bc			;9d37
	ld (hl),000h		;9d38
	dec a			;9d3a
	jp otra_voz_callada		;9d3b   ; y otra vuelta
nada_suena:
	ld a,0ffh		;9d3e
	ld (0ed29h),a		;9d40   ; cual de las dos musicas toca: 0xFF
	ld (0ed28h),a		;9d43   ; lo que suena: 0 a 5 un sonido, 6 la llamada, 7 y 8 las musicas: 0xFF
	xor a			;9d46
	ld (0eb74h),a		;9d47   ; los sonidos pedidos, uno por bit: a cero
	ret			;9d4a
empieza_una_lista:		; La voz A, con la lista DE
	ld l,a			;9d4b
	ld h,000h		;9d4c
	add hl,hl			;9d4e
	ld bc,0ed33h		;9d4f   ; donde vuelve
	add hl,bc			;9d52
	ld (hl),e			;9d53
	inc hl			;9d54
	ld (hl),d			;9d55
	ld l,a			;9d56
	ld h,000h		;9d57
	add hl,hl			;9d59
	ld bc,0ed39h		;9d5a   ; por donde va
	add hl,bc			;9d5d
	ld (hl),e			;9d5e
	inc hl			;9d5f
	ld (hl),d			;9d60
	ld l,a			;9d61
	ld h,000h		;9d62
	ld bc,0ed2ah		;9d64   ; cada nota, un paso
	add hl,bc			;9d67
	ld (hl),000h		;9d68
	ld l,a			;9d6a
	ld h,000h		;9d6b
	ld bc,0ed2dh		;9d6d   ; y empieza ya
	add hl,bc			;9d70
	ld (hl),000h		;9d71
	ret			;9d73
suena:		; Un paso del sonido: que toca, y una nota de cada voz
	ld a,(0ed28h)		;9d74   ; lo que suena: 0 a 5 un sonido, 6 la llamada, 7 y 8 las musicas
	cp 002h		;9d77   ; 0 y 1 no se cortan
	jp c,avanza_las_voces		;9d79
	ld a,(0ec40h)		;9d7c   ; rodando
	or a			;9d7f
	jp nz,la_otra_musica		;9d80
	ld a,(0ec1ch)		;9d83   ; o volando
	or a			;9d86
	jp z,la_musica_de_andar		;9d87
la_otra_musica:
	ld a,001h		;9d8a
	jp mira_la_musica		;9d8c
la_musica_de_andar:
	xor a			;9d8f
mira_la_musica:
	ld l,a			;9d90
	ld a,(0ed29h)		;9d91   ; cual de las dos musicas toca
	cp l			;9d94   ; ya es la que suena
	jp z,mira_los_pedidos		;9d95
	ld a,l			;9d98
	ld (0ed29h),a		;9d99   ; guarda cual de las dos musicas toca
	add a,007h		;9d9c   ; 7 u 8
	ld (0ed28h),a		;9d9e   ; guarda lo que suena: 0 a 5 un sonido, 6 la llamada, 7 y 8 las musicas
	xor a			;9da1
otra_voz_de_la_musica:
	cp 003h		;9da2   ; tres voces
	jp nc,mira_los_pedidos		;9da4
	push hl			;9da7
	ld l,a			;9da8   ; dos bytes por voz
	ld h,000h		;9da9
	add hl,hl			;9dab
	ex de,hl			;9dac
	pop hl			;9dad
	ld h,000h		;9dae
	push hl			;9db0   ; por 6
	add hl,hl			;9db1   ; por seis
	ld c,l			;9db2
	ld b,h			;9db3
	add hl,hl			;9db4   ; dos bytes por direccion
	add hl,bc			;9db5
	ld bc,09cf7h		;9db6   ; sus listas
	add hl,bc			;9db9
	add hl,de			;9dba
	ld e,(hl)			;9dbb   ; la lista
	inc hl			;9dbc
	ld d,(hl)			;9dbd
	push af			;9dbe
	call empieza_una_lista		;9dbf   ; la empieza
	pop af			;9dc2
	inc a			;9dc3
	pop hl			;9dc4
	jp otra_voz_de_la_musica		;9dc5   ; y otra vuelta
mira_los_pedidos:
	ld a,(0eb74h)		;9dc8   ; los sonidos pedidos, uno por bit
	or a			;9dcb   ; mira si es cero
	jp z,mira_la_llamada		;9dcc
	ld e,001h		;9dcf   ; del bit 0 al 5
	ld l,001h		;9dd1
	ld a,l			;9dd3
	ld (0ed3fh),a		;9dd4   ; guarda el sonido que se mira
otro_pedido:
	ld a,l			;9dd7
	cp 007h		;9dd8   ; seis
	jp nc,avanza_las_voces		;9dda
	ld a,(0eb74h)		;9ddd   ; los sonidos pedidos, uno por bit
	and e			;9de0   ; pedido?
	push hl			;9de1
	push de			;9de2
	or a			;9de3
	jp z,pedido_siguiente		;9de4
	ld a,l			;9de7
	dec a			;9de8
	ld (0ed28h),a		;9de9   ; guarda lo que suena: 0 a 5 un sonido, 6 la llamada, 7 y 8 las musicas
	ld a,l			;9dec
	dec a			;9ded   ; si hay varios, gana el de numero mas alto
	rrca			;9dee   ; la mitad: 0 y 1 empiezan por la voz 0; 2 y 3, por la 1; 4 y 5 solo pisan la 2
	and 07fh		;9def
otra_voz_del_sonido:
	cp 003h		;9df1   ; hasta la voz 2
	jp nc,pedido_siguiente		;9df3
	ld l,a			;9df6   ; dos bytes por voz
	ld h,000h		;9df7
	add hl,hl			;9df9
	ex de,hl			;9dfa
	push af			;9dfb
	ld hl,(0ed3fh)		;9dfc   ; cual de los sonidos
	ld a,l			;9dff
	dec a			;9e00
	ld l,a			;9e01
	ld h,000h		;9e02
	add hl,hl			;9e04   ; por seis
	ld c,l			;9e05
	ld b,h			;9e06
	add hl,hl			;9e07   ; dos bytes por direccion
	add hl,bc			;9e08
	ld bc,09cd3h		;9e09   ; sus listas
	add hl,bc			;9e0c
	add hl,de			;9e0d
	ld e,(hl)			;9e0e   ; la lista
	inc hl			;9e0f
	ld d,(hl)			;9e10
	pop af			;9e11
	push af			;9e12
	call empieza_una_lista		;9e13   ; la empieza
	pop af			;9e16
	inc a			;9e17
	jp otra_voz_del_sonido		;9e18   ; y otra vuelta
pedido_siguiente:
	pop de			;9e1b
	ld a,e			;9e1c
	add a,a			;9e1d
	ld e,a			;9e1e
	pop hl			;9e1f
	inc l			;9e20
	ld a,l			;9e21
	ld (0ed3fh),a		;9e22   ; guarda el sonido que se mira
	jp otro_pedido		;9e25   ; y otra vuelta
mira_la_llamada:
	ld a,(0ec2dh)		;9e28   ; si Jean grita
	or a			;9e2b
	jp z,mira_si_ya_no_llama		;9e2c
	ld a,(0ed28h)		;9e2f   ; y suena la musica
	cp 007h		;9e32   ; mira si es menos de 7
	jp c,mira_si_ya_no_llama		;9e34
	ld a,006h		;9e37   ; la llamada
	ld (0ed28h),a		;9e39   ; lo que suena: 0 a 5 un sonido, 6 la llamada, 7 y 8 las musicas: 6
	ld de,09bc6h		;9e3c   ; se queda sonando en la voz 1
	ld a,001h		;9e3f   ; la voz
	call empieza_una_lista		;9e41   ; la voz A, con la lista DE
	jp avanza_las_voces		;9e44
mira_si_ya_no_llama:
	ld a,(0ec2dh)		;9e47   ; si esta llamando a Picot
	or a			;9e4a   ; mira si es cero
	jp nz,avanza_las_voces		;9e4b
	ld bc,09bc6h		;9e4e   ; si la voz 1 sigue con la llamada
	ld hl,(0ed35h)		;9e51   ; la lista de la voz 1
	ld a,l			;9e54
	cp c			;9e55
	jp nz,callan_la_llamada		;9e56
	ld a,h			;9e59
	cp b			;9e5a
callan_la_llamada:
	jp nz,avanza_las_voces		;9e5b
	ld a,0ffh		;9e5e
	ld (0ed28h),a		;9e60   ; lo que suena: 0 a 5 un sonido, 6 la llamada, 7 y 8 las musicas: 0xFF
	ld de,09b24h		;9e63   ; una lista vacia
	ld a,001h		;9e66   ; la voz
	call empieza_una_lista		;9e68   ; la voz A, con la lista DE
avanza_las_voces:
	xor a			;9e6b
	ld (0eb74h),a		;9e6c   ; los sonidos pedidos, uno por bit: a cero
	xor a			;9e6f
	call avanza_una_voz		;9e70   ; la voz 0
	or a			;9e73
	jp nz,las_otras_dos		;9e74
	ld a,0ffh		;9e77   ; al acabar, la musica empieza otra vez. Un sonido le quita una o dos voces, que no vuelven hasta entonces
	ld (0ed29h),a		;9e79   ; cual de las dos musicas toca: 0xFF
las_otras_dos:
	ld a,001h		;9e7c
	call avanza_una_voz		;9e7e   ; un paso de la voz A: 0 si su lista se ha acabado
	ld a,002h		;9e81
	call avanza_una_voz		;9e83   ; un paso de la voz A: 0 si su lista se ha acabado
	or a			;9e86
	ret nz			;9e87
	ld a,0ffh		;9e88
	ld (0ed28h),a		;9e8a   ; lo que suena: 0 a 5 un sonido, 6 la llamada, 7 y 8 las musicas: 0xFF
	ret			;9e8d
avanza_una_voz:		; Un paso de la voz A: 0 si su lista se ha acabado
	ld (0ed40h),a		;9e8e   ; la voz: 0xFF
	ld c,a			;9e91
	ld b,000h		;9e92
	ld hl,0ed2dh		;9e94   ; lo que le queda a la nota, por voz
	add hl,bc			;9e97
	ld (0ed41h),hl		;9e98   ; guarda lo que le queda a la nota de esa voz
	ld a,(hl)			;9e9b
	or a			;9e9c   ; le toca nota nueva
	jp z,lee_la_lista		;9e9d
	ld a,(hl)			;9ea0
	inc a			;9ea1   ; 255: ya acabo
	jp z,sigue_la_nota		;9ea2
	dec (hl)			;9ea5   ; un paso menos
sigue_la_nota:
	ld a,001h		;9ea6   ; devuelve 1
	ret			;9ea8
lee_la_lista:
	ld hl,(0ed40h)		;9ea9   ; la voz
	ld h,000h		;9eac
	push hl			;9eae   ; dos bytes por voz
	add hl,hl			;9eaf
	ld bc,0ed39h		;9eb0   ; por donde va la lista de cada voz
	add hl,bc			;9eb3
	ld a,(hl)			;9eb4   ; la direccion
	inc hl			;9eb5
	ld h,(hl)			;9eb6
	ld l,a			;9eb7
	ld a,(hl)			;9eb8
	push af			;9eb9
	and 03fh		;9eba   ; el valor
	ld e,a			;9ebc
	pop af			;9ebd
	rlca			;9ebe   ; los dos bits altos: que es
	rlca			;9ebf
	and 003h		;9ec0   ; los dos bits bajos
	pop hl			;9ec2
	cp 003h		;9ec3   ; 0xC0: vuelve al principio
	jp nz,mira_la_duracion		;9ec5
	ld h,000h		;9ec8   ; dos bytes por voz
	ld a,l			;9eca
	add hl,hl			;9ecb
	ld bc,0ed33h		;9ecc   ; el principio de la lista de cada voz
	add hl,bc			;9ecf
	ld e,(hl)			;9ed0   ; el principio
	inc hl			;9ed1
	ld d,(hl)			;9ed2
	ld l,a			;9ed3
	ld h,000h		;9ed4
	add hl,hl			;9ed6   ; dos bytes por voz
	ld bc,0ed39h		;9ed7   ; por donde va la lista de cada voz
	add hl,bc			;9eda
	ld (hl),e			;9edb   ; desde ahi otra vez
	inc hl			;9edc
	ld (hl),d			;9edd
	jp lee_la_lista		;9ede   ; y otra vuelta
mira_la_duracion:
	cp 001h		;9ee1   ; 0x40: cuanto dura cada nota
	jp nz,mira_la_nota		;9ee3
	ld h,000h		;9ee6
	push hl			;9ee8   ; el sitio de esa voz
	ld bc,0ed2ah		;9ee9   ; lo que dura cada nota, por voz
	add hl,bc			;9eec
	ld (hl),e			;9eed   ; la duracion
	pop hl			;9eee
	ld h,000h		;9eef   ; dos bytes por voz
	add hl,hl			;9ef1
	ld bc,0ed39h		;9ef2   ; por donde va la lista de cada voz
	add hl,bc			;9ef5
	ld e,(hl)			;9ef6   ; el byte siguiente
	inc hl			;9ef7
	ld d,(hl)			;9ef8
	inc de			;9ef9
	ld (hl),d			;9efa
	dec hl			;9efb
	ld (hl),e			;9efc
	jp lee_la_lista		;9efd   ; y otra vuelta
mira_la_nota:
	or a			;9f00
	jp nz,silencio		;9f01
	ld a,e			;9f04
	cp 03fh		;9f05   ; 0x3F: fin
	jp nz,toca_la_nota		;9f07
	ld a,l			;9f0a   ; el registro
	add a,008h		;9f0b   ; y volumen a cero
	ld e,000h		;9f0d   ; el valor
	call escribe_psg		;9f0f   ; E, en el registro A del PSG
	ld a,0ffh		;9f12   ; 255: esta voz ya no suena
	ld hl,(0ed41h)		;9f14   ; lo que le queda a la nota de esa voz
	ld (hl),a			;9f17
	xor a			;9f18   ; devuelve 0
	ret			;9f19
toca_la_nota:
	ld h,000h		;9f1a
	push hl			;9f1c
	ld bc,0ed30h		;9f1d   ; la nota de cada voz
	add hl,bc			;9f20
	ld (hl),e			;9f21
	pop hl			;9f22
	ld h,000h		;9f23
	push hl			;9f25   ; dos bytes por voz
	add hl,hl			;9f26
	ld bc,0ed39h		;9f27   ; por donde va la lista de cada voz
	add hl,bc			;9f2a
	ld e,(hl)			;9f2b   ; los dos bytes de la tabla
	inc hl			;9f2c
	ld d,(hl)			;9f2d
	inc de			;9f2e   ; el byte siguiente
	ld (hl),d			;9f2f
	dec hl			;9f30
	ld (hl),e			;9f31
	pop hl			;9f32
	ld h,000h		;9f33
	push hl			;9f35
	ld bc,0ed2ah		;9f36   ; lo que dura cada nota, por voz
	add hl,bc			;9f39   ; el sitio de esa voz
	ld a,(hl)			;9f3a
	ld hl,(0ed41h)		;9f3b   ; lo que le queda a la nota de esa voz
	ld (hl),a			;9f3e   ; lo que dura
	pop hl			;9f3f
	ld h,000h		;9f40
	ld a,l			;9f42
	ld (0ed40h),a		;9f43   ; guarda la voz
	push hl			;9f46
	ld bc,0ed30h		;9f47   ; la nota de cada voz
	add hl,bc			;9f4a
	ld l,(hl)			;9f4b
	ld h,000h		;9f4c
	add hl,hl			;9f4e   ; dos bytes por nota
	ld bc,09aa3h		;9f4f   ; el periodo
	add hl,bc			;9f52
	ld e,(hl)			;9f53   ; los dos bytes de la tabla
	inc hl			;9f54
	ld d,(hl)			;9f55
	push de			;9f56
	ld a,(0ed40h)		;9f57   ; dos registros por voz
	ld (0ed40h),a		;9f5a   ; guarda la voz
	add a,a			;9f5d
	call escribe_psg		;9f5e   ; el registro bajo de esa voz
	pop de			;9f61
	ld e,d			;9f62   ; la parte alta del periodo
	ld a,(0ed40h)		;9f63   ; la voz
	add a,a			;9f66
	inc a			;9f67
	call escribe_psg		;9f68   ; y el alto
	dec sp			;9f6b
	pop af			;9f6c
	inc sp			;9f6d
	add a,008h		;9f6e
	ld e,00fh		;9f70   ; siempre a todo volumen: no hay envolvente
	call escribe_psg		;9f72   ; E, en el registro A del PSG
	ld a,001h		;9f75   ; devuelve 1
	ret			;9f77
silencio:
	cp 002h		;9f78   ; 0x80: silencio
	ret nz			;9f7a
	push hl			;9f7b
	ld a,e			;9f7c   ; lo que dura el silencio
	ld hl,(0ed41h)		;9f7d   ; lo que le queda a la nota de esa voz
	ld (hl),a			;9f80
	pop hl			;9f81
	ld a,l			;9f82   ; el registro
	add a,008h		;9f83
	ld e,000h		;9f85   ; volumen a cero
	push hl			;9f87
	call escribe_psg		;9f88   ; E, en el registro A del PSG
	pop hl			;9f8b
	ld h,000h		;9f8c
	add hl,hl			;9f8e   ; dos bytes por voz
	ld bc,0ed39h		;9f8f   ; por donde va la lista de cada voz
	add hl,bc			;9f92
	ld e,(hl)			;9f93   ; los dos bytes de la tabla
	inc hl			;9f94
	ld d,(hl)			;9f95   ; el byte siguiente
	inc de			;9f96
	ld (hl),d			;9f97
	dec hl			;9f98
	ld (hl),e			;9f99
	ld a,001h		;9f9a   ; devuelve 1
	ret			;9f9c

; ----------------------------------------------------------------------
; DATOS bloques_de_la_calle: Los seis dibujos de la calle; el primero, 0xE12A,
;   es memoria a cero
;   0x9f9d..0x9fa9  (12 bytes)
DATA_bloques_de_la_calle:
	defw 0e12ah,0878ch,0880ch,0884ch,088cch,0888ch	; 9f9d

; ======================================================================
; CODIGO 0x9fa9..0xa194  (491 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== DIBUJOS A LA VRAM =====
; ----------------------------------------------------------------------
carga_los_dibujos:		; Lo que no cambia de una sala a otra
	ld bc,00020h		;9fa9
	ld de,03880h		;9fac
	ld hl,0bd6eh		;9faf   ; los dos estallidos
	call copia_a_vram		;9fb2   ; BC bytes de HL (memoria) a DE (VRAM)
	ld bc,00020h		;9fb5
	ld de,038a0h		;9fb8
	ld hl,0bd8eh		;9fbb   ; estallido 2
	call copia_a_vram		;9fbe   ; BC bytes de HL (memoria) a DE (VRAM)
	ld l,000h		;9fc1   ; seis bloques, desde el caracter 0xC0
	ld e,0c0h		;9fc3
otro_bloque_de_la_calle:
	ld a,l			;9fc5
	cp 006h		;9fc6
	jp nc,rejas_y_sprites		;9fc8
	push de			;9fcb
	push hl			;9fcc
	ld h,000h		;9fcd
	add hl,hl			;9fcf   ; dos bytes por bloque
	ld bc,09f9dh		;9fd0   ; los seis dibujos de la calle
	add hl,bc			;9fd3
	ld a,(hl)			;9fd4   ; los dos bytes de la tabla, en HL
	inc hl			;9fd5
	ld h,(hl)			;9fd6
	ld l,a			;9fd7
	call carga_un_bloque		;9fd8   ; lo carga
	pop hl			;9fdb
	inc l			;9fdc
	dec sp			;9fdd
	pop af			;9fde
	inc sp			;9fdf
	add a,004h		;9fe0   ; cuatro caracteres por bloque
	ld e,a			;9fe2
	jp otro_bloque_de_la_calle		;9fe3   ; y otra vuelta
rejas_y_sprites:
	ld e,0fch		;9fe6   ; la reja cerrada
	ld hl,0874ah		;9fe8   ; bloque 24
	call carga_un_bloque		;9feb   ; el bloque HL (32 bytes de dibujo y sus colores) desde el caracter E, en los tres tercios
	ld e,0f8h		;9fee   ; y la abierta
	ld hl,0876bh		;9ff0   ; bloque 25
	call carga_un_bloque		;9ff3   ; el bloque HL (32 bytes de dibujo y sus colores) desde el caracter E, en los tres tercios
	xor a			;9ff6
	ld l,000h		;9ff7
sprites_de_jean_y_picot:		; Las dos tablas, con los colores
	cp 002h		;9ff9
	jp nc,sprites_de_los_bichos		;9ffb
	ld c,00bh		;9ffe   ; amarillo claro
	push af			;a000   ; el color, en la pila
	push bc			;a001
	ld c,000h		;a002
	push bc			;a004   ; y el dibujo
	ld a,l			;a005
	ld e,000h		;a006
	push af			;a008
	ld a,c			;a009
	ld (0ed45h),a		;a00a   ; guarda su dibujo
	pop af			;a00d
	ld c,0bfh		;a00e   ; y 191: fuera del campo
	push af			;a010
	ld a,l			;a011
	ld (0ed44h),a		;a012   ; guarda el sprite que se colorea
	pop af			;a015
	call pon_un_sprite		;a016   ; sprite A: y C, x E, y en la pila el dibujo y el color
	pop bc			;a019   ; fuera los parametros de la pila
	pop bc			;a01a
	ld c,005h		;a01b   ; azul: Jean lleva estos dos
	push bc			;a01d   ; el color
	ld a,(0ed45h)		;a01e   ; el dibujo siguiente
	add a,004h		;a021
	ld c,a			;a023
	push bc			;a024
	ld (0ed45h),a		;a025   ; guarda su dibujo
	ld a,(0ed44h)		;a028   ; el sprite que se colorea
	inc a			;a02b   ; el sprite siguiente
	ld e,000h		;a02c   ; la x
	ld c,0bfh		;a02e   ; la y
	ld (0ed44h),a		;a030   ; guarda el sprite que se colorea
	call pon_un_sprite		;a033   ; sprite A: y C, x E, y en la pila el dibujo y el color
	pop bc			;a036   ; fuera los parametros de la pila
	pop bc			;a037
	ld c,00fh		;a038   ; blanco: los ojos de Picot
	push bc			;a03a   ; el color
	ld a,(0ed45h)		;a03b   ; el dibujo siguiente
	add a,004h		;a03e
	ld c,a			;a040
	push bc			;a041
	ld (0ed45h),a		;a042   ; guarda su dibujo
	ld a,(0ed44h)		;a045   ; el sprite que se colorea
	inc a			;a048
	ld e,000h		;a049   ; la x
	ld c,0bfh		;a04b   ; la y
	ld (0ed44h),a		;a04d   ; guarda el sprite que se colorea
	call pon_un_sprite		;a050   ; sprite A: y C, x E, y en la pila el dibujo y el color
	pop bc			;a053   ; fuera los parametros de la pila
	pop bc			;a054
	ld c,007h		;a055   ; cian: el cuerpo, que cambia con el nivel
	push bc			;a057   ; el color
	ld a,(0ed45h)		;a058   ; el dibujo siguiente
	add a,004h		;a05b
	ld (0ed45h),a		;a05d   ; guarda su dibujo
	ld c,a			;a060
	push bc			;a061
	ld a,(0ed44h)		;a062   ; el sprite que se colorea
	inc a			;a065
	ld e,000h		;a066   ; la x
	ld c,0bfh		;a068   ; la y
	call pon_un_sprite		;a06a   ; sprite A: y C, x E, y en la pila el dibujo y el color
	pop bc			;a06d   ; fuera los parametros de la pila
	pop bc			;a06e
	pop af			;a06f
	inc a			;a070
	ld l,028h		;a071   ; los mismos en la segunda tabla
	jp sprites_de_jean_y_picot		;a073   ; y otra vuelta
sprites_de_los_bichos:
	xor a			;a076
	ld l,004h		;a077
otro_sprite_de_bicho:
	cp 008h		;a079   ; ocho bichos
	jp nc,sprites_del_grito		;a07b
	ld c,000h		;a07e   ; sin color: lo pone cada sala
	push hl			;a080
	push af			;a081
	push bc			;a082
	ld a,(0ed45h)		;a083   ; su dibujo
	ld c,a			;a086
	push bc			;a087
	ld (0ed45h),a		;a088   ; guarda su dibujo
	ld a,l			;a08b
	ld e,0ffh		;a08c   ; x 255
	ld c,0bfh		;a08e
	push af			;a090
	ld a,l			;a091   ; su sitio en las dos tablas
	ld (0ed44h),a		;a092   ; guarda el sprite que se colorea
	pop af			;a095
	call pon_un_sprite		;a096   ; sprite A: y C, x E, y en la pila el dibujo y el color
	pop bc			;a099   ; fuera los parametros de la pila
	pop bc			;a09a
	ld c,000h		;a09b
	push bc			;a09d
	ld hl,0ed45h		;a09e   ; el mismo dibujo
	ld c,(hl)			;a0a1
	push bc			;a0a2
	ld a,02bh		;a0a3   ; cual
	ld hl,(0ed44h)		;a0a5   ; 43 menos el sprite
	sub l			;a0a8
	ld e,0ffh		;a0a9   ; la x
	ld c,0bfh		;a0ab   ; la y
	call pon_un_sprite		;a0ad   ; sprite A: y C, x E, y en la pila el dibujo y el color
	pop bc			;a0b0   ; fuera los parametros de la pila
	pop bc			;a0b1
	pop af			;a0b2
	ld l,a			;a0b3
	ld h,000h		;a0b4
	add hl,hl			;a0b6   ; por 4
	add hl,hl			;a0b7
	ld c,l			;a0b8
	ld b,h			;a0b9
	add hl,hl			;a0ba   ; por 4
	add hl,hl			;a0bb
	add hl,bc			;a0bc   ; mas 4: por 20
	ld bc,0ec55h		;a0bd
	add hl,bc			;a0c0
	ld (hl),a			;a0c1   ; su numero
	inc a			;a0c2
	pop hl			;a0c3
	inc l			;a0c4
	jp otro_sprite_de_bicho		;a0c5   ; y otra vuelta
sprites_del_grito:
	ld c,00fh		;a0c8   ; blanco
	push bc			;a0ca
	ld c,01ch		;a0cb
	push bc			;a0cd
	ld c,0bfh		;a0ce   ; la y
	ld e,000h		;a0d0   ; la x
	ld a,00ch		;a0d2   ; el sprite 12
	call pon_un_sprite		;a0d4   ; sprite A: y C, x E, y en la pila el dibujo y el color
	pop bc			;a0d7   ; fuera los parametros de la pila
	pop bc			;a0d8
	ld c,008h		;a0d9   ; rojo en la segunda tabla: parpadea entre los dos
	push bc			;a0db
	ld c,01ch		;a0dc
	push bc			;a0de
	ld c,0bfh		;a0df   ; la y
	ld e,000h		;a0e1   ; la x
	ld a,034h		;a0e3   ; cual
	call pon_un_sprite		;a0e5   ; sprite A: y C, x E, y en la pila el dibujo y el color
	pop bc			;a0e8   ; fuera los parametros de la pila
	pop bc			;a0e9
	ld bc,00020h		;a0ea   ; el dibujo del grito
	ld de,038e0h		;a0ed
	ld hl,0715eh		;a0f0   ; el bocadillo de Jean cuando llama
	call copia_a_vram		;a0f3   ; BC bytes de HL (memoria) a DE (VRAM)
	ld a,036h		;a0f6   ; la primera tabla de sprites
	ld (0ed43h),a		;a0f8   ; el registro 5 del VDP: 0x36 o 0x37: 0x36
	xor a			;a0fb
otro_espejo:		; Cuarenta dibujos dobles, dados la vuelta en RAM
	cp 028h		;a0fc   ; cuarenta
	ret nc			;a0fe
	ld l,a			;a0ff
	ld h,000h		;a100
	add hl,hl			;a102   ; dos bytes por direccion
	ld bc,071ceh		;a103   ; a donde va
	add hl,bc			;a106   ; dos bytes por dibujo
	push af			;a107
	ld e,(hl)			;a108   ; los dos bytes de la tabla
	inc hl			;a109
	ld d,(hl)			;a10a
	ld l,a			;a10b
	ld h,000h		;a10c
	add hl,hl			;a10e   ; dos bytes por direccion
	ld bc,0717eh		;a10f   ; de donde sale
	add hl,bc			;a112   ; dos bytes por dibujo
	ld a,(hl)			;a113   ; los dos bytes de la tabla, en HL
	inc hl			;a114
	ld h,(hl)			;a115
	ld l,a			;a116
	ld bc,00040h		;a117   ; 64 bytes
	push de			;a11a   ; a la RAM
	call copia		;a11b   ; BC bytes de HL a DE
	pop hl			;a11e
	push hl			;a11f
	call da_la_vuelta_al_sprite		;a120   ; los dos sprites de cada uno
	pop hl			;a123
	ld bc,00020h		;a124
	add hl,bc			;a127
	call da_la_vuelta_al_sprite		;a128   ; los 32 bytes de HL, en espejo
	pop af			;a12b
	inc a			;a12c
	jp otro_espejo		;a12d   ; y otra vuelta
carga_sprite_y_espejo:		; El dibujo HL en el sprite E, y su espejo C dibujos mas alla
	ld (0ed46h),hl		;a130   ; guarda el dibujo que se copia en espejo
	ld hl,0ffe0h		;a133   ; 32 bytes de pila
	add hl,sp			;a136   ; en la pila
	ld sp,hl			;a137
	ld hl,(0ed46h)		;a138   ; el dibujo que se copia en espejo
	push hl			;a13b
	ld hl,00002h		;a13c
	add hl,sp			;a13f   ; en la pila
	ld a,c			;a140
	ld (0ed49h),a		;a141   ; guarda cuantos sprites mas alla va el espejo
	ld bc,00020h		;a144
	ld a,e			;a147   ; el sprite, a A
	ld (0ed48h),a		;a148   ; guarda el sprite donde va
	ex de,hl			;a14b
	pop hl			;a14c
	call copia		;a14d   ; una copia
	ld hl,(091f7h)		;a150   ; los dibujos de los sprites
	ex de,hl			;a153
	ld hl,(0ed48h)		;a154   ; el sprite donde va
	ld h,000h		;a157
	push hl			;a159
	add hl,hl			;a15a   ; ocho bytes por dibujo
	add hl,hl			;a15b
	add hl,hl			;a15c
	add hl,de			;a15d
	ex de,hl			;a15e
	ld bc,00020h		;a15f
	ld hl,00002h		;a162
	add hl,sp			;a165   ; en la pila
	call copia_a_vram		;a166   ; el directo
	ld hl,00002h		;a169
	add hl,sp			;a16c   ; en la pila
	call da_la_vuelta_al_sprite		;a16d   ; le da la vuelta
	ld hl,(091f7h)		;a170
	ex de,hl			;a173
	dec sp			;a174
	pop af			;a175
	inc sp			;a176
	ld hl,0ed49h		;a177   ; cuantos sprites mas alla va el espejo
	ld c,(hl)			;a17a
	add a,c			;a17b   ; mas alla
	ld l,a			;a17c
	ld h,000h		;a17d
	add hl,hl			;a17f   ; ocho bytes por dibujo
	add hl,hl			;a180
	add hl,hl			;a181
	add hl,de			;a182
	ex de,hl			;a183
	ld bc,00020h		;a184
	ld hl,00000h		;a187
	add hl,sp			;a18a   ; en la pila
	call copia_a_vram		;a18b   ; y el espejo
	ld hl,00020h		;a18e
	add hl,sp			;a191   ; en la pila
	ld sp,hl			;a192
	ret			;a193

; ----------------------------------------------------------------------
; DATOS colores_de_los_bichos: Veinte colores para las chispas y quince para
;   las especies
;   0xa194..0xa1b7  (35 bytes)
DATA_colores_de_los_bichos:
	defb 008h,007h,00ah,006h,00bh,00bh,00ah,00ah,009h,009h,00bh,00eh,007h,007h,00dh,00dh,007h,007h,00dh,00dh	; a194  ....................
	defb 007h,00bh,009h,007h,00ah,00eh,003h,00ah,009h,00fh,00ah,008h,003h,00bh,009h	; a1a8  ...............

; ======================================================================
; CODIGO 0xa1b7..0xa82a  (1651 bytes)
; ======================================================================


carga_los_bichos:		; Los dibujos y el color de la especie de la sala: solo cabe una clase
	ld a,(0e007h)		;a1b7   ; la especie del guardian de la sala, o 15 si no lo hay
	cp 00fh		;a1ba   ; si no la dice la sala
	jp z,L_A1C5		;a1bc
	ld a,(0e007h)		;a1bf   ; la especie del guardian de la sala, o 15 si no lo hay
	jp mira_que_clase_es		;a1c2
L_A1C5:
	ld a,(0e010h)		;a1c5   ; el tercer bloque de la sala, o una especie
	dec a			;a1c8   ; el tercer bloque, si es de los que se mueven
	cp 093h		;a1c9   ; mira si es 0x93 o mas
	jp nc,la_del_segundo_bloque		;a1cb
	ld a,(0e010h)		;a1ce   ; el tercer bloque de la sala, o una especie
	jp mira_que_clase_es		;a1d1
la_del_segundo_bloque:
	ld a,(0e00fh)		;a1d4   ; el segundo bloque de la sala, o una especie
mira_que_clase_es:
	ld (0ed4ch),a		;a1d7   ; guarda la especie de la sala
	cp 080h		;a1da   ; con el bit 7, chispas
	jp nc,colores_de_chispa		;a1dc
	ld hl,00014h		;a1df   ; los colores de las especies van detras de los de las chispas
	jp color_de_la_especie		;a1e2
colores_de_chispa:
	ld hl,00000h		;a1e5
color_de_la_especie:
	push af			;a1e8
	and 07fh		;a1e9
	add a,l			;a1eb
	ld l,a			;a1ec
	ld h,000h		;a1ed
	ld bc,0a194h		;a1ef   ; veinte colores para las chispas y quince para las especies
	add hl,bc			;a1f2
	ld a,(hl)			;a1f3   ; el color
	ld (0ed4ah),a		;a1f4   ; guarda el color de los bichos
	xor a			;a1f7
colorea_otro_sprite:
	cp 008h		;a1f8   ; los ocho bichos
	jp nc,dibujos_de_la_especie		;a1fa
	ld hl,(091f5h)		;a1fd
	ex de,hl			;a200
	ld l,a			;a201
	ld h,000h		;a202
	add hl,hl			;a204   ; por 4
	add hl,hl			;a205
	ld bc,00013h		;a206   ; el color, en el cuarto byte
	add hl,bc			;a209
	add hl,de			;a20a
	push af			;a20b
	push af			;a20c
	ld a,(0ed4ah)		;a20d   ; el color de los bichos
	ld e,a			;a210   ; el byte
	push de			;a211
	call escribe_vram		;a212   ; E, en la direccion HL de la VRAM
	pop de			;a215
	pop hl			;a216
	ld l,h			;a217
	ld h,000h		;a218
	add hl,hl			;a21a   ; cuatro bytes por sprite
	add hl,hl			;a21b
	ld bc,0009fh		;a21c   ; 159 menos el sitio
	ld a,c			;a21f
	sub l			;a220
	ld c,a			;a221
	ld a,b			;a222
	sbc a,h			;a223
	ld b,a			;a224
	ld hl,(091f5h)		;a225
	add hl,bc			;a228
	call escribe_vram		;a229   ; E, en la direccion HL de la VRAM
	pop af			;a22c
	inc a			;a22d
	jp colorea_otro_sprite		;a22e   ; y otra vuelta
dibujos_de_la_especie:
	pop hl			;a231
	ld l,h			;a232
	ld a,l			;a233
	cp 080h		;a234
	jp nc,dibujos_de_la_chispa		;a236
	ld l,000h		;a239
	ld a,020h		;a23b
otro_dibujo_de_especie:
	ld e,a			;a23d
	ld a,l			;a23e
	cp 006h		;a23f   ; seis
	ret nc			;a241
	ld a,e			;a242
	ld (0ed4bh),a		;a243   ; guarda el sprite que toca
	ld h,000h		;a246
	ld d,e			;a248
	push de			;a249
	push hl			;a24a
	add hl,hl			;a24b
	ex de,hl			;a24c   ; dos bytes por dibujo
	ld hl,(0ed4ch)		;a24d   ; la especie de la sala
	ld h,000h		;a250   ; doce bytes por especie
	add hl,hl			;a252   ; por 4
	add hl,hl			;a253
	ld c,l			;a254   ; por 12
	ld b,h			;a255
	add hl,hl			;a256   ; dos bytes por direccion
	add hl,bc			;a257
	ld bc,072e8h		;a258   ; seis sprites por especie
	add hl,bc			;a25b
	add hl,de			;a25c   ; mas el que toque
	ld e,(hl)			;a25d   ; los dos bytes de la tabla
	inc hl			;a25e
	ld d,(hl)			;a25f   ; los dos bytes
	ld l,e			;a260
	ld h,d			;a261
	ld a,(0ed4bh)		;a262   ; el sprite que toca
	ld e,a			;a265   ; en que sprite
	ld c,018h		;a266   ; y su espejo, seis mas alla
	call carga_sprite_y_espejo		;a268   ; el dibujo HL en el sprite E, y su espejo C dibujos mas alla
	pop hl			;a26b
	inc l			;a26c
	pop af			;a26d
	add a,004h		;a26e   ; el sprite siguiente
	jp otro_dibujo_de_especie		;a270   ; y otra vuelta
dibujos_de_la_chispa:
	ld a,l			;a273
	and 07fh		;a274
	ld l,a			;a276
	ld a,l			;a277
	ld (0ed4ch),a		;a278   ; guarda la especie de la sala
	ld a,l			;a27b
	cp 014h		;a27c   ; las que no lo son
	ret nc			;a27e
	ld l,000h		;a27f
	ld a,040h		;a281
otro_dibujo_de_chispa:
	ld e,a			;a283
	ld a,l			;a284
	cp 002h		;a285   ; dos
	ret nc			;a287
	ld a,e			;a288
	ld (0ed4bh),a		;a289   ; guarda el sprite que toca
	ld h,000h		;a28c
	ld d,e			;a28e
	push de			;a28f
	push hl			;a290
	add hl,hl			;a291
	ex de,hl			;a292   ; dos bytes por dibujo
	ld hl,(0ed4ch)		;a293   ; la especie de la sala
	ld h,000h		;a296   ; cuatro bytes por especie
	add hl,hl			;a298   ; por 4
	add hl,hl			;a299
	ld bc,07298h		;a29a   ; dos sprites por cada una de las veinte chispas
	add hl,bc			;a29d   ; mas el que toque
	add hl,de			;a29e
	ld e,(hl)			;a29f   ; los dos bytes de la tabla
	inc hl			;a2a0   ; los dos bytes
	ld d,(hl)			;a2a1
	ld l,e			;a2a2
	ld h,d			;a2a3
	ld a,(0ed4bh)		;a2a4   ; el sprite que toca
	ld e,a			;a2a7   ; en que sprite
	ld c,008h		;a2a8   ; y su espejo, dos mas alla
	call carga_sprite_y_espejo		;a2aa   ; el dibujo HL en el sprite E, y su espejo C dibujos mas alla
	pop hl			;a2ad
	inc l			;a2ae
	pop af			;a2af
	add a,004h		;a2b0   ; el sprite siguiente
	jp otro_dibujo_de_chispa		;a2b2   ; y otra vuelta
carga_los_bloques:		; Los bloques de la sala nueva, desde el caracter 0xE0: los de la vieja siguen en 0xC0 mientras corre
	ld hl,0ffc0h		;a2b5   ; sitio en la pila
	add hl,sp			;a2b8   ; en la pila
	ld sp,hl			;a2b9
	ld e,0e4h		;a2ba   ; el ladrillo
	ld hl,0ec20h		;a2bc   ; el ladrillo de la sala
	ld l,(hl)			;a2bf
	ld h,000h		;a2c0
	add hl,hl			;a2c2   ; dos bytes por bloque
	ld bc,0721eh		;a2c3   ; el dibujo de cada bloque: 0 a 0x1E los de las salas, 0x20 y 0x21 el ladrillo, 0x2D y 0x2E las cajas, 0x32 a 0x39 las cosas
	add hl,bc			;a2c6
	ld a,(hl)			;a2c7   ; los dos bytes de la tabla, en HL
	inc hl			;a2c8
	ld h,(hl)			;a2c9
	ld l,a			;a2ca
	call carga_un_bloque		;a2cb   ; desde el caracter 0xE4
	ld e,0e8h		;a2ce   ; el segundo
	ld a,(0e00fh)		;a2d0   ; el segundo bloque de la sala, o una especie
	and 07fh		;a2d3   ; sin el bit 7
	ld l,a			;a2d5
	ld h,000h		;a2d6
	add hl,hl			;a2d8   ; dos bytes por direccion
	ld bc,0721eh		;a2d9   ; el dibujo de cada bloque: 0 a 0x1E los de las salas, 0x20 y 0x21 el ladrillo, 0x2D y 0x2E las cajas, 0x32 a 0x39 las cosas
	add hl,bc			;a2dc
	ld a,(hl)			;a2dd   ; los dos bytes de la tabla, en HL
	inc hl			;a2de
	ld h,(hl)			;a2df
	ld l,a			;a2e0
	call carga_un_bloque		;a2e1   ; desde el 0xE8
	ld e,0ech		;a2e4   ; y el tercero
	ld a,(0e010h)		;a2e6   ; el tercer bloque de la sala, o una especie
	and 07fh		;a2e9   ; sin el bit 7
	ld l,a			;a2eb
	ld h,000h		;a2ec
	add hl,hl			;a2ee   ; dos bytes por direccion
	ld bc,0721eh		;a2ef   ; el dibujo de cada bloque: 0 a 0x1E los de las salas, 0x20 y 0x21 el ladrillo, 0x2D y 0x2E las cajas, 0x32 a 0x39 las cosas
	add hl,bc			;a2f2
	ld a,(hl)			;a2f3   ; los dos bytes de la tabla, en HL
	inc hl			;a2f4
	ld h,(hl)			;a2f5
	ld l,a			;a2f6
	call carga_un_bloque		;a2f7   ; desde el 0xEC
	ld bc,00040h		;a2fa   ; el fondo, en la pila para cambiarle el color
	ld hl,00000h		;a2fd
	add hl,sp			;a300   ; en la pila
	ex de,hl			;a301
	ld hl,087cch		;a302   ; gris: el techo y el suelo
	call copia		;a305   ; BC bytes de HL a DE
	ld e,0f0h		;a308   ; desde que caracter
	ld hl,00000h		;a30a
	add hl,sp			;a30d   ; en la pila
	call carga_un_bloque		;a30e   ; desde el 0xF0
	ld a,(0e00eh)		;a311   ; el numero de sala JX, o 0 en un piso
	or a			;a314   ; mira si es cero
	jp z,fondo_de_los_pisos		;a315
	ld a,010h		;a318   ; negro en las salas JX
	jp carga_el_fondo		;a31a
fondo_de_los_pisos:
	ld a,0c0h		;a31d   ; verde oscuro en los pisos
carga_el_fondo:
	ld hl,00020h		;a31f   ; el byte 32 es el color
	add hl,sp			;a322   ; en la pila
	ld (hl),a			;a323
	ld e,0e0h		;a324   ; y desde el 0xE0
	ld hl,00000h		;a326
	add hl,sp			;a329   ; en la pila
	call carga_un_bloque		;a32a   ; el bloque HL (32 bytes de dibujo y sus colores) desde el caracter E, en los tres tercios
	ld hl,00040h		;a32d
	add hl,sp			;a330   ; en la pila
	ld sp,hl			;a331
	ret			;a332
cambia_de_juego:		; Copia los caracteres 0xE0-0xFF a 0xC0-0xDF y resta 0x20 a los nombres del campo
	xor a			;a333
otro_tercio:
	cp 003h		;a334   ; los tres tercios
	jp nc,corrige_los_nombres		;a336
	ld l,a			;a339
	ld h,000h		;a33a
	ld h,l			;a33c
	ld l,000h		;a33d
	add hl,hl			;a33f   ; tercio, por 0x800
	add hl,hl			;a340
	add hl,hl			;a341
	ld bc,00600h		;a342   ; los dibujos desde el caracter 0xC0
	add hl,bc			;a345
	ld de,00000h		;a346
	push af			;a349
otro_byte_del_juego:
	ld a,d			;a34a
	cp 001h		;a34b   ; 256 bytes
	jp nc,tercio_siguiente		;a34d
	push hl			;a350
	inc h			;a351   ; 256 bytes mas alla
	ex de,hl			;a352
	ld (0ed4dh),hl		;a353   ; guarda cuantos bytes van
	ex de,hl			;a356
	call lee_vram		;a357   ; el dibujo
	ld e,a			;a35a
	pop hl			;a35b
	push hl			;a35c
	call escribe_vram		;a35d   ; y lo escribe
	pop hl			;a360
	ld (0ed4fh),hl		;a361   ; guarda el byte de la pantalla que toca
	push hl			;a364
	ld bc,02100h		;a365   ; los colores de los de 0xE0
	add hl,bc			;a368
	call lee_vram		;a369   ; y su color
	ld e,a			;a36c
	push de			;a36d
	ld hl,(091f1h)		;a36e
	ex de,hl			;a371
	ld hl,(0ed4fh)		;a372   ; y los de 0xC0
	ex de,hl			;a375
	add hl,de			;a376
	pop de			;a377
	call escribe_vram		;a378   ; E, en la direccion HL de la VRAM
	ld hl,(0ed4dh)		;a37b   ; cuantos bytes van
	ex de,hl			;a37e
	inc de			;a37f
	pop hl			;a380
	inc hl			;a381
	jp otro_byte_del_juego		;a382   ; y otra vuelta
tercio_siguiente:
	pop af			;a385
	inc a			;a386
	jp otro_tercio		;a387   ; y otra vuelta
corrige_los_nombres:
	ld hl,(091efh)		;a38a
	ld bc,00080h		;a38d   ; desde la fila 4
	add hl,bc			;a390
	ld (0ed4fh),hl		;a391   ; guarda el byte de la pantalla que toca
	ld de,00000h		;a394
otro_nombre_del_campo:
	ld a,e			;a397   ; veinte filas
	sub 080h		;a398   ; contra 0x280, en 16 bits
	ld a,d			;a39a
	sbc a,002h		;a39b
	ret nc			;a39d
	ld hl,00001h		;a39e
	add hl,de			;a3a1
	ld a,l			;a3a2
	and 01fh		;a3a3   ; las columnas 0 y 1, no
	ld l,a			;a3a5
	ld h,000h		;a3a6
	push de			;a3a8
	ld a,l			;a3a9
	sub 002h		;a3aa   ; contra 0x2, en 16 bits
	ld a,h			;a3ac
	sbc a,000h		;a3ad
	jp c,nombre_siguiente		;a3af
	ld hl,(0ed4fh)		;a3b2   ; el byte de la pantalla que toca
	push hl			;a3b5
	call lee_vram		;a3b6   ; el nombre
	sub 020h		;a3b9   ; menos 0x20
	ld e,a			;a3bb
	pop hl			;a3bc
	call escribe_vram		;a3bd   ; lo vuelve a poner
nombre_siguiente:
	pop de			;a3c0
	inc de			;a3c1
	ld hl,(0ed4fh)		;a3c2   ; el byte de la pantalla que toca
	inc hl			;a3c5
	ld (0ed4fh),hl		;a3c6   ; guarda el byte de la pantalla que toca
	jp otro_nombre_del_campo		;a3c9   ; y otra vuelta
carga_un_bloque:		; El bloque HL (32 bytes de dibujo y sus colores) desde el caracter E, en los tres tercios
	xor a			;a3cc
otro_tercio_del_bloque:
	cp 003h		;a3cd   ; tres
	ret nc			;a3cf
	push af			;a3d0
	ld a,e			;a3d1
	ld (0ed53h),a		;a3d2   ; guarda el caracter donde va
	pop af			;a3d5
	ld (0ed51h),hl		;a3d6   ; guarda el bloque que se carga
	ld l,a			;a3d9
	ld h,000h		;a3da   ; el tercio
	ld h,l			;a3dc   ; por 0x800
	ld l,000h		;a3dd
	add hl,hl			;a3df   ; por 8
	add hl,hl			;a3e0
	add hl,hl			;a3e1
	push af			;a3e2
	ex de,hl			;a3e3
	push de			;a3e4
	ld hl,0ed53h		;a3e5   ; el caracter donde va
	ld e,(hl)			;a3e8
	ld l,e			;a3e9
	ld h,000h		;a3ea
	add hl,hl			;a3ec   ; ocho bytes por caracter
	add hl,hl			;a3ed
	add hl,hl			;a3ee
	ld a,e			;a3ef
	ld (0ed53h),a		;a3f0   ; guarda el caracter donde va
	pop de			;a3f3
	add hl,de			;a3f4
	ld e,l			;a3f5
	ld d,h			;a3f6
	push hl			;a3f7
	ld hl,(0ed51h)		;a3f8   ; el bloque que se carga
	ld bc,00020h		;a3fb
	push hl			;a3fe
	call copia_a_vram		;a3ff   ; los 32 bytes del dibujo
	pop hl			;a402
	ld (0ed51h),hl		;a403   ; guarda el bloque que se carga
	ld bc,00020h		;a406   ; detras del dibujo, el color
	add hl,bc			;a409
	ld c,(hl)			;a40a   ; los cuatro bits del fondo
	ld a,c			;a40b
	and 00fh		;a40c   ; sin fondo: un solo color para todo
	pop de			;a40e
	ld hl,(0ed51h)		;a40f   ; el bloque que se carga
	or a			;a412
	jp nz,bloque_con_colores		;a413
	ld hl,(091f1h)		;a416
	add hl,de			;a419
	ld de,00020h		;a41a
	call rellena_vram		;a41d   ; 32 bytes iguales
	jp tercio_siguiente_del_bloque		;a420
bloque_con_colores:
	push hl			;a423
	ld hl,(091f1h)		;a424
	add hl,de			;a427
	ex de,hl			;a428
	pop hl			;a429
	ld bc,00020h		;a42a
	add hl,bc			;a42d
	ld bc,00020h		;a42e   ; 32 bytes de color
	call copia_a_vram		;a431   ; BC bytes de HL (memoria) a DE (VRAM)
tercio_siguiente_del_bloque:
	pop af			;a434
	inc a			;a435
	ld hl,(0ed51h)		;a436   ; el bloque que se carga
	push af			;a439
	ld a,(0ed53h)		;a43a   ; el caracter donde va
	ld e,a			;a43d
	pop af			;a43e
	jp otro_tercio_del_bloque		;a43f   ; y otra vuelta
da_la_vuelta_al_sprite:		; Los 32 bytes de HL, en espejo
	ld c,l			;a442   ; en BC, la direccion
	ld b,h			;a443
	ld l,000h		;a444
otra_fila_del_sprite:
	ld a,l			;a446
	cp 010h		;a447   ; dieciseis filas
	ret nc			;a449
	ld a,080h		;a44a   ; desde el punto de la izquierda
	push hl			;a44c
	ld l,c			;a44d
	ld h,b			;a44e
	ld (0ed54h),hl		;a44f   ; guarda la fila del dibujo que se da la vuelta
	pop hl			;a452
	ld c,001h		;a453   ; y desde el de la derecha
	ld e,000h		;a455
	push af			;a457
	ld a,e			;a458
	ld (0ed58h),a		;a459   ; guarda la mitad izquierda
	pop af			;a45c
	push af			;a45d
	ld a,e			;a45e
	ld (0ed57h),a		;a45f   ; guarda la mitad derecha
	pop af			;a462
otro_punto_del_sprite:
	or a			;a463
	jp z,guarda_la_fila		;a464
	ld h,000h		;a467
	push hl			;a469
	ex de,hl			;a46a
	ld hl,(0ed54h)		;a46b   ; la fila del dibujo que se da la vuelta
	ex de,hl			;a46e
	add hl,de			;a46f
	ld (0ed56h),a		;a470   ; guarda el punto de la izquierda
	and (hl)			;a473   ; un punto de la izquierda
	jp z,mira_la_derecha		;a474
	ld a,(0ed57h)		;a477   ; la mitad derecha
	or c			;a47a   ; pasa a la derecha
	ld (0ed57h),a		;a47b   ; lo pone en la mitad derecha
mira_la_derecha:
	dec sp			;a47e
	pop af			;a47f
	inc sp			;a480
	push af			;a481
	add a,010h		;a482
	ld l,a			;a484
	ld h,000h		;a485
	add hl,de			;a487   ; la otra mitad del dibujo
	ld a,c			;a488
	and (hl)			;a489   ; y uno de la derecha
	ld hl,(0ed56h)		;a48a   ; el punto de la izquierda
	or a			;a48d
	jp z,punto_siguiente		;a48e
	ld a,(0ed58h)		;a491   ; la mitad izquierda
	ld e,a			;a494
	ld a,e			;a495   ; lo pone en la mitad izquierda
	or l			;a496   ; a la izquierda
	ld e,a			;a497
	ld a,e			;a498
	ld (0ed58h),a		;a499   ; guarda la mitad izquierda
punto_siguiente:
	ld a,l			;a49c
	rrca			;a49d   ; el punto siguiente
	and 07fh		;a49e
	push af			;a4a0
	ld a,c			;a4a1
	add a,a			;a4a2   ; y el anterior
	ld c,a			;a4a3
	pop af			;a4a4
	pop hl			;a4a5
	ld l,h			;a4a6
	jp otro_punto_del_sprite		;a4a7   ; y otra vuelta
guarda_la_fila:
	ld h,000h		;a4aa
	push hl			;a4ac
	ex de,hl			;a4ad
	ld hl,(0ed54h)		;a4ae   ; la fila del dibujo que se da la vuelta
	ex de,hl			;a4b1
	add hl,de			;a4b2
	ex de,hl			;a4b3
	ld (0ed54h),hl		;a4b4   ; guarda la fila del dibujo que se da la vuelta
	ex de,hl			;a4b7
	ld a,(0ed58h)		;a4b8   ; la mitad izquierda
	ld e,a			;a4bb
	ld (hl),e			;a4bc   ; la mitad izquierda
	pop hl			;a4bd
	ld a,l			;a4be
	add a,010h		;a4bf   ; la otra mitad esta 16 mas alla
	push hl			;a4c1
	ld l,a			;a4c2
	ld h,000h		;a4c3
	push hl			;a4c5
	ld hl,(0ed54h)		;a4c6   ; la fila del dibujo que se da la vuelta
	ld c,l			;a4c9
	ld b,h			;a4ca
	pop hl			;a4cb
	add hl,bc			;a4cc
	ld a,(0ed57h)		;a4cd   ; la mitad derecha
	ld (hl),a			;a4d0   ; la mitad derecha
	pop hl			;a4d1
	inc l			;a4d2
	jp otra_fila_del_sprite		;a4d3   ; y otra vuelta
cambia_la_tabla_de_sprites:		; En cada interrupcion, la otra tabla: 0x1B00 o 0x1B80
	ld e,005h		;a4d6   ; el registro 5
	ld a,(0ed43h)		;a4d8   ; el registro 5 del VDP: 0x36 o 0x37
	xor 001h		;a4db   ; 0x36 y 0x37
	ld (0ed43h),a		;a4dd   ; guarda el registro 5 del VDP: 0x36 o 0x37
	call pon_registro		;a4e0   ; el valor A, en el registro E del VDP
	ret			;a4e3

; ----------------------------------------------------------------------
; ===== CHOQUES =====
; ----------------------------------------------------------------------
toca_a_jean:		; 1 si la x (A) y la y (E) estan a menos de una celda de Jean
	ld (0ed59h),a		;a4e4   ; guarda la x que se compara con Jean
	ld a,e			;a4e7
	ld hl,0ec26h		;a4e8   ; la y de Jean, en cuartos de celda
	sub (hl)			;a4eb   ; menos la y de Jean, en cuartos de celda
	add a,003h		;a4ec
	cp 007h		;a4ee
	jp nc,no_toca_a_jean		;a4f0
	ld a,(0ed59h)		;a4f3   ; la x que se compara con Jean
	ld hl,0ec25h		;a4f6   ; la x de Jean, en cuartos de celda
	sub (hl)			;a4f9   ; menos la x de Jean, en cuartos de celda
	add a,003h		;a4fa
	cp 007h		;a4fc
	jp nc,no_toca_a_jean		;a4fe
	ld a,001h		;a501   ; devuelve 1
	ret			;a503
no_toca_a_jean:
	xor a			;a504   ; devuelve 0
	ret			;a505
toca_a_picot:		; 1 si la x (A) y la y (E) estan a menos de una celda de Picot
	ld (0ed5ah),a		;a506   ; la x que se compara con Picot: a cero
	ld a,e			;a509
	ld hl,0ec33h		;a50a   ; la y de Picot
	sub (hl)			;a50d   ; menos la y de Picot
	add a,003h		;a50e
	cp 007h		;a510
	jp nc,no_toca_a_picot		;a512
	ld a,(0ed5ah)		;a515   ; la x que se compara con Picot
	ld hl,0ec32h		;a518   ; la x de Picot
	sub (hl)			;a51b   ; menos la x de Picot
	add a,003h		;a51c
	cp 007h		;a51e
	jp nc,no_toca_a_picot		;a520
	ld a,001h		;a523   ; devuelve 1
	ret			;a525
no_toca_a_picot:
	xor a			;a526   ; devuelve 0
	ret			;a527
puede_andar:		; 1 si desde la x (E) y la y (C) no hay pared hacia ese lado (A)
	ld l,c			;a528
	ld (0ed5bh),a		;a529   ; hacia donde se mira: a cero
	ld a,e			;a52c
	and 003h		;a52d   ; a mitad de una celda, si
	jp z,L_A535		;a52f
	ld a,001h		;a532   ; devuelve 1
	ret			;a534
L_A535:
	ld a,(0ed5bh)		;a535   ; hacia donde se mira
	dec a			;a538
	jp nz,borde_izquierdo		;a539
	ld a,038h		;a53c   ; el borde de la derecha
	jp mira_si_es_el_borde		;a53e
borde_izquierdo:
	xor a			;a541
mira_si_es_el_borde:
	cp e			;a542
	jp nz,celda_de_al_lado		;a543
	xor a			;a546   ; devuelve 0
	ret			;a547
celda_de_al_lado:
	ld a,e			;a548
	rrca			;a549   ; a celdas
	rrca			;a54a
	and 03fh		;a54b
	ld c,a			;a54d
	ld b,000h		;a54e
	ld e,l			;a550   ; la y
	ld a,l			;a551
	and 0fch		;a552   ; a una celda justa
	add a,a			;a554   ; 16 por fila
	add a,a			;a555
	ld l,a			;a556
	ld h,000h		;a557
	add hl,bc			;a559
	ld a,(0ed5bh)		;a55a   ; hacia donde se mira
	inc a			;a55d   ; la direccion, mas uno
	ld c,a			;a55e
	ld b,000h		;a55f
	add hl,bc			;a561
	ld bc,0e069h		;a562   ; 0xE069: una celda menos, porque se le suma la direccion mas uno
	add hl,bc			;a565
	ld a,(hl)			;a566   ; la de al lado
	and 080h		;a567   ; maciza?
	jp nz,no_puede_andar		;a569
	ld a,e			;a56c
	and 003h		;a56d   ; a mitad de altura, tambien la de abajo
	jp z,si_puede_andar		;a56f
	ld bc,00010h		;a572   ; 16 mas alla
	add hl,bc			;a575   ; la de debajo
	ld a,(hl)			;a576
	and 080h		;a577   ; el bit 7
	jp nz,no_puede_andar		;a579
si_puede_andar:
	ld a,001h		;a57c   ; devuelve 1
	ret			;a57e
no_puede_andar:
	xor a			;a57f   ; devuelve 0
	ret			;a580
choca_con_la_sala:		; 1 si en la x (A) y la y (E) no cabe: pisa una celda maciza
	ld hl,0ed5dh		;a581   ; la y que se mira
	ld (hl),e			;a584
	ld (0ed5ch),a		;a585   ; la x que se mira: a cero
	cp 039h		;a588   ; fuera por la derecha
	jp c,mira_las_celdas		;a58a
	ld a,001h		;a58d   ; devuelve 1
	ret			;a58f
mira_las_celdas:
	rrca			;a590   ; a celdas
	rrca			;a591
	and 03fh		;a592
	ld c,a			;a594
	ld b,000h		;a595
	ld a,e			;a597
	and 0fch		;a598   ; a una celda justa
	add a,a			;a59a   ; por 4
	add a,a			;a59b
	ld l,a			;a59c
	ld h,000h		;a59d
	add hl,bc			;a59f
	ld bc,0e06ah		;a5a0   ; la celda
	add hl,bc			;a5a3   ; su celda en el mapa
	ld c,l			;a5a4
	ld b,h			;a5a5
	ld a,(bc)			;a5a6
	and 080h		;a5a7   ; la primera
	jp nz,si_choca		;a5a9
	ld a,(0ed5ch)		;a5ac   ; la x que se mira
	and 003h		;a5af   ; a caballo de dos columnas
	ld e,a			;a5b1
	inc e			;a5b2
	dec e			;a5b3
	jp z,mira_las_de_abajo		;a5b4
	ld hl,00001h		;a5b7
	add hl,bc			;a5ba
	ld a,(hl)			;a5bb
	and 080h		;a5bc   ; la de la derecha
	jp z,mira_las_de_abajo		;a5be
si_choca:
	ld a,001h		;a5c1   ; devuelve 1
	ret			;a5c3
mira_las_de_abajo:
	ld a,(0ed5dh)		;a5c4   ; la y que se mira
	and 003h		;a5c7   ; a caballo de dos filas
	jp z,no_choca		;a5c9
	ld hl,00010h		;a5cc
	add hl,bc			;a5cf
	ld a,(hl)			;a5d0
	and 080h		;a5d1   ; la de debajo
	jp nz,si_choca_abajo		;a5d3
	inc e			;a5d6
	dec e			;a5d7
	jp z,no_choca		;a5d8
	ld hl,00011h		;a5db
	add hl,bc			;a5de
	ld a,(hl)			;a5df
	and 080h		;a5e0   ; y la cuarta
	jp z,no_choca		;a5e2
si_choca_abajo:
	ld a,001h		;a5e5   ; devuelve 1
	ret			;a5e7
no_choca:
	xor a			;a5e8   ; devuelve 0
	ret			;a5e9
sin_suelo:		; 1 si debajo de la x (A) y la y (E) no hay nada
	ld (0ed5eh),a		;a5ea   ; la x que se mira: a cero
	ld a,e			;a5ed
	and 003h		;a5ee   ; a mitad de una celda, no lo hay
	jp z,mira_la_celda_de_abajo		;a5f0
	ld a,001h		;a5f3   ; devuelve 1
	ret			;a5f5
mira_la_celda_de_abajo:
	ld a,(0ed5eh)		;a5f6   ; la x que se mira
	rrca			;a5f9   ; a celdas
	rrca			;a5fa
	and 03fh		;a5fb
	ld c,a			;a5fd
	ld b,000h		;a5fe
	ld a,e			;a600
	add a,a			;a601   ; 16 por fila
	add a,a			;a602
	ld l,a			;a603
	ld h,000h		;a604
	add hl,bc			;a606
	ld bc,0e07ah		;a607   ; el mapa, una fila mas abajo
	add hl,bc			;a60a
	ld a,(hl)			;a60b
	and 080h		;a60c   ; el bit 7
	jp nz,hay_suelo_debajo		;a60e
	ld a,(0ed5eh)		;a611   ; la x que se mira
	and 003h		;a614   ; a caballo de dos columnas
	jp z,no_hay_suelo		;a616
	inc hl			;a619
	ld a,(hl)			;a61a
	and 080h		;a61b   ; el bit 7
	jp nz,hay_suelo_debajo		;a61d
no_hay_suelo:
	ld a,001h		;a620   ; devuelve 1
	ret			;a622
hay_suelo_debajo:
	xor a			;a623   ; devuelve 0
	ret			;a624
sin_techo:		; 1 si encima de la x (A) y la y (E) no hay nada
	ld (0ed5fh),a		;a625   ; la x que se mira: a cero
	ld a,e			;a628
	and 003h		;a629   ; a mitad de una celda, no lo hay
	jp nz,no_hay_techo		;a62b
	ld a,(0ed5fh)		;a62e   ; la x que se mira
	rrca			;a631   ; a celdas
	rrca			;a632
	and 03fh		;a633
	ld c,a			;a635
	ld b,000h		;a636
	ld a,e			;a638
	add a,a			;a639   ; por 4
	add a,a			;a63a   ; 16 por fila
	ld l,a			;a63b
	ld h,000h		;a63c
	add hl,bc			;a63e
	ld bc,0e05ah		;a63f   ; el mapa, una fila mas arriba
	add hl,bc			;a642
	ld a,(hl)			;a643
	and 080h		;a644   ; el bit 7
	jp nz,hay_techo		;a646
	ld a,(0ed5fh)		;a649   ; la x que se mira
	and 003h		;a64c   ; a caballo de dos columnas
	jp z,no_hay_techo		;a64e
	inc hl			;a651
	ld a,(hl)			;a652
	and 080h		;a653   ; el bit 7
	jp nz,hay_techo		;a655
no_hay_techo:
	ld a,001h		;a658   ; devuelve 1
	ret			;a65a
hay_techo:
	xor a			;a65b   ; devuelve 0
	ret			;a65c
coge_rombo:		; Si Jean pisa un rombo, lo quita: 100 puntos
	ld a,(0ec25h)		;a65d   ; la x de Jean, en cuartos de celda
	inc a			;a660   ; su centro
	inc a			;a661
	rrca			;a662   ; entre 4
	rrca			;a663
	and 03fh		;a664
	ld b,a			;a666
	ld a,(0ec26h)		;a667   ; la y de Jean, en cuartos de celda
	inc a			;a66a
	inc a			;a66b
	rrca			;a66c   ; entre 4
	rrca			;a66d
	and 03fh		;a66e   ; a celdas
	add a,a			;a670   ; 16 por fila
	add a,a			;a671
	add a,a			;a672
	add a,a			;a673
	add a,b			;a674   ; mas la columna
	ld l,a			;a675
	ld h,000h		;a676
	push hl			;a678
	ld bc,0e06ah		;a679   ; su celda
	add hl,bc			;a67c   ; su celda en el mapa
	ld a,(hl)			;a67d
	pop hl			;a67e
	cp 01eh		;a67f   ; 0x1E: un rombo
	ret nz			;a681
	ld h,000h		;a682
	push hl			;a684
	ld bc,0e06ah		;a685   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	add hl,bc			;a688   ; su celda en el mapa
	ld (hl),03ch		;a689   ; hueco
	ld a,004h		;a68b   ; el sonido 2
	ld (0eb74h),a		;a68d   ; los sonidos pedidos, uno por bit: 4
	ld a,(0ec1bh)		;a690   ; el estado de la sala
	or 001h		;a693   ; los que queden no saldran la proxima vez que se entre en la sala
	ld (0ec1bh),a		;a695   ; guarda el estado de la sala
	ld a,001h		;a698   ; cien puntos
	call suma_puntos		;a69a   ; A centenas de puntos, y las vidas que tocan
	pop hl			;a69d
	ld a,l			;a69e   ; la celda, otra vez
	rrca			;a69f   ; entre 16
	rrca			;a6a0
	rrca			;a6a1
	rrca			;a6a2
	and 00fh		;a6a3   ; la fila
	add a,a			;a6a5
	ld e,a			;a6a6   ; la fila
	ld a,l			;a6a7   ; la columna
	and 00fh		;a6a8   ; la columna
	add a,a			;a6aa
	ld c,0c0h		;a6ab   ; lo borra
	call pinta_un_bloque		;a6ad   ; el bloque de 2 x 2 caracteres C en la columna A y la fila E del campo
	ret			;a6b0

; ----------------------------------------------------------------------
; ===== FUERZA =====
; ----------------------------------------------------------------------
suma_a_picot:		; A, con signo, a la fuerza de Picot
	add a,064h		;a6b1   ; por el signo: suma 100
	ld c,a			;a6b3
	ld b,000h		;a6b4
	ld hl,(0ec43h)		;a6b6   ; la fuerza de Picot, hasta 255
	add hl,bc			;a6b9
	ld bc,0ff9ch		;a6ba   ; y resta 100
	add hl,bc			;a6bd
	ld (0ec43h),hl		;a6be   ; guarda la fuerza de Picot, hasta 255
	ld de,000ffh		;a6c1   ; 255 como mucho
	call compara_con_signo		;a6c4   ; HL contra DE, con signo: acarreo si HL es menor
	jp c,mira_si_es_negativa		;a6c7
	ld hl,000ffh		;a6ca
	ld (0ec43h),hl		;a6cd   ; guarda la fuerza de Picot, hasta 255
	jp pinta_su_barra		;a6d0
mira_si_es_negativa:
	ld hl,(0ec43h)		;a6d3   ; la fuerza de Picot, hasta 255
	inc h			;a6d6   ; mira el signo
	dec h			;a6d7
	jp p,pinta_su_barra		;a6d8
	ld hl,00000h		;a6db   ; cero como poco
	ld (0ec43h),hl		;a6de   ; guarda la fuerza de Picot, hasta 255
pinta_su_barra:
	call pinta_a_picot_en_el_marcador		;a6e1   ; su barra, su nivel y su color
	ret			;a6e4
suma_a_jean:		; A, con signo, a la fuerza de Jean. Devuelve la que queda
	ld l,a			;a6e5
	ld a,(0eb70h)		;a6e6   ; la fuerza de Jean, hasta 63
	add a,l			;a6e9
	ld (0eb70h),a		;a6ea   ; guarda la fuerza de Jean, hasta 63
	cp 0c9h		;a6ed   ; por debajo de cero
	jp c,mira_si_sobra		;a6ef
	xor a			;a6f2   ; cero
	ld (0eb70h),a		;a6f3   ; la fuerza de Jean, hasta 63: a cero
mira_si_sobra:
	ld a,(0eb70h)		;a6f6   ; la fuerza de Jean, hasta 63
	cp 073h		;a6f9   ; 115 o mas
	jp c,mira_el_tope		;a6fb
	ld a,(0e008h)		;a6fe   ; las vidas de reserva de Jean
	cp 009h		;a701   ; y menos de nueve vidas
	jp nc,mira_el_tope		;a703
	ld hl,0e008h		;a706   ; las vidas de reserva de Jean
	inc (hl)			;a709   ; una vida
mira_el_tope:
	ld a,(0eb70h)		;a70a   ; la fuerza de Jean, hasta 63
	cp 040h		;a70d   ; 63 como mucho
	jp c,pinta_la_de_jean		;a70f
	ld a,03fh		;a712
	ld (0eb70h),a		;a714   ; la fuerza de Jean, hasta 63: 0x3F
pinta_la_de_jean:
	call pinta_a_jean_en_el_marcador		;a717   ; su barra y sus vidas
	ld a,(0eb70h)		;a71a   ; la fuerza de Jean, hasta 63
	ret			;a71d

; ----------------------------------------------------------------------
; ===== LA COSA =====
; ----------------------------------------------------------------------
toca_la_cosa:		; 1 si la x (A) y la y (E) tocan la cosa por un lado, o por encima o por debajo
	ld (0ed60h),a		;a71e   ; guarda la x que se compara con la cosa
	ld hl,0eb77h		;a721   ; la x de la cosa
	sub (hl)			;a724   ; menos la x de la cosa
	inc a			;a725
	inc a			;a726
	cp 005h		;a727
	jp nc,por_encima		;a729
	ld a,e			;a72c
	ld hl,0eb78h		;a72d   ; la y de la cosa
	sub (hl)			;a730   ; menos la y de la cosa
	add a,004h		;a731
	cp 009h		;a733
	jp c,si_la_toca		;a735
por_encima:
	ld a,(0ed60h)		;a738   ; la x que se compara con la cosa
	ld hl,0eb77h		;a73b   ; la x de la cosa
	sub (hl)			;a73e   ; menos la x de la cosa
	add a,004h		;a73f
	cp 009h		;a741
	jp nc,no_la_toca		;a743
	ld a,e			;a746
	ld hl,0eb78h		;a747   ; la y de la cosa
	sub (hl)			;a74a   ; menos la y de la cosa
	inc a			;a74b
	inc a			;a74c
	cp 005h		;a74d
	jp nc,no_la_toca		;a74f
si_la_toca:
	ld a,001h		;a752   ; devuelve 1
	ret			;a754
no_la_toca:
	xor a			;a755   ; devuelve 0
	ret			;a756
mira_la_cosa:		; Picot abre la caja y Jean coge lo que hay. 1 si era Marie
	ld a,(0ec1bh)		;a757   ; el estado de la sala
	and 080h		;a75a   ; ya se ha cogido, o no hay
	jp z,esta_a_la_vista		;a75c
	xor a			;a75f   ; devuelve 0
	ret			;a760
esta_a_la_vista:
	ld a,(0ec1bh)		;a761   ; el estado de la sala
	and 040h		;a764   ; el bit 6: se ve
	jp z,mira_si_la_abre		;a766
	ld a,(0ec26h)		;a769   ; la y de Jean, en cuartos de celda
	ld e,a			;a76c   ; la y
	ld a,(0ec25h)		;a76d   ; la x de Jean, en cuartos de celda
	call toca_la_cosa		;a770   ; Jean la toca?
	or a			;a773
	jp z,nada_mas		;a774   ; no
	call quita_la_cosa		;a777   ; ya no esta
	ld a,(0eb74h)		;a77a   ; el sonido 2
	or 004h		;a77d
	ld (0eb74h),a		;a77f   ; guarda los sonidos pedidos, uno por bit
	call borra_la_caja		;a782   ; la borra
	ld a,(0eb75h)		;a785   ; la cosa de la sala
	call usa_la_cosa		;a788   ; y hace lo suyo
	ret			;a78b
mira_si_la_abre:
	ld a,(0ec33h)		;a78c   ; la y de Picot
	ld e,a			;a78f   ; la y
	ld a,(0ec32h)		;a790   ; la x de Picot
	call toca_la_cosa		;a793   ; Picot la toca?
	or a			;a796
	jp z,nada_mas		;a797   ; no
	ld a,(0eb74h)		;a79a   ; el sonido 2
	or 004h		;a79d
	ld (0eb74h),a		;a79f   ; guarda los sonidos pedidos, uno por bit
	call borra_la_caja		;a7a2   ; borra la caja
	ld a,(0eb76h)		;a7a5   ; donde esta la cosa: 0 no hay, 1 a 6 trampa, 7 a 13 caja, 14 a la vista, 15 la suelta un bicho
	cp 007h		;a7a8   ; una trampa
	jp nc,la_caja_se_abre		;a7aa
	call quita_la_cosa		;a7ad   ; la cosa no vuelve
	ld a,(0eb75h)		;a7b0   ; en vez de cosa, un bicho de esa especie
	ld hl,(0ece7h)		;a7b3   ; el bicho que guarda la cosa, o 0
	ld bc,0000ah		;a7b6   ; su especie
	add hl,bc			;a7b9
	ld (hl),a			;a7ba
	ld l,a			;a7bb
	ld h,000h		;a7bc
	ld bc,07546h		;a7be   ; su fuerza
	add hl,bc			;a7c1
	ld a,(hl)			;a7c2
	ld hl,(0ece7h)		;a7c3   ; el bicho que guarda la cosa, o 0
	ld bc,0000ch		;a7c6   ; la fuerza
	add hl,bc			;a7c9
	ld (hl),a			;a7ca
	ld hl,(0ece7h)		;a7cb   ; la fuerza de esa especie
	ld bc,0000dh		;a7ce   ; vueltas aturdido
	add hl,bc			;a7d1
	ld (hl),005h		;a7d2   ; aturdido cinco vueltas
	ld hl,(0ece7h)		;a7d4   ; el bicho que guarda la cosa, o 0
	ld bc,0000fh		;a7d7   ; el dibujo
	add hl,bc			;a7da
	ld (hl),0c0h		;a7db
	ld hl,(0ece7h)		;a7dd   ; el dibujo del estallido
	call pinta_el_bicho		;a7e0   ; aparece
	ld hl,00000h		;a7e3
	ld (0ece7h),hl		;a7e6   ; guarda el bicho que guarda la cosa, o 0
	jp nada_mas		;a7e9
la_caja_se_abre:
	call ensena_la_cosa		;a7ec   ; la pone a la vista: Jean ya puede cogerla
nada_mas:
	xor a			;a7ef   ; devuelve 0
	ret			;a7f0
ensena_la_cosa:		; La pone a la vista: Jean ya puede cogerla
	ld a,(0eb75h)		;a7f1   ; la cosa de la sala
	ld (0eb7ah),a		;a7f4   ; guarda que dibujo lleva la cosa
	cp 009h		;a7f7   ; las ocho llaves tienen el mismo dibujo
	jp c,dibujo_de_la_cosa_abierta		;a7f9
	ld a,008h		;a7fc
	ld (0eb7ah),a		;a7fe   ; que dibujo lleva la cosa: 8
dibujo_de_la_cosa_abierta:
	ld a,(0eb7ah)		;a801   ; que dibujo lleva la cosa
	add a,031h		;a804   ; desde el dibujo 0x32
	ld (0eb7ah),a		;a806   ; guarda que dibujo lleva la cosa
	ld a,(0ec1bh)		;a809   ; el estado de la sala
	or 040h		;a80c   ; el bit 6 del estado
	ld (0ec1bh),a		;a80e   ; guarda el estado de la sala
	call pinta_la_caja		;a811
	ret			;a814
quita_la_cosa:		; La celda, vacia, y apuntado que ya se ha cogido
	ld a,(0ec1bh)		;a815   ; el estado de la sala
	or 080h		;a818   ; el bit 7 del estado
	ld (0ec1bh),a		;a81a   ; guarda el estado de la sala
	ld hl,0eb79h		;a81d   ; la celda de la cosa
	ld c,(hl)			;a820
	ld b,000h		;a821
	ld hl,0e06ah		;a823   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	add hl,bc			;a826
	ld (hl),03ch		;a827   ; hueco
	ret			;a829

; ----------------------------------------------------------------------
; DATOS aspecto_de_las_cajas: Dos dibujos propios y cuatro que son el
;   ladrillo, el fondo, el segundo bloque y el tercero de la sala: esas no se
;   distinguen
;   0xa82a..0xa830  (6 bytes)
DATA_aspecto_de_las_cajas:
	defb 02dh,02eh,0c4h,0c0h,0c8h,0cch	; a82a

; ======================================================================
; CODIGO 0xa830..0xa895  (101 bytes)
; ======================================================================


pinta_la_caja:
	ld c,000h		;a830
	ld a,(0eb7ah)		;a832   ; que dibujo lleva la cosa
	cp 006h		;a835   ; los seis aspectos de la caja
	jp nc,mira_si_lleva_dibujo		;a837
	ld hl,0eb7ah		;a83a   ; que dibujo lleva la cosa
	ld c,(hl)			;a83d
	ld b,000h		;a83e
	ld hl,0a82ah		;a840   ; dos dibujos propios y cuatro que son el ladrillo, el fondo, el segundo bloque y el tercero de la sala: esas no se distinguen
	add hl,bc			;a843
	ld c,(hl)			;a844
mira_si_lleva_dibujo:
	ld a,c			;a845
	cp 0c0h		;a846   ; desde 0xC0, un caracter que ya esta puesto
	jp nc,pinta_la_caja_en_su_celda		;a848
	ld e,0b8h		;a84b   ; caracteres 0xB8 a 0xBB
	push de			;a84d
	ld a,(0eb7ah)		;a84e   ; que dibujo lleva la cosa
	cp 002h		;a851   ; las dos con dibujo
	jp c,caja_con_dibujo		;a853
	ld a,(0eb7ah)		;a856   ; que dibujo lleva la cosa
	jp carga_el_dibujo_de_la_caja		;a859
caja_con_dibujo:
	ld a,(0eb7ah)		;a85c   ; que dibujo lleva la cosa
	add a,02dh		;a85f
carga_el_dibujo_de_la_caja:
	ld l,a			;a861
	ld h,000h		;a862
	add hl,hl			;a864   ; dos bytes por direccion
	ld bc,0721eh		;a865   ; el dibujo de cada bloque: 0 a 0x1E los de las salas, 0x20 y 0x21 el ladrillo, 0x2D y 0x2E las cajas, 0x32 a 0x39 las cosas
	add hl,bc			;a868
	ld a,(hl)			;a869   ; los dos bytes de la tabla, en HL
	inc hl			;a86a
	ld h,(hl)			;a86b
	ld l,a			;a86c
	call carga_un_bloque		;a86d   ; el bloque HL (32 bytes de dibujo y sus colores) desde el caracter E, en los tres tercios
	pop bc			;a870
pinta_la_caja_en_su_celda:
	ld a,(0eb78h)		;a871   ; la y de la cosa
	rrca			;a874   ; de cuartos de celda a caracteres
	and 07fh		;a875
	ld e,a			;a877   ; la fila
	ld a,(0eb77h)		;a878   ; la x de la cosa
	rrca			;a87b   ; la mitad
	and 07fh		;a87c
	call pinta_un_bloque		;a87e   ; el bloque de 2 x 2 caracteres C en la columna A y la fila E del campo
	ret			;a881
borra_la_caja:
	ld c,0c0h		;a882   ; el fondo de la sala
	ld a,(0eb78h)		;a884   ; la y de la cosa
	rrca			;a887   ; la mitad
	and 07fh		;a888
	ld e,a			;a88a   ; la fila
	ld a,(0eb77h)		;a88b   ; la x de la cosa
	rrca			;a88e   ; la mitad
	and 07fh		;a88f
	call pinta_un_bloque		;a891   ; el bloque de 2 x 2 caracteres C en la columna A y la fila E del campo
	ret			;a894

; ----------------------------------------------------------------------
; DATOS rejas: Las dos celdas de la reja en la JX 10 y en la JX 11: fila y
;   columna
;   0xa895..0xa899  (4 bytes)
DATA_rejas:
	defb 010h,01eh	; a895
	defb 090h,09eh	; a897

; ======================================================================
; CODIGO 0xa899..0xa8f6  (93 bytes)
; ======================================================================


pinta_la_reja:		; En las JX 10 y 11, cerrada o abierta segun las llaves
	ld a,(0e00eh)		;a899   ; el numero de sala JX, o 0 en un piso
	cp 00ah		;a89c   ; solo en esas dos
	ret c			;a89e
	ld l,002h		;a89f   ; dos celdas
otra_reja:
	dec l			;a8a1
	ld a,l			;a8a2
	inc a			;a8a3
	ret z			;a8a4
	ld a,(0e00eh)		;a8a5   ; el numero de sala JX, o 0 en un piso
	sub 00ah		;a8a8   ; dos bytes por sala
	add a,a			;a8aa
	add a,l			;a8ab
	push hl			;a8ac
	ld l,a			;a8ad   ; la fila y la columna
	ld h,000h		;a8ae
	ld bc,0a895h		;a8b0   ; las dos celdas de la reja en la JX 10 y en la JX 11: fila y columna
	add hl,bc			;a8b3
	ld a,(hl)			;a8b4
	ld (0ed61h),a		;a8b5   ; guarda la celda de la reja
	push af			;a8b8
	rrca			;a8b9   ; entre 16
	rrca			;a8ba
	rrca			;a8bb
	rrca			;a8bc
	and 00fh		;a8bd   ; la fila
	add a,a			;a8bf
	ld e,a			;a8c0
	ld a,(0e043h)		;a8c1   ; las llaves que se llevan
	cp 008h		;a8c4   ; las ocho
	jp c,reja_cerrada		;a8c6
	ld a,0d8h		;a8c9   ; abierta
	jp pinta_esa_reja		;a8cb
reja_cerrada:
	ld a,0dch		;a8ce
pinta_esa_reja:
	ld c,a			;a8d0   ; el caracter
	ld a,(0ed61h)		;a8d1   ; la celda de la reja
	and 00fh		;a8d4   ; los cuatro bits bajos
	add a,a			;a8d6   ; la columna
	call pinta_un_bloque		;a8d7   ; la pinta
	pop hl			;a8da
	ld l,h			;a8db
	ld h,000h		;a8dc   ; la celda
	ld bc,0e06ah		;a8de   ; el mapa de celdas: 16 por fila; con el bit 7, macizo
	add hl,bc			;a8e1   ; su celda en el mapa
	ld a,(0e043h)		;a8e2   ; las llaves que se llevan
	cp 008h		;a8e5   ; mira si es menos de 8
	jp c,reja_maciza		;a8e7
	ld a,025h		;a8ea   ; se puede pasar
	jp apunta_la_reja		;a8ec
reja_maciza:
	ld a,0a4h		;a8ef   ; el bit 7: maciza
apunta_la_reja:
	ld (hl),a			;a8f1
	pop hl			;a8f2
	jp otra_reja		;a8f3   ; y otra vuelta

; ----------------------------------------------------------------------
; DATOS demostracion: Dos bytes por paso: vueltas, y direccion (con el bit 7,
;   el boton)
;   0xa8f6..0xabce  (728 bytes)
DATA_demostracion:
	defb 014h,000h,00fh,036h,07dh,000h,00dh,034h,003h,000h,042h,036h,00bh,000h,006h,034h	; a8f6  ...6}..4..B6...4
	defb 009h,000h,00ah,037h,006h,034h,002h,000h,00bh,036h,001h,000h,010h,036h,008h,039h	; a906  ...7.4...6...6.9
	defb 006h,036h,00ch,039h,00fh,036h,00ah,000h,008h,036h,002h,034h,00ah,037h,006h,034h	; a916  .6.9.6...6.4.7.4
	defb 00bh,036h,001h,000h,011h,036h,001h,000h,021h,036h,00eh,000h,003h,036h,010h,000h	; a926  .6...6..!6...6..
	defb 009h,034h,008h,037h,00bh,034h,009h,037h,003h,034h,004h,000h,05fh,034h,001h,000h	; a936  .4.7.4.7.4.._4..
	defb 005h,034h,011h,000h,003h,034h,01eh,037h,002h,000h,014h,039h,02fh,037h,005h,034h	; a946  .4...4.7...9/7.4
	defb 001h,000h,003h,034h,001h,000h,008h,034h,004h,000h,019h,037h,005h,000h,006h,037h	; a956  ...4...4...7...7
	defb 008h,034h,009h,037h,001h,034h,02eh,000h,052h,036h,007h,000h,008h,036h,03bh,039h	; a966  .4.7.4..R6...6;9
	defb 025h,037h,001h,038h,001h,037h,001h,038h,001h,037h,001h,038h,007h,037h,005h,000h	; a976  %7.8.7.8.7.8.7..
	defb 017h,039h,031h,036h,011h,000h,008h,037h,00bh,000h,005h,034h,00ch,000h,003h,034h	; a986  .916...7...4...4
	defb 00fh,000h,01ch,080h,003h,000h,008h,039h,017h,000h,001h,0b4h,007h,0b7h,00dh,080h	; a996  .......9........
	defb 010h,0b9h,00ah,080h,005h,0b7h,001h,0b8h,00ch,0b9h,002h,080h,050h,000h,00ch,034h	; a9a6  ............P..4
	defb 007h,000h,02fh,034h,018h,037h,004h,000h,008h,039h,001h,036h,008h,039h,008h,037h	; a9b6  ../4.7...9.6.9.7
	defb 001h,034h,001h,000h,001h,036h,012h,039h,00eh,037h,005h,034h,018h,037h,001h,034h	; a9c6  .4...6.9.7.4.7.4
	defb 004h,000h,001h,036h,01ch,039h,001h,036h,012h,039h,013h,037h,001h,038h,024h,037h	; a9d6  ...6.9.6.9.7.8$7
	defb 01ch,034h,02ah,000h,00ah,036h,00dh,000h,003h,036h,00dh,039h,001h,036h,032h,039h	; a9e6  .4*..6...6.9.629
	defb 013h,037h,001h,038h,001h,037h,001h,038h,01ch,037h,003h,000h,015h,039h,02dh,036h	; a9f6  .7.8.7.8.7...9-6
	defb 003h,000h,00bh,034h,00ch,000h,002h,034h,01fh,037h,002h,000h,014h,039h,029h,037h	; aa06  ...4...4.7...9)7
	defb 002h,000h,031h,039h,02bh,037h,007h,034h,001h,000h,017h,034h,019h,000h,001h,036h	; aa16  ..19+7.4...4...6
	defb 006h,039h,001h,036h,003h,000h,004h,037h,006h,0b7h,00bh,0b4h,015h,080h,017h,000h	; aa26  .9.6...7........
	defb 002h,036h,005h,039h,001h,000h,003h,080h,005h,0b4h,016h,080h,001h,000h,006h,039h	; aa36  .6.9...........9
	defb 001h,036h,004h,000h,001h,034h,004h,037h,007h,0b7h,009h,080h,006h,0b4h,009h,080h	; aa46  .6...4.7........
	defb 002h,000h,001h,036h,008h,039h,001h,036h,039h,000h,002h,039h,003h,0b9h,001h,0b6h	; aa56  ...6.9.69..9....
	defb 007h,080h,008h,0b9h,003h,080h,006h,0b6h,01ch,080h,009h,037h,009h,000h,005h,034h	; aa66  ...........7...4
	defb 01ah,000h,004h,036h,00ah,039h,007h,036h,008h,000h,008h,034h,00ch,000h,002h,080h	; aa76  ...6.9.6...4....
	defb 00ch,0b4h,00ah,0b7h,00bh,080h,001h,0b4h,010h,0b7h,005h,080h,00dh,000h,008h,039h	; aa86  ...............9
	defb 008h,000h,00ah,037h,004h,034h,003h,000h,007h,034h,002h,000h,009h,036h,007h,039h	; aa96  ...7.4...4...6.9
	defb 001h,036h,045h,000h,01bh,034h,002h,000h,00eh,034h,002h,000h,00eh,036h,011h,000h	; aaa6  .6E..4...4...6..
	defb 00ch,034h,012h,037h,00eh,000h,001h,034h,00eh,000h,001h,034h,007h,037h,003h,000h	; aab6  .4.7...4...4.7..
	defb 001h,034h,009h,037h,01ch,000h,004h,037h,001h,034h,00fh,000h,004h,034h,001h,000h	; aac6  .4.7...7.4...4..
	defb 002h,036h,005h,039h,007h,000h,002h,036h,013h,039h,00eh,037h,012h,034h,00ch,037h	; aad6  .6.9...6.9.7.4.7
	defb 001h,034h,004h,000h,003h,034h,002h,000h,009h,034h,00ah,037h,005h,034h,023h,000h	; aae6  .4...4...4.7.4#.
	defb 01eh,080h,007h,0b4h,00bh,034h,007h,037h,001h,034h,001h,037h,001h,034h,00bh,037h	; aaf6  .....4.7.4.7.4.7
	defb 004h,000h,004h,080h,023h,000h,013h,037h,001h,034h,004h,000h,00eh,037h,003h,000h	; ab06  ....#..7.4...7..
	defb 005h,034h,00dh,037h,001h,034h,008h,000h,010h,037h,004h,000h,00dh,037h,005h,000h	; ab16  .4.7.4...7...7..
	defb 005h,034h,00eh,037h,004h,034h,006h,000h,004h,034h,001h,000h,001h,036h,007h,039h	; ab26  .4.7.4...4...6.9
	defb 017h,000h,005h,036h,003h,000h,006h,036h,001h,0b6h,003h,080h,004h,0b6h,007h,0b9h	; ab36  ...6...6........
	defb 001h,0b6h,005h,080h,00ah,0b4h,00bh,0b7h,011h,080h,008h,0b7h,006h,080h,006h,0b4h	; ab46  ................
	defb 007h,080h,006h,039h,00ch,000h,006h,036h,001h,0b6h,003h,080h,008h,0b4h,01ch,0b7h	; ab56  ...9...6........
	defb 001h,0b4h,006h,080h,003h,0b4h,00ch,080h,00bh,000h,001h,038h,007h,039h,001h,038h	; ab66  ...........8.9.8
	defb 002h,039h,003h,000h,009h,034h,001h,000h,019h,034h,001h,000h,002h,034h,002h,000h	; ab76  .9...4...4...4..
	defb 008h,036h,009h,000h,003h,036h,02bh,000h,017h,034h,02ah,000h,00eh,034h,011h,000h	; ab86  .6...6+..4*..4..
	defb 014h,034h,006h,000h,006h,036h,009h,039h,001h,036h,0a8h,000h,011h,034h,008h,000h	; ab96  .4...6.9.6...4..
	defb 006h,036h,011h,000h,007h,034h,01ah,037h,00ch,034h,007h,037h,001h,034h,006h,000h	; aba6  .6...4.7.4.7.4..
	defb 003h,034h,009h,000h,004h,036h,01eh,000h,011h,036h,010h,000h,00bh,036h,001h,000h	; abb6  .4...6...6...6..
	defb 008h,036h,004h,000h,005h,034h,0ffh,000h	; abc6  .6...4..

; ----------------------------------------------------------------------
; DATOS jean_00
;   0xabce..0xac0e  (64 bytes)
DATA_jean_00:
	defb 000h,000h,000h,000h,001h,007h,003h,000h,00eh,01eh,038h,032h,007h,00eh,00eh,000h	; abce  ..........82....
	defb 000h,000h,000h,0e0h,0a0h,0e6h,0ceh,03ch,038h,000h,038h,078h,018h,018h,000h,000h	; abde  .......<8.8x....
	defb 000h,003h,007h,00fh,00eh,000h,000h,003h,003h,003h,003h,001h,000h,000h,000h,00fh	; abee  ................
	defb 000h,0e0h,0f0h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c0h,080h,000h,000h,01ch,000h	; abfe  ................

; ----------------------------------------------------------------------
; DATOS jean_01
;   0xac0e..0xac4e  (64 bytes)
DATA_jean_01:
	defb 000h,000h,000h,001h,007h,003h,01ch,03eh,036h,000h,01ch,01eh,01ch,000h,000h,000h	; ac0e  .......>6.......
	defb 000h,000h,0e0h,0a0h,0ech,0cch,03ch,038h,000h,000h,070h,0f0h,070h,000h,000h,000h	; ac1e  ......<8..p.p...
	defb 003h,007h,00fh,00eh,000h,000h,003h,003h,003h,003h,023h,020h,020h,020h,000h,000h	; ac2e  ..........#   ..
	defb 0e0h,0f0h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c8h,0c8h,008h,008h,000h,000h,000h	; ac3e  ................

; ----------------------------------------------------------------------
; DATOS jean_02
;   0xac4e..0xac8e  (64 bytes)
DATA_jean_02:
	defb 000h,000h,000h,000h,001h,007h,003h,000h,00eh,01eh,038h,036h,01eh,01eh,000h,000h	; ac4e  ..........86....
	defb 000h,000h,000h,0e0h,0a0h,0e6h,0ceh,03ch,038h,000h,000h,0e0h,0e0h,0e0h,0e0h,000h	; ac5e  .......<8.......
	defb 000h,003h,007h,00fh,00eh,000h,000h,003h,003h,003h,003h,001h,020h,020h,020h,000h	; ac6e  ............   .
	defb 000h,0e0h,0f0h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c0h,080h,000h,000h,000h,0f0h	; ac7e  ................

; ----------------------------------------------------------------------
; DATOS jean_03
;   0xac8e..0xacce  (64 bytes)
DATA_jean_03:
	defb 000h,000h,000h,000h,001h,007h,003h,000h,00dh,01dh,018h,000h,001h,001h,003h,000h	; ac8e  ................
	defb 000h,000h,000h,0e0h,0a0h,0e0h,0c0h,000h,098h,0f8h,070h,000h,0e0h,0c0h,080h,000h	; ac9e  ..........p.....
	defb 000h,003h,007h,00fh,00eh,000h,000h,001h,003h,003h,003h,001h,000h,002h,000h,003h	; acae  ................
	defb 000h,0e0h,0f0h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c0h,0c0h,000h,000h,000h,0c0h	; acbe  ................

; ----------------------------------------------------------------------
; DATOS jean_04
;   0xacce..0xad0e  (64 bytes)
DATA_jean_04:
	defb 000h,000h,000h,000h,001h,067h,073h,03eh,01eh,000h,000h,002h,007h,00eh,00eh,000h	; acce  .....gs>........
	defb 000h,000h,000h,0e0h,0a0h,0e6h,0ceh,03ch,038h,000h,038h,078h,018h,018h,000h,000h	; acde  .......<8.8x....
	defb 000h,003h,007h,00fh,00eh,000h,000h,003h,003h,003h,003h,001h,000h,000h,000h,00fh	; acee  ................
	defb 000h,0e0h,0f0h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c0h,080h,000h,000h,01ch,000h	; acfe  ................

; ----------------------------------------------------------------------
; DATOS jean_05
;   0xad0e..0xad4e  (64 bytes)
DATA_jean_05:
	defb 000h,000h,000h,001h,007h,003h,000h,07eh,07eh,000h,01ch,01eh,01ch,000h,000h,000h	; ad0e  .......~~.......
	defb 000h,000h,0e0h,0a0h,0e0h,0c0h,03eh,03eh,000h,000h,070h,0f0h,070h,000h,000h,000h	; ad1e  ......>>..p.p...
	defb 003h,007h,00fh,00eh,000h,000h,003h,003h,003h,003h,023h,020h,020h,020h,000h,000h	; ad2e  ..........#   ..
	defb 0e0h,0f0h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c8h,0c8h,008h,008h,000h,000h,000h	; ad3e  ................

; ----------------------------------------------------------------------
; DATOS jean_06
;   0xad4e..0xad8e  (64 bytes)
DATA_jean_06:
	defb 000h,000h,000h,000h,001h,067h,073h,03eh,00eh,000h,000h,006h,01eh,01eh,000h,000h	; ad4e  .....gs>........
	defb 000h,000h,000h,0e0h,0a0h,0e6h,0ceh,03ch,038h,000h,000h,0e0h,0e0h,0e0h,0e0h,000h	; ad5e  .......<8.......
	defb 000h,003h,007h,00fh,00eh,000h,000h,003h,003h,003h,003h,001h,020h,020h,020h,000h	; ad6e  ............   .
	defb 000h,0e0h,0f0h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c0h,080h,000h,000h,000h,0f0h	; ad7e  ................

; ----------------------------------------------------------------------
; DATOS jean_07
;   0xad8e..0xadce  (64 bytes)
DATA_jean_07:
	defb 000h,000h,000h,018h,019h,01fh,01bh,00eh,006h,000h,000h,000h,001h,001h,003h,000h	; ad8e  ................
	defb 000h,000h,000h,0ech,0ach,0ech,0dch,038h,000h,000h,000h,000h,0e0h,0c0h,080h,000h	; ad9e  .......8........
	defb 000h,003h,007h,00fh,00eh,000h,000h,001h,003h,003h,003h,001h,000h,002h,000h,003h	; adae  ................
	defb 000h,0e0h,0f0h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c0h,0c0h,000h,000h,000h,0c0h	; adbe  ................

; ----------------------------------------------------------------------
; DATOS jean_08
;   0xadce..0xae0e  (64 bytes)
DATA_jean_08:
	defb 000h,000h,000h,000h,000h,001h,003h,01ch,03fh,033h,00ch,00eh,007h,003h,000h,000h	; adce  ........?3......
	defb 000h,000h,000h,000h,0e0h,0a0h,0ech,01ch,038h,000h,070h,0f8h,030h,000h,000h,000h	; adde  ........8.p.0...
	defb 000h,000h,003h,007h,00fh,00eh,000h,001h,003h,003h,003h,000h,000h,000h,001h,000h	; adee  ................
	defb 000h,000h,0e0h,0f0h,000h,000h,000h,0c0h,0c0h,0c0h,0c0h,004h,008h,0b0h,000h,000h	; adfe  ................

; ----------------------------------------------------------------------
; DATOS jean_09
;   0xae0e..0xae4e  (64 bytes)
DATA_jean_09:
	defb 000h,000h,000h,001h,003h,006h,007h,003h,018h,038h,030h,007h,007h,007h,000h,000h	; ae0e  .........80.....
	defb 000h,000h,000h,040h,0e0h,0a0h,0e0h,0c0h,01ch,00eh,078h,078h,038h,000h,000h,000h	; ae1e  ...@......xx8...
	defb 000h,000h,007h,00eh,00ch,000h,000h,004h,00fh,007h,007h,007h,000h,000h,007h,000h	; ae2e  ................
	defb 000h,000h,0e0h,0b0h,000h,000h,000h,030h,070h,0e0h,060h,0e0h,000h,03ch,080h,000h	; ae3e  .......0p.`..<..

; ----------------------------------------------------------------------
; DATOS jean_10
;   0xae4e..0xae8e  (64 bytes)
DATA_jean_10:
	defb 000h,000h,000h,001h,003h,006h,007h,003h,018h,038h,030h,037h,007h,007h,003h,000h	; ae4e  .........807....
	defb 000h,000h,000h,040h,0e0h,0a0h,0e0h,0c0h,01ch,00eh,078h,078h,038h,000h,000h,000h	; ae5e  ...@......xx8...
	defb 000h,000h,007h,00eh,00ch,000h,000h,004h,00fh,007h,007h,007h,000h,000h,004h,003h	; ae6e  ................
	defb 000h,000h,0e0h,0b0h,000h,000h,000h,030h,070h,0e0h,060h,0e0h,000h,03ch,000h,080h	; ae7e  .......0p.`..<..

; ----------------------------------------------------------------------
; DATOS jean_11
;   0xae8e..0xaece  (64 bytes)
DATA_jean_11:
	defb 000h,000h,000h,000h,000h,003h,001h,000h,000h,000h,000h,003h,007h,00eh,006h,000h	; ae8e  ................
	defb 000h,000h,000h,070h,0d0h,0f0h,0e1h,07fh,07fh,000h,000h,070h,070h,070h,070h,000h	; ae9e  ...p.......pppp.
	defb 000h,001h,003h,007h,007h,000h,000h,001h,001h,001h,001h,000h,000h,000h,00ch,007h	; aeae  ................
	defb 000h,0f0h,0f8h,080h,000h,000h,000h,0e0h,0e0h,0e0h,0e0h,0c0h,000h,000h,000h,078h	; aebe  ...............x

; ----------------------------------------------------------------------
; DATOS jean_12
;   0xaece..0xaf0e  (64 bytes)
DATA_jean_12:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,00fh,03eh,071h,030h,000h	; aece  ............>q0.
	defb 000h,000h,000h,000h,048h,07ch,0e1h,07fh,07fh,000h,000h,060h,070h,0f0h,080h,000h	; aede  ....H|.....`p...
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,003h,000h,000h,082h,043h,039h	; aeee  ..............C9
	defb 000h,000h,03ch,07eh,036h,002h,000h,0e0h,0e0h,0e0h,0e0h,0c0h,000h,000h,000h,0c0h	; aefe  ..<~6...........

; ----------------------------------------------------------------------
; DATOS jean_13
;   0xaf0e..0xaf4e  (64 bytes)
DATA_jean_13:
	defb 000h,000h,000h,000h,000h,000h,000h,001h,003h,001h,00ch,01eh,030h,037h,007h,004h	; af0e  ............07..
	defb 000h,000h,000h,000h,000h,000h,080h,0f0h,050h,0f0h,006h,007h,07bh,078h,030h,000h	; af1e  ........P...{x0.
	defb 000h,000h,000h,000h,001h,003h,007h,007h,000h,000h,003h,003h,007h,008h,008h,008h	; af2e  ................
	defb 000h,000h,000h,000h,0e0h,0f0h,0f8h,000h,000h,000h,0b8h,0f8h,080h,000h,040h,038h	; af3e  ..............@8

; ----------------------------------------------------------------------
; DATOS jean_14
;   0xaf4e..0xaf8e  (64 bytes)
DATA_jean_14:
	defb 000h,000h,000h,000h,002h,0c7h,0e5h,077h,03bh,010h,000h,03bh,03bh,033h,000h,000h	; af4e  .......w;..;;3..
	defb 000h,000h,000h,000h,080h,0c3h,067h,0eeh,0dch,018h,000h,0c0h,0c0h,000h,000h,000h	; af5e  ......g.........
	defb 000h,000h,003h,007h,00dh,000h,000h,000h,004h,00eh,007h,007h,003h,000h,077h,000h	; af6e  ..............w.
	defb 000h,000h,0c0h,0e0h,070h,030h,000h,000h,020h,0e0h,0e0h,0e0h,0e0h,000h,000h,000h	; af7e  ....p0.. .......

; ----------------------------------------------------------------------
; DATOS jean_15
;   0xaf8e..0xafce  (64 bytes)
DATA_jean_15:
	defb 000h,000h,000h,000h,000h,002h,007h,005h,007h,01bh,078h,0e0h,0bbh,03bh,033h,000h	; af8e  ..........x..;3.
	defb 000h,000h,000h,000h,000h,080h,0c0h,060h,0e0h,0d8h,01ch,00eh,0c6h,0c6h,000h,000h	; af9e  .......`........
	defb 000h,000h,000h,003h,007h,00dh,000h,000h,000h,004h,00eh,007h,007h,003h,000h,077h	; afae  ...............w
	defb 000h,000h,000h,0c0h,0e0h,070h,030h,000h,000h,020h,0e0h,0e0h,0e0h,0e0h,000h,000h	; afbe  .....p0.. ......

; ----------------------------------------------------------------------
; DATOS jean_16
;   0xafce..0xb00e  (64 bytes)
DATA_jean_16:
	defb 000h,000h,000h,000h,000h,000h,000h,002h,007h,005h,007h,000h,037h,06fh,05bh,001h	; afce  ............7o[.
	defb 000h,000h,000h,000h,000h,000h,000h,080h,0c0h,060h,0e0h,018h,01ch,08eh,0c7h,083h	; afde  .........`......
	defb 000h,000h,000h,000h,000h,000h,007h,00dh,000h,000h,000h,007h,003h,003h,0a3h,07bh	; afee  ...............{
	defb 000h,000h,000h,000h,000h,000h,0e0h,070h,030h,000h,000h,0e0h,0e0h,0e0h,0e0h,0c0h	; affe  .......p0.......

; ----------------------------------------------------------------------
; DATOS jean_17
;   0xb00e..0xb04e  (64 bytes)
DATA_jean_17:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,018h,03ch,07ch,060h	; b00e  .............<|`
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,018h,000h,03fh,01fh	; b01e  ..............?.
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,040h,040h,087h,087h,083h	; b02e  ...........@@...
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,004h,0c0h,0e0h,0e0h	; b03e  ................

; ----------------------------------------------------------------------
; DATOS jean_18
;   0xb04e..0xb08e  (64 bytes)
DATA_jean_18:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,038h,03ch,00ch,070h	; b04e  ............8<.p
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,018h,007h,03eh,01ch	; b05e  ..............>.
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,040h,040h,047h,087h,083h	; b06e  ...........@@G..
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,004h,0c0h,0e0h,0e0h	; b07e  ................

; ----------------------------------------------------------------------
; DATOS jean_19
;   0xb08e..0xb0ce  (64 bytes)
DATA_jean_19:
	defb 000h,000h,002h,007h,005h,007h,003h,000h,018h,038h,070h,060h,00eh,00eh,00eh,000h	; b08e  .........8p`....
	defb 000h,000h,080h,0c0h,060h,0e0h,0c0h,000h,018h,01ch,00eh,006h,0e0h,0e0h,0e0h,000h	; b09e  ....`...........
	defb 000h,007h,00dh,000h,000h,000h,004h,00eh,007h,006h,00fh,00eh,000h,000h,000h,01dh	; b0ae  ................
	defb 000h,0e0h,070h,030h,000h,000h,020h,0f0h,0e0h,0e0h,0e0h,0e0h,000h,000h,000h,0e0h	; b0be  ..p0.. .........

; ----------------------------------------------------------------------
; DATOS jean_20
;   0xb0ce..0xb10e  (64 bytes)
DATA_jean_20:
	defb 000h,000h,002h,007h,0c5h,0f7h,07bh,018h,000h,000h,000h,000h,00eh,00eh,00eh,000h	; b0ce  ......{.........
	defb 000h,000h,080h,0c0h,063h,0efh,0deh,018h,000h,000h,000h,000h,0e0h,0e0h,0e0h,000h	; b0de  ....c...........
	defb 000h,007h,00dh,000h,000h,000h,004h,00eh,00fh,00eh,00fh,00eh,000h,000h,000h,01dh	; b0ee  ................
	defb 000h,0e0h,070h,030h,000h,000h,020h,0f0h,0e0h,0e0h,0e0h,0e0h,000h,000h,000h,0e0h	; b0fe  ..p0.. .........

; ----------------------------------------------------------------------
; DATOS jean_21
;   0xb10e..0xb14e  (64 bytes)
DATA_jean_21:
	defb 000h,000h,032h,037h,035h,037h,03bh,018h,000h,000h,000h,000h,00eh,00eh,00eh,000h	; b10e  ..2757;.........
	defb 000h,000h,08ch,0cch,06ch,0ech,0dch,018h,000h,000h,000h,000h,0e0h,0e0h,0e0h,000h	; b11e  ....l...........
	defb 000h,007h,00dh,000h,000h,000h,004h,00eh,00fh,00eh,00fh,00eh,000h,000h,000h,01dh	; b12e  ................
	defb 000h,0e0h,070h,030h,000h,000h,020h,0f0h,0e0h,0e0h,0e0h,0e0h,000h,000h,000h,0e0h	; b13e  ..p0.. .........

; ----------------------------------------------------------------------
; DATOS jean_22
;   0xb14e..0xb18e  (64 bytes)
DATA_jean_22:
	defb 000h,000h,000h,001h,003h,0c6h,0e7h,07bh,038h,000h,000h,007h,007h,007h,003h,000h	; b14e  .......{8.......
	defb 000h,000h,000h,040h,0e0h,0a3h,0e7h,0deh,01ch,000h,078h,078h,038h,000h,000h,000h	; b15e  ...@......xx8...
	defb 000h,000h,007h,00eh,00ch,000h,000h,004h,00fh,007h,007h,007h,000h,000h,004h,003h	; b16e  ................
	defb 000h,000h,0e0h,0b0h,000h,000h,000h,030h,070h,0e0h,060h,0e0h,000h,03ch,000h,080h	; b17e  .......0p.`..<..

; ----------------------------------------------------------------------
; DATOS jean_23
;   0xb18e..0xb1ce  (64 bytes)
DATA_jean_23:
	defb 000h,000h,000h,031h,033h,036h,037h,03bh,018h,000h,000h,007h,007h,007h,003h,000h	; b18e  ...1367;........
	defb 000h,000h,000h,04ch,0ech,0ach,0ech,0dch,018h,000h,078h,078h,038h,000h,000h,000h	; b19e  ...L......xx8...
	defb 000h,000h,007h,00eh,00ch,000h,000h,004h,00fh,007h,007h,007h,000h,000h,004h,003h	; b1ae  ................
	defb 000h,000h,0e0h,0b0h,000h,000h,000h,030h,070h,0e0h,060h,0e0h,000h,03ch,000h,080h	; b1be  .......0p.`..<..

; ----------------------------------------------------------------------
; DATOS jean_24
;   0xb1ce..0xb20e  (64 bytes)
DATA_jean_24:
	defb 000h,000h,000h,000h,000h,000h,000h,007h,005h,007h,030h,070h,06eh,06fh,006h,000h	; b1ce  ..........0pno..
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h,060h,0c0h,018h,01ch,0eeh,0e6h,060h,000h	; b1de  ........`.....`.
	defb 000h,000h,000h,000h,003h,007h,00fh,000h,000h,000h,00fh,00eh,007h,000h,001h,00fh	; b1ee  ................
	defb 000h,000h,000h,000h,0c0h,0e0h,070h,030h,000h,000h,0e0h,0f0h,0e0h,000h,080h,070h	; b1fe  ......p0.......p

; ----------------------------------------------------------------------
; DATOS jean_25
;   0xb20e..0xb24e  (64 bytes)
DATA_jean_25:
	defb 000h,000h,002h,007h,005h,007h,003h,018h,038h,0f0h,0c0h,00eh,01ch,00eh,008h,000h	; b20e  ........8.......
	defb 000h,000h,080h,0c0h,060h,0e0h,0c0h,010h,01ch,00fh,003h,0f0h,070h,0e0h,020h,000h	; b21e  ....`.......p. .
	defb 003h,007h,00dh,000h,000h,000h,004h,00eh,007h,006h,00fh,01eh,000h,000h,006h,01ch	; b22e  ................
	defb 0c0h,0e0h,070h,030h,000h,000h,020h,0f0h,0e0h,0e0h,0e0h,0f0h,000h,000h,0c0h,070h	; b23e  ..p0.. ........p

; ----------------------------------------------------------------------
; DATOS picot_00
;   0xb24e..0xb28e  (64 bytes)
DATA_picot_00:
	defb 000h,000h,000h,002h,006h,00fh,00fh,00fh,007h,000h,000h,000h,000h,000h,000h,000h	; b24e  ................
	defb 000h,020h,008h,084h,090h,0b8h,0a8h,068h,078h,070h,000h,000h,000h,000h,000h,000h	; b25e  . .....hxp......
	defb 000h,007h,01fh,03eh,07eh,0ffh,0ffh,0ffh,0ffh,07fh,03fh,01fh,01fh,03fh,07dh,03ch	; b26e  ...>~.....?..?}<
	defb 000h,0f8h,0fch,0feh,0feh,0ffh,0efh,0efh,0ffh,0feh,0fch,0f8h,0f4h,0feh,07eh,03ch	; b27e  ..............~<

; ----------------------------------------------------------------------
; DATOS picot_01
;   0xb28e..0xb2ce  (64 bytes)
DATA_picot_01:
	defb 000h,000h,000h,003h,006h,00eh,00fh,00fh,007h,000h,000h,000h,000h,000h,000h,000h	; b28e  ................
	defb 000h,080h,020h,080h,090h,0b8h,0b8h,068h,068h,070h,000h,000h,000h,000h,000h,000h	; b29e  .. ....hhp......
	defb 00fh,03fh,07fh,07fh,0feh,0feh,0ffh,0ffh,0ffh,07fh,07fh,03fh,02fh,07fh,0ffh,078h	; b2ae  .?.........?/..x
	defb 000h,0c0h,0f0h,0f8h,0f8h,0fch,0fch,0ech,0ech,0fch,0fch,0feh,0feh,0feh,00eh,000h	; b2be  ................

; ----------------------------------------------------------------------
; DATOS picot_02
;   0xb2ce..0xb30e  (64 bytes)
DATA_picot_02:
	defb 000h,000h,000h,000h,003h,007h,00eh,00eh,00fh,007h,000h,000h,000h,000h,000h,000h	; b2ce  ................
	defb 000h,000h,0c0h,020h,080h,090h,0b8h,0b0h,070h,078h,070h,000h,000h,000h,000h,000h	; b2de  ... ....pxp.....
	defb 000h,000h,003h,00fh,01fh,03fh,07eh,07eh,0ffh,0ffh,0ffh,07fh,0ffh,0ffh,0fah,070h	; b2ee  .....?~~.......p
	defb 000h,000h,0c0h,0f0h,0f8h,0fch,0feh,0f6h,0f7h,0ffh,0ffh,0feh,0feh,0ffh,0bfh,00eh	; b2fe  ................

; ----------------------------------------------------------------------
; DATOS picot_03
;   0xb30e..0xb34e  (64 bytes)
DATA_picot_03:
	defb 000h,000h,000h,003h,007h,00fh,00fh,00fh,007h,000h,000h,000h,000h,000h,000h,000h	; b30e  ................
	defb 020h,010h,008h,080h,010h,028h,0a8h,078h,078h,070h,000h,000h,000h,000h,000h,000h	; b31e   ....(.xxp......
	defb 000h,003h,007h,00fh,01fh,01fh,03fh,03fh,03fh,01fh,02fh,07fh,07fh,03fh,000h,000h	; b32e  ......???./..?..
	defb 0f0h,0f8h,0fch,0feh,07eh,06fh,0efh,0ffh,0ffh,0ffh,0feh,0feh,0feh,0ffh,0bfh,00eh	; b33e  ....~o..........

; ----------------------------------------------------------------------
; DATOS picot_04
;   0xb34e..0xb38e  (64 bytes)
DATA_picot_04:
	defb 000h,006h,001h,038h,079h,03bh,039h,071h,003h,000h,000h,000h,000h,000h,000h,000h	; b34e  ...8y;9q........
	defb 000h,000h,080h,040h,080h,0c0h,0c0h,0c0h,080h,000h,000h,000h,000h,000h,000h,000h	; b35e  ...@............
	defb 000h,01fh,03fh,07fh,0ffh,0bfh,0bdh,0fdh,0ffh,0ffh,07fh,07fh,0bfh,0ffh,0ffh,075h	; b36e  ..?............u
	defb 000h,000h,0c0h,0e0h,0f0h,0f0h,0f8h,0f8h,0fch,0fch,0fch,0feh,0feh,0feh,0feh,05ch	; b37e  ...............\

; ----------------------------------------------------------------------
; DATOS picot_05
;   0xb38e..0xb3ce  (64 bytes)
DATA_picot_05:
	defb 001h,000h,003h,007h,003h,003h,007h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b38e  ................
	defb 000h,040h,090h,080h,0b8h,0bch,01ch,01ch,038h,000h,000h,000h,000h,000h,000h,000h	; b39e  .@......8.......
	defb 00fh,01fh,01fh,01fh,01bh,00bh,00fh,01fh,01fh,01fh,03fh,07fh,0ffh,0ffh,06bh,001h	; b3ae  ..........?...k.
	defb 080h,0e0h,0f0h,0f8h,0fch,0feh,0deh,0dfh,0ffh,0ffh,0feh,0feh,0fdh,0ffh,0ffh,05eh	; b3be  ...............^

; ----------------------------------------------------------------------
; DATOS picot_06
;   0xb3ce..0xb40e  (64 bytes)
DATA_picot_06:
	defb 000h,000h,000h,000h,001h,003h,003h,003h,003h,001h,000h,000h,000h,000h,000h,000h	; b3ce  ................
	defb 000h,008h,004h,000h,09ch,0dah,05ah,05eh,0deh,08ch,000h,000h,000h,000h,000h,000h	; b3de  ......Z^........
	defb 000h,000h,001h,003h,007h,007h,00fh,00fh,01fh,01fh,03fh,06fh,07fh,07fh,07fh,035h	; b3ee  ..........?o...5
	defb 000h,0f8h,0fch,0feh,0feh,0fbh,07bh,07fh,0ffh,0ffh,0feh,0feh,0ffh,0ffh,0ffh,05eh	; b3fe  ......{........^

; ----------------------------------------------------------------------
; DATOS picot_07
;   0xb40e..0xb44e  (64 bytes)
DATA_picot_07:
	defb 000h,000h,000h,001h,003h,003h,003h,003h,001h,000h,000h,000h,000h,000h,000h,000h	; b40e  ................
	defb 000h,030h,004h,080h,05ch,05eh,0dch,0dch,09eh,00ch,000h,000h,000h,000h,000h,000h	; b41e  .0..\^..........
	defb 000h,001h,003h,007h,00fh,00fh,01fh,01fh,03fh,03fh,07fh,07fh,07fh,0dfh,0ffh,075h	; b42e  ........??.....u
	defb 000h,0f8h,0fch,0feh,07eh,07fh,0fdh,0fdh,0ffh,0ffh,0ffh,0feh,0ffh,0ffh,0ffh,05eh	; b43e  ....~..........^

; ----------------------------------------------------------------------
; DATOS picot_08
;   0xb44e..0xb48e  (64 bytes)
DATA_picot_08:
	defb 000h,000h,000h,000h,000h,001h,003h,003h,003h,003h,001h,000h,000h,000h,000h,000h	; b44e  ................
	defb 000h,000h,000h,030h,004h,080h,05ch,05eh,0dch,0dch,09eh,00ch,000h,000h,000h,000h	; b45e  ...0..\^........
	defb 000h,000h,000h,000h,003h,007h,00fh,01fh,01fh,03fh,03fh,03fh,03fh,07fh,07dh,03ah	; b46e  .........????.}:
	defb 000h,000h,000h,0f8h,0fch,0feh,07eh,07fh,0fdh,0fdh,0ffh,0ffh,0feh,0feh,0fch,05ch	; b47e  ......~........\

; ----------------------------------------------------------------------
; DATOS picot_09
;   0xb48e..0xb4ce  (64 bytes)
DATA_picot_09:
	defb 000h,000h,001h,000h,000h,001h,003h,003h,001h,000h,000h,000h,000h,000h,000h,000h	; b48e  ................
	defb 000h,000h,000h,010h,0c8h,0a0h,0ach,0feh,0deh,01ah,01ah,00ch,000h,000h,000h,000h	; b49e  ................
	defb 000h,000h,007h,00fh,01fh,01fh,03fh,03fh,03fh,03fh,01fh,00fh,007h,003h,001h,001h	; b4ae  ......????......
	defb 000h,000h,080h,0e0h,0f8h,0bch,0beh,0ffh,0ffh,0fbh,0fbh,0feh,0feh,0ffh,0f7h,0eeh	; b4be  ................

; ----------------------------------------------------------------------
; DATOS picot_10
;   0xb4ce..0xb50e  (64 bytes)
DATA_picot_10:
	defb 000h,000h,000h,000h,001h,003h,003h,001h,000h,000h,000h,000h,000h,000h,000h,000h	; b4ce  ................
	defb 000h,000h,008h,0c4h,0a0h,0ach,0feh,0dah,01ah,01eh,00ch,000h,000h,000h,000h,000h	; b4de  ................
	defb 000h,001h,007h,00fh,01fh,01fh,03fh,03fh,03fh,01fh,00fh,007h,006h,00fh,01eh,000h	; b4ee  ......???.......
	defb 000h,0f8h,0fch,0feh,0beh,0bfh,0ffh,0fbh,0fbh,0feh,0feh,0feh,0fch,03ch,078h,060h	; b4fe  .............<x`

; ----------------------------------------------------------------------
; DATOS picot_11
;   0xb50e..0xb54e  (64 bytes)
DATA_picot_11:
	defb 000h,000h,000h,001h,003h,003h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b50e  ................
	defb 010h,008h,0c0h,0e0h,0ach,0bah,0dah,01eh,01eh,00ch,000h,000h,000h,000h,000h,000h	; b51e  ................
	defb 000h,001h,003h,007h,00fh,01fh,01fh,03fh,03fh,07fh,0fbh,0c7h,00fh,01fh,01ch,000h	; b52e  .......??.......
	defb 078h,0fch,0feh,0feh,0bfh,0bbh,0fbh,0ffh,0feh,0feh,0fch,0f8h,0e0h,000h,000h,000h	; b53e  x...............

; ----------------------------------------------------------------------
; DATOS picot_12
;   0xb54e..0xb58e  (64 bytes)
DATA_picot_12:
	defb 000h,000h,000h,000h,000h,000h,00ch,01eh,01eh,01eh,01ch,00ch,000h,000h,000h,000h	; b54e  ................
	defb 000h,000h,020h,010h,008h,000h,030h,078h,078h,078h,038h,030h,000h,000h,000h,000h	; b55e  .. ...0xxx80....
	defb 000h,007h,00fh,01fh,03fh,03fh,07fh,07fh,07fh,07fh,03dh,03dh,05fh,0ffh,0fdh,078h	; b56e  ....??....==_..x
	defb 000h,0e0h,0f0h,0f8h,0fch,0fch,0feh,0feh,0feh,0feh,0bch,0bch,0feh,0ffh,07fh,03eh	; b57e  ...............>

; ----------------------------------------------------------------------
; DATOS picot_13
;   0xb58e..0xb5ce  (64 bytes)
DATA_picot_13:
	defb 000h,000h,000h,000h,000h,000h,003h,007h,00fh,00fh,00bh,00ah,000h,000h,000h,000h	; b58e  ................
	defb 000h,000h,004h,002h,001h,000h,09ch,0bch,038h,078h,058h,050h,000h,000h,000h,000h	; b59e  ........8xXP....
	defb 000h,000h,003h,007h,00fh,01fh,01fh,03fh,03fh,03fh,03bh,03bh,05fh,07fh,07dh,038h	; b5ae  .......???;;_.}8
	defb 000h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0feh,0fch,0dch,0deh,0ffh,0ffh,05eh,000h	; b5be  ..............^.

; ----------------------------------------------------------------------
; DATOS picot_14
;   0xb5ce..0xb60e  (64 bytes)
DATA_picot_14:
	defb 000h,000h,000h,000h,002h,00bh,00fh,00fh,00fh,006h,000h,000h,000h,000h,000h,000h	; b5ce  ................
	defb 000h,000h,0c0h,020h,010h,058h,078h,078h,078h,030h,000h,000h,000h,000h,000h,000h	; b5de  ... .Xxxx0......
	defb 000h,000h,007h,01fh,03bh,03bh,07fh,07fh,07fh,07fh,0bfh,0ffh,0ffh,07ah,000h,000h	; b5ee  ....;;.......z..
	defb 000h,000h,0e0h,0f8h,0dch,0dch,0feh,0feh,0feh,0feh,0ffh,0ffh,0ffh,0beh,000h,000h	; b5fe  ................

; ----------------------------------------------------------------------
; DATOS picot_15
;   0xb60e..0xb64e  (64 bytes)
DATA_picot_15:
	defb 000h,000h,000h,000h,008h,01ah,01eh,01eh,01eh,00ch,000h,000h,000h,000h,000h,000h	; b60e  ................
	defb 000h,000h,0c0h,020h,040h,0d0h,0f0h,0f0h,0f0h,060h,000h,000h,000h,000h,000h,000h	; b61e  ... @....`......
	defb 000h,000h,007h,01fh,03bh,03bh,07fh,07fh,07fh,07fh,03fh,03fh,07fh,07ah,0f8h,0f0h	; b62e  ....;;....??.z..
	defb 000h,000h,0e0h,0f8h,0dch,0dch,0feh,0feh,0feh,0feh,0fch,0fch,0feh,0beh,01fh,00fh	; b63e  ................

; ----------------------------------------------------------------------
; DATOS picot_16
;   0xb64e..0xb68e  (64 bytes)
DATA_picot_16:
	defb 000h,000h,000h,002h,00bh,00fh,00fh,00fh,006h,000h,000h,000h,000h,000h,000h,000h	; b64e  ................
	defb 000h,060h,010h,010h,058h,078h,078h,078h,030h,000h,000h,000h,000h,000h,000h,000h	; b65e  .`..Xxxx0.......
	defb 000h,007h,01fh,03bh,03bh,07fh,07fh,07fh,07fh,03fh,03fh,01fh,01fh,01dh,03eh,03ch	; b66e  ...;;....??...><
	defb 000h,0e0h,0f8h,0dch,0dch,0feh,0feh,0feh,0feh,0fch,0fch,0f8h,0f8h,078h,07ch,03ch	; b67e  .............x|<

; ----------------------------------------------------------------------
; DATOS picot_17
;   0xb68e..0xb6ce  (64 bytes)
DATA_picot_17:
	defb 000h,008h,01ah,01eh,01eh,01eh,00ch,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b68e  ................
	defb 020h,040h,0d0h,0f0h,0f0h,0f0h,060h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b69e   @....`.........
	defb 00fh,01bh,03bh,03fh,07fh,07fh,07fh,07fh,03fh,03fh,01fh,01fh,01eh,01dh,00eh,00eh	; b6ae  ..;?....??......
	defb 0f0h,0d8h,0dch,0fch,0feh,0feh,0feh,0feh,0fch,0fch,0f8h,0f8h,0f8h,0f8h,070h,070h	; b6be  ..............pp

; ----------------------------------------------------------------------
; DATOS picot_18
;   0xb6ce..0xb70e  (64 bytes)
DATA_picot_18:
	defb 000h,000h,000h,000h,001h,003h,003h,003h,001h,000h,000h,000h,000h,000h,000h,000h	; b6ce  ................
	defb 000h,060h,008h,0e0h,0a4h,0aeh,0eeh,0dah,0dah,01ch,000h,000h,000h,000h,000h,000h	; b6de  .`..............
	defb 000h,001h,007h,01fh,03fh,03fh,07fh,07fh,07fh,03fh,01fh,00bh,01fh,03fh,01dh,000h	; b6ee  ....??...?...?..
	defb 000h,0f0h,0fch,0feh,0beh,0bfh,0ffh,0fbh,0fbh,0ffh,0ffh,0feh,0feh,0feh,05fh,00eh	; b6fe  .............._.

; ----------------------------------------------------------------------
; DATOS picot_19
;   0xb70e..0xb74e  (64 bytes)
DATA_picot_19:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b70e  ................
	defb 004h,002h,038h,070h,0f0h,0f8h,0f0h,06eh,01ch,01ch,01eh,00ch,000h,000h,000h,000h	; b71e  ..8p...n........
	defb 000h,000h,000h,001h,003h,007h,007h,00bh,00fh,01fh,01fh,01fh,00fh,000h,000h,000h	; b72e  ................
	defb 03eh,07fh,0ffh,0f7h,0f7h,0ffh,0ffh,0ffh,0fdh,0fdh,0ffh,0ffh,0ffh,07fh,02fh,006h	; b73e  >............./.

; ----------------------------------------------------------------------
; DATOS picot_20
;   0xb74e..0xb78e  (64 bytes)
DATA_picot_20:
	defb 000h,000h,000h,004h,009h,001h,018h,01ah,00eh,000h,000h,000h,000h,000h,000h,000h	; b74e  ................
	defb 000h,060h,010h,000h,020h,050h,010h,080h,0b0h,0e0h,000h,000h,000h,000h,000h,000h	; b75e  .`.. P..........
	defb 000h,007h,01fh,03fh,07fh,0ffh,0ffh,0fbh,0fbh,07fh,03fh,01fh,01fh,03fh,07dh,03ch	; b76e  ...?......?..?}<
	defb 000h,0e0h,0f8h,0fch,0feh,0ffh,0ffh,0ffh,0bfh,0beh,0fch,0f8h,0f4h,0feh,07eh,03ch	; b77e  ..............~<

; ----------------------------------------------------------------------
; DATOS picot_21
;   0xb78e..0xb7ce  (64 bytes)
DATA_picot_21:
	defb 000h,000h,000h,000h,000h,000h,000h,00ch,012h,012h,010h,00eh,000h,000h,000h,000h	; b78e  ................
	defb 000h,000h,000h,060h,008h,004h,000h,030h,048h,048h,008h,070h,000h,000h,000h,000h	; b79e  ...`...0HH.p....
	defb 000h,000h,007h,01fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,07fh,0fdh,07ah	; b7ae  ....?..........z
	defb 000h,000h,0e0h,0f8h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0feh,0ffh,0beh	; b7be  ................

; ----------------------------------------------------------------------
; DATOS picot_22
;   0xb7ce..0xb80e  (64 bytes)
DATA_picot_22:
	defb 000h,000h,000h,000h,004h,00ah,00ah,00fh,00fh,007h,000h,000h,000h,000h,000h,000h	; b7ce  ................
	defb 000h,060h,010h,060h,0d0h,0d0h,078h,078h,030h,000h,000h,000h,000h,000h,000h,000h	; b7de  .`.`..xx0.......
	defb 000h,007h,01fh,03fh,07fh,0fbh,0fbh,0ffh,0ffh,07fh,03fh,01fh,02fh,07fh,07eh,03ch	; b7ee  ...?......?./.~<
	defb 000h,0e0h,0f8h,0fch,0deh,0dfh,0ffh,0ffh,0ffh,0feh,0fch,0f8h,0f8h,0fch,0beh,03ch	; b7fe  ...............<

; ----------------------------------------------------------------------
; DATOS picot_23
;   0xb80e..0xb84e  (64 bytes)
DATA_picot_23:
	defb 000h,000h,000h,00ch,01eh,01eh,01eh,01ah,01ah,00ch,000h,000h,000h,000h,000h,000h	; b80e  ................
	defb 030h,008h,000h,030h,078h,078h,078h,058h,058h,030h,000h,000h,000h,000h,000h,000h	; b81e  0..0xxxXX0......
	defb 007h,01fh,03fh,03fh,07fh,07fh,07fh,079h,079h,0bfh,0ffh,0f3h,000h,000h,000h,000h	; b82e  ..??...yy.......
	defb 0e0h,0f8h,0fch,0fch,0feh,0feh,0feh,09eh,09eh,0ffh,0ffh,06fh,000h,000h,000h,000h	; b83e  ...........o....

; ----------------------------------------------------------------------
; DATOS picot_24
;   0xb84e..0xb88e  (64 bytes)
DATA_picot_24:
	defb 000h,000h,00ch,01eh,010h,01eh,00ch,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b84e  ................
	defb 020h,008h,034h,078h,008h,078h,030h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b85e   .4x.x0.........
	defb 007h,01fh,03fh,07fh,071h,0b7h,0ffh,07fh,000h,000h,000h,000h,000h,000h,000h,000h	; b86e  ..?.q...........
	defb 0e0h,0f8h,0fch,0feh,08eh,0efh,0ffh,0feh,000h,000h,000h,000h,000h,000h,000h,000h	; b87e  ................

; ----------------------------------------------------------------------
; DATOS picot_25
;   0xb88e..0xb8ce  (64 bytes)
DATA_picot_25:
	defb 000h,000h,000h,00ch,01eh,01ah,01ah,01eh,01eh,00ch,000h,000h,000h,000h,000h,000h	; b88e  ................
	defb 030h,008h,000h,030h,078h,058h,058h,078h,078h,030h,000h,000h,000h,000h,000h,000h	; b89e  0..0xXXxx0......
	defb 007h,01fh,03fh,03fh,07fh,07bh,07bh,07fh,07fh,0bfh,0ffh,0f3h,000h,000h,000h,000h	; b8ae  ..??.{{.........
	defb 0e0h,0f8h,0fch,0fch,0feh,0deh,0deh,0feh,0feh,0ffh,0ffh,06fh,000h,000h,000h,000h	; b8be  ...........o....

; ----------------------------------------------------------------------
; DATOS picot_26
;   0xb8ce..0xb90e  (64 bytes)
DATA_picot_26:
	defb 000h,000h,000h,000h,000h,000h,00ch,01eh,01eh,01ah,014h,01ah,00ch,000h,000h,000h	; b8ce  ................
	defb 000h,000h,020h,010h,008h,000h,030h,078h,078h,058h,028h,058h,030h,000h,000h,000h	; b8de  .. ...0xxX(X0...
	defb 000h,007h,00fh,01fh,01fh,03fh,03fh,07fh,07fh,07bh,075h,07bh,0bfh,0ffh,0f3h,060h	; b8ee  .....??..{u{...`
	defb 000h,0e0h,0f0h,0f8h,0fch,0fch,0fch,0feh,0feh,0deh,0aeh,0deh,0ffh,0ffh,06fh,006h	; b8fe  ..............o.

; ----------------------------------------------------------------------
; DATOS picot_27
;   0xb90e..0xb94e  (64 bytes)
DATA_picot_27:
	defb 000h,000h,000h,000h,000h,000h,000h,004h,00eh,01ah,014h,01ah,00ch,000h,000h,000h	; b90e  ................
	defb 000h,000h,008h,004h,004h,000h,030h,078h,078h,058h,028h,058h,030h,000h,000h,000h	; b91e  ......0xxX(X0...
	defb 000h,000h,003h,007h,00fh,00fh,01fh,01fh,03fh,03bh,075h,07bh,0bfh,0ffh,0f3h,060h	; b92e  ........?;u{...`
	defb 000h,0f8h,0fch,0feh,0feh,0feh,0feh,0feh,0feh,0dch,0ach,0deh,0ffh,0ffh,06eh,000h	; b93e  ..............n.

; ----------------------------------------------------------------------
; DATOS picot_28
;   0xb94e..0xb98e  (64 bytes)
DATA_picot_28:
	defb 000h,000h,000h,000h,000h,000h,000h,00ch,01eh,01eh,01ah,014h,01ah,00ch,000h,000h	; b94e  ................
	defb 000h,000h,000h,000h,030h,008h,000h,030h,078h,078h,058h,028h,058h,030h,000h,000h	; b95e  ....0..0xxX(X0..
	defb 000h,000h,000h,000h,007h,01fh,03fh,03fh,07fh,07fh,07bh,075h,07bh,0bfh,0ffh,0f3h	; b96e  ......??..{u{...
	defb 000h,000h,000h,000h,0e0h,0f8h,0fch,0fch,0feh,0feh,0deh,0aeh,0deh,0ffh,0ffh,06fh	; b97e  ...............o

; ----------------------------------------------------------------------
; DATOS picot_29
;   0xb98e..0xb9ce  (64 bytes)
DATA_picot_29:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,004h,00eh,01ah,016h,00ch,000h	; b98e  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,020h,008h,024h,070h,058h,068h,030h,000h	; b99e  ........ .$pXh0.
	defb 000h,000h,000h,000h,000h,000h,000h,000h,007h,01fh,03fh,07fh,07bh,0b7h,0ffh,07fh	; b9ae  ..........?.{...
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0e0h,0f8h,0fch,0feh,0deh,0efh,0ffh,0feh	; b9be  ................

; ----------------------------------------------------------------------
; DATOS picot_30
;   0xb9ce..0xba0e  (64 bytes)
DATA_picot_30:
	defb 000h,000h,000h,000h,000h,000h,000h,004h,00ah,010h,000h,01ah,016h,00ch,000h,000h	; b9ce  ................
	defb 000h,000h,000h,000h,030h,008h,000h,020h,050h,008h,000h,058h,068h,030h,000h,000h	; b9de  ....0.. P..Xh0..
	defb 000h,000h,000h,000h,007h,01fh,03fh,03fh,07fh,07fh,07fh,07bh,077h,0bfh,0ffh,0f3h	; b9ee  ......??...{w...
	defb 000h,000h,000h,000h,0e0h,0f8h,0fch,0fch,0feh,0feh,0feh,0deh,0eeh,0ffh,0ffh,06fh	; b9fe  ...............o

; ----------------------------------------------------------------------
; DATOS picot_31
;   0xba0e..0xba4e  (64 bytes)
DATA_picot_31:
	defb 000h,000h,000h,000h,000h,000h,004h,00eh,01eh,01ah,01ah,00ch,000h,000h,000h,000h	; ba0e  ................
	defb 000h,000h,020h,010h,008h,000h,020h,070h,078h,058h,058h,030h,000h,000h,000h,000h	; ba1e  .. ... pxXX0....
	defb 000h,007h,00fh,01fh,01fh,03fh,03fh,07fh,07fh,071h,071h,07fh,03fh,0ffh,0ffh,07dh	; ba2e  .....??..qq.?..}
	defb 000h,0e0h,0f0h,0f8h,0fch,0fch,0fch,0feh,0feh,08eh,08eh,0feh,0feh,0ffh,0ffh,05eh	; ba3e  ...............^

; ----------------------------------------------------------------------
; DATOS picot_32
;   0xba4e..0xba8e  (64 bytes)
DATA_picot_32:
	defb 000h,000h,000h,000h,000h,000h,004h,00ah,010h,002h,01ah,00ch,000h,000h,000h,000h	; ba4e  ................
	defb 000h,000h,020h,008h,004h,000h,020h,050h,008h,040h,058h,030h,000h,000h,000h,000h	; ba5e  .. ... P.@X0....
	defb 000h,000h,00fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,073h,07fh,03fh,0ffh,0ffh,07ah	; ba6e  ...?......s.?..z
	defb 000h,000h,0f0h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ceh,0feh,0feh,0ffh,0ffh,0beh	; ba7e  ................

; ----------------------------------------------------------------------
; DATOS picot_33
;   0xba8e..0xbace  (64 bytes)
DATA_picot_33:
	defb 000h,000h,000h,000h,000h,000h,004h,00ah,010h,000h,012h,00ch,000h,004h,00ch,000h	; ba8e  ................
	defb 000h,000h,020h,010h,008h,000h,020h,050h,008h,000h,048h,030h,000h,000h,000h,000h	; ba9e  .. ... P..H0....
	defb 000h,007h,00fh,01fh,01fh,03fh,03fh,07fh,07fh,07fh,07fh,07fh,03fh,0ffh,0ffh,07dh	; baae  .....??.....?..}
	defb 000h,0e0h,0f0h,0f8h,0fch,0fch,0fch,0feh,0feh,0feh,0feh,0feh,0feh,0ffh,0ffh,05eh	; babe  ...............^

; ----------------------------------------------------------------------
; DATOS picot_34
;   0xbace..0xbb0e  (64 bytes)
DATA_picot_34:
	defb 000h,000h,000h,000h,000h,000h,004h,00eh,01eh,01ah,01ah,00ch,000h,000h,000h,00eh	; bace  ................
	defb 000h,000h,020h,008h,004h,000h,020h,070h,078h,058h,058h,030h,000h,000h,000h,000h	; bade  .. ... pxXX0....
	defb 000h,000h,00fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0fbh,07bh,07fh,03fh,0ffh,0ffh,07ah	; baee  ...?......{.?..z
	defb 000h,000h,0f0h,0fch,0feh,0feh,0ffh,0ffh,0ffh,0dfh,0deh,0feh,0feh,0ffh,0ffh,0beh	; bafe  ................

; ----------------------------------------------------------------------
; DATOS picot_35
;   0xbb0e..0xbb4e  (64 bytes)
DATA_picot_35:
	defb 000h,000h,000h,000h,001h,003h,004h,007h,007h,003h,000h,000h,000h,000h,000h,000h	; bb0e  ................
	defb 000h,000h,018h,004h,082h,0c8h,05ch,050h,0a8h,0bch,038h,000h,000h,000h,000h,000h	; bb1e  ......\P..8.....
	defb 000h,000h,003h,00fh,01fh,01fh,03ch,03fh,07fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,058h	; bb2e  ......<?.......X
	defb 000h,000h,0fch,0feh,0ffh,0ffh,07fh,063h,0ebh,0fbh,0ffh,0feh,0feh,0fch,0f8h,0f0h	; bb3e  .......c........

; ----------------------------------------------------------------------
; DATOS picot_36
;   0xbb4e..0xbb8e  (64 bytes)
DATA_picot_36:
	defb 000h,001h,002h,005h,007h,007h,003h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb4e  ................
	defb 030h,0cch,052h,08ch,0deh,0beh,09ch,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb5e  0.R.............
	defb 001h,007h,00eh,00dh,01fh,01fh,01fh,03fh,03fh,03fh,03fh,03fh,03fh,07fh,07dh,078h	; bb6e  .......??????.}x
	defb 0fch,0feh,072h,0adh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0feh,0fch,0fch,0fch,07ch,038h	; bb7e  ..r...........|8

; ----------------------------------------------------------------------
; DATOS especie_6_0
;   0xbb8e..0xbbae  (32 bytes)
DATA_especie_6_0:
	defb 000h,000h,018h,03ch,03ch,07ch,078h,0e7h	; bb8e  ...<<|x.
	defb 0ebh,04ah,00ah,0cfh,0e7h,073h,079h,0ach	; bb96  .J...sy.
	defb 000h,000h,018h,03ch,03ch,03eh,01eh,0e7h	; bb9e  ...<<>..
	defb 037h,072h,0f0h,0f7h,0e7h,0ceh,09ch,02bh	; bba6  7r.....+

; ----------------------------------------------------------------------
; DATOS especie_6_1
;   0xbbae..0xbbce  (32 bytes)
DATA_especie_6_1:
	defb 06fh,0d6h,0d4h,0d5h,0dfh,0efh,067h,003h	; bbae  o.....g.
	defb 060h,070h,070h,070h,030h,038h,054h,050h	; bbb6  `ppp08TP
	defb 098h,0bch,0bch,0bch,0bch,0dch,09ch,000h	; bbbe  ........
	defb 018h,03ch,03ch,038h,038h,030h,078h,0a8h	; bbc6  .<<880x.

; ----------------------------------------------------------------------
; DATOS especie_6_2
;   0xbbce..0xbbee  (32 bytes)
DATA_especie_6_2:
	defb 00fh,044h,0ddh,0dfh,0dfh,0efh,0e7h,063h	; bbce  .D.....c
	defb 010h,038h,03ch,01ch,00eh,007h,00ah,001h	; bbd6  .8<.....
	defb 000h,0b0h,078h,078h,078h,078h,078h,030h	; bbde  ..xxxxx0
	defb 008h,038h,03ch,01ch,00eh,00eh,015h,004h	; bbe6  .8<.....

; ----------------------------------------------------------------------
; DATOS especie_5_0
;   0xbbee..0xbc0e  (32 bytes)
DATA_especie_5_0:
	defb 000h,000h,000h,000h,000h,00fh,01ch,068h	; bbee  .......h
	defb 0f3h,067h,01bh,07ch,03fh,06bh,092h,06dh	; bbf6  .g.|?k.m
	defb 000h,000h,000h,000h,000h,000h,078h,0e6h	; bbfe  ......x.
	defb 05fh,0bfh,07fh,0feh,0b6h,06ch,088h,067h	; bc06  _....l.g

; ----------------------------------------------------------------------
; DATOS especie_5_1
;   0xbc0e..0xbc2e  (32 bytes)
DATA_especie_5_1:
	defb 001h,033h,079h,034h,00eh,007h,00fh,01fh	; bc0e  .3y4....
	defb 01fh,01fh,035h,05fh,0b5h,0aah,089h,044h	; bc16  ..5_...D
	defb 080h,0c0h,0a0h,070h,038h,0b8h,0fch,0fch	; bc1e  ...p8...
	defb 0fch,0f8h,0ach,0f2h,056h,054h,02ah,081h	; bc26  ....VT*.

; ----------------------------------------------------------------------
; DATOS especie_5_2
;   0xbc2e..0xbc4e  (32 bytes)
DATA_especie_5_2:
	defb 003h,007h,003h,00ch,01ch,03bh,07fh,07fh	; bc2e  .....;..
	defb 07fh,07fh,036h,014h,014h,012h,009h,001h	; bc36  ..6.....
	defb 000h,098h,03ch,058h,0e0h,0e0h,0d0h,0f8h	; bc3e  ..<X....
	defb 0f8h,0f8h,0bch,094h,052h,04ah,04ah,021h	; bc46  ....RJJ!

; ----------------------------------------------------------------------
; DATOS especie_0_0: Tambien especie_1_0, especie_2_0
;   0xbc4e..0xbc6e  (32 bytes)
DATA_especie_0_0:
	defb 000h,000h,000h,007h,003h,08dh,0ceh,0eeh	; bc4e  ........
	defb 0eeh,0eeh,0f6h,06ah,075h,02ah,015h,002h	; bc56  ...ju*..
	defb 000h,000h,000h,001h,083h,0cfh,0feh,0feh	; bc5e  ........
	defb 0feh,0fch,07ch,0bch,078h,0b0h,060h,080h	; bc66  ..|.x.`.

; ----------------------------------------------------------------------
; DATOS especie_0_1: Tambien especie_1_1, especie_2_1
;   0xbc6e..0xbc8e  (32 bytes)
DATA_especie_0_1:
	defb 000h,000h,00fh,030h,06eh,06fh,0efh,0e7h	; bc6e  ...0no..
	defb 0eah,0e5h,06ah,025h,002h,000h,000h,000h	; bc76  ..j%....
	defb 000h,000h,0c0h,0f8h,07ch,03eh,03eh,05eh	; bc7e  ....|>>^
	defb 09eh,05ch,09ch,058h,098h,010h,000h,000h	; bc86  .\.X....

; ----------------------------------------------------------------------
; DATOS especie_0_2: Tambien especie_1_2, especie_2_2
;   0xbc8e..0xbcae  (32 bytes)
DATA_especie_0_2:
	defb 01fh,033h,06dh,06dh,06dh,06dh,065h,061h	; bc8e  .3mmmmea
	defb 071h,073h,073h,073h,033h,037h,016h,014h	; bc96  qsss37..
	defb 000h,0c0h,0f0h,0f8h,0fch,0fch,0fch,0f8h	; bc9e  ........
	defb 0f8h,0f0h,0e0h,0c0h,080h,000h,000h,000h	; bca6  ........

; ----------------------------------------------------------------------
; DATOS especie_7_0
;   0xbcae..0xbcce  (32 bytes)
DATA_especie_7_0:
	defb 000h,000h,000h,000h,007h,01dh,038h,03dh	; bcae  ......8=
	defb 067h,067h,05eh,04ch,03ah,003h,01eh,009h	; bcb6  gg^L:...
	defb 000h,000h,000h,000h,0e0h,0f8h,0fch,0dch	; bcbe  ........
	defb 07ch,0f8h,0e0h,0e0h,060h,030h,0b0h,0f8h	; bcc6  |...`0..

; ----------------------------------------------------------------------
; DATOS especie_7_1
;   0xbcce..0xbcee  (32 bytes)
DATA_especie_7_1:
	defb 00fh,03fh,04fh,049h,0f9h,0ffh,07dh,003h	; bcce  .?OI..}.
	defb 01bh,00dh,001h,002h,006h,018h,073h,016h	; bcd6  ......s.
	defb 080h,0e0h,0f0h,038h,03ch,0fch,05ch,0ech	; bcde  ...8<.\.
	defb 0fch,0b0h,0c0h,0c0h,070h,0e0h,080h,080h	; bce6  ....p...

; ----------------------------------------------------------------------
; DATOS especie_7_2
;   0xbcee..0xbd0e  (32 bytes)
DATA_especie_7_2:
	defb 01bh,03fh,039h,039h,01fh,00fh,007h,00bh	; bcee  .?99....
	defb 00ch,006h,002h,001h,000h,000h,001h,000h	; bcf6  ........
	defb 080h,0e0h,0f0h,0f0h,038h,038h,0c8h,078h	; bcfe  ....88.x
	defb 0f0h,0e0h,0e8h,078h,0b8h,088h,0dch,054h	; bd06  ...x...T

; ----------------------------------------------------------------------
; DATOS especie_3_1: Tambien especie_4_1, especie_8_1
;   0xbd0e..0xbd2e  (32 bytes)
DATA_especie_3_1:
	defb 000h,001h,003h,007h,003h,07bh,03dh,00eh	; bd0e  .....{=.
	defb 033h,0fch,0e3h,007h,006h,006h,00eh,01eh	; bd16  3.......
	defb 040h,0e0h,060h,070h,0e0h,0deh,03ch,0f0h	; bd1e  @.`p..<.
	defb 0cch,01eh,0a6h,077h,0e3h,0f8h,070h,0e0h	; bd26  ...w..p.

; ----------------------------------------------------------------------
; DATOS especie_3_2: Tambien especie_4_2, especie_8_2
;   0xbd2e..0xbd4e  (32 bytes)
DATA_especie_3_2:
	defb 000h,003h,006h,00eh,007h,0f7h,03ah,00dh	; bd2e  ......:.
	defb 037h,010h,00eh,01eh,03ch,038h,078h,0f8h	; bd36  7...<8x.
	defb 080h,0c0h,040h,060h,0c0h,03ch,0f0h,0e8h	; bd3e  ..@`.<..
	defb 098h,038h,0b8h,070h,0ech,05ch,00ch,004h	; bd46  .8.p.\..

; ----------------------------------------------------------------------
; DATOS especie_3_0: Tambien especie_4_0, especie_8_0
;   0xbd4e..0xbd6e  (32 bytes)
DATA_especie_3_0:
	defb 000h,001h,002h,006h,003h,07bh,01dh,026h	; bd4e  .....{.&
	defb 0f3h,0e4h,004h,003h,007h,007h,00fh,01fh	; bd56  ........
	defb 040h,0e0h,060h,070h,0e0h,09eh,078h,0e4h	; bd5e  @.`p..x.
	defb 09eh,067h,0e3h,0c0h,0a0h,070h,030h,010h	; bd66  .g...p0.

; ----------------------------------------------------------------------
; DATOS estallido_1
;   0xbd6e..0xbd8e  (32 bytes)
DATA_estallido_1:
	defb 004h,012h,005h,0aah,013h,095h,02ah,017h	; bd6e  ......*.
	defb 00bh,056h,00bh,015h,0a2h,008h,010h,009h	; bd76  .V......
	defb 080h,020h,004h,050h,0a5h,0dah,0b4h,0e8h	; bd7e  . .P....
	defb 0d5h,0f2h,0a8h,054h,029h,094h,040h,010h	; bd86  ...T).@.

; ----------------------------------------------------------------------
; DATOS estallido_2
;   0xbd8e..0xbdae  (32 bytes)
DATA_estallido_2:
	defb 000h,008h,000h,022h,080h,001h,000h,008h	; bd8e  ..."....
	defb 010h,080h,002h,040h,001h,000h,020h,004h	; bd96  ...@.. .
	defb 080h,008h,020h,000h,008h,004h,021h,082h	; bd9e  .. ...!.
	defb 000h,090h,008h,001h,004h,040h,010h,000h	; bda6  .....@..

; ----------------------------------------------------------------------
; DATOS especie_9_0: Tambien especie_10_0, especie_11_0
;   0xbdae..0xbdce  (32 bytes)
DATA_especie_9_0:
	defb 000h,000h,001h,002h,004h,008h,00fh,01fh	; bdae  ........
	defb 018h,000h,001h,001h,001h,000h,00fh,01fh	; bdb6  ........
	defb 01ch,078h,0f0h,070h,070h,0f0h,0e0h,018h	; bdbe  .x.pp...
	defb 0f8h,0fch,07ch,07eh,03ch,0b8h,0b0h,0cch	; bdc6  ..|~<...

; ----------------------------------------------------------------------
; DATOS especie_9_3: Tambien especie_10_3, especie_11_3
;   0xbdce..0xbdee  (32 bytes)
DATA_especie_9_3:
	defb 037h,060h,080h,000h,000h,000h,000h,000h	; bdce  7`......
	defb 001h,003h,001h,000h,000h,000h,000h,003h	; bdd6  ........
	defb 0dch,03eh,07eh,03eh,040h,07ch,0f8h,070h	; bdde  .>~>@|.p
	defb 0a0h,0c0h,060h,0e0h,070h,070h,0f0h,0f0h	; bde6  ..`.pp..

; ----------------------------------------------------------------------
; DATOS especie_9_2: Tambien especie_10_2, especie_11_2
;   0xbdee..0xbe0e  (32 bytes)
DATA_especie_9_2:
	defb 000h,003h,00fh,013h,023h,047h,07fh,0f8h	; bdee  ....#G..
	defb 0c7h,007h,00bh,08bh,089h,0c5h,0cdh,05eh	; bdf6  .......^
	defb 0e0h,0c0h,080h,080h,080h,080h,000h,0c0h	; bdfe  ........
	defb 0c0h,0e0h,0e0h,0f0h,0e0h,0c0h,080h,060h	; be06  .......`

; ----------------------------------------------------------------------
; DATOS especie_9_5: Tambien especie_10_5, especie_11_5
;   0xbe0e..0xbe2e  (32 bytes)
DATA_especie_9_5:
	defb 07eh,079h,023h,005h,00eh,01eh,004h,018h	; be0e  ~y#.....
	defb 038h,000h,038h,038h,038h,038h,078h,0f8h	; be16  8.8888x.
	defb 0e0h,0f0h,0f0h,0f0h,000h,0f0h,0f0h,000h	; be1e  ........
	defb 070h,068h,01ch,03fh,00fh,007h,00eh,01ch	; be26  ph.?....

; ----------------------------------------------------------------------
; DATOS especie_9_1: Tambien especie_10_1, especie_11_1
;   0xbe2e..0xbe4e  (32 bytes)
DATA_especie_9_1:
	defb 000h,000h,001h,002h,004h,008h,00fh,01fh	; be2e  ........
	defb 018h,000h,001h,001h,001h,080h,06fh,03fh	; be36  ......o?
	defb 01ch,078h,0f0h,070h,070h,0f0h,0e0h,018h	; be3e  .x.pp...
	defb 0f8h,0fch,07ch,07eh,03ch,0b8h,0b0h,0cch	; be46  ..|~<...

; ----------------------------------------------------------------------
; DATOS especie_9_4: Tambien especie_10_4, especie_11_4
;   0xbe4e..0xbe6e  (32 bytes)
DATA_especie_9_4:
	defb 017h,000h,000h,001h,007h,00fh,013h,018h	; be4e  ........
	defb 006h,00eh,007h,007h,00fh,01ch,000h,000h	; be56  ........
	defb 0dch,03eh,07eh,0beh,0c0h,0dch,03ch,038h	; be5e  .>~...<8
	defb 048h,070h,02ch,01ch,00eh,00eh,01eh,07eh	; be66  Hp,....~

; ----------------------------------------------------------------------
; DATOS especie_12_0: Tambien especie_13_0, especie_14_0
;   0xbe6e..0xbe8e  (32 bytes)
DATA_especie_12_0:
	defb 000h,003h,006h,00dh,00bh,00bh,00dh,00eh	; be6e  ........
	defb 00fh,000h,00ah,01fh,06fh,033h,03ch,0ffh	; be76  ....o3<.
	defb 000h,0e0h,030h,0d8h,0e8h,0e8h,0d8h,038h	; be7e  ..0....8
	defb 0f8h,000h,0a8h,0cch,0b4h,074h,0ech,0dch	; be86  .....t..

; ----------------------------------------------------------------------
; DATOS especie_12_3: Tambien especie_13_3, especie_14_3
;   0xbe8e..0xbeae  (32 bytes)
DATA_especie_12_3:
	defb 007h,019h,01eh,01fh,000h,00fh,00fh,00fh	; be8e  ........
	defb 00fh,000h,00eh,01eh,00eh,0f0h,0fch,0fch	; be96  ........
	defb 0bch,07ch,0fch,0fch,000h,03ch,03ch,03ch	; be9e  .|...<<<
	defb 01eh,000h,00eh,00fh,00fh,077h,078h,07fh	; bea6  .....wx.

; ----------------------------------------------------------------------
; DATOS especie_12_1: Tambien especie_13_1, especie_14_1
;   0xbeae..0xbece  (32 bytes)
DATA_especie_12_1:
	defb 000h,003h,004h,00bh,004h,004h,00bh,00ch	; beae  ........
	defb 00fh,000h,00ah,01eh,01eh,01eh,01eh,060h	; beb6  .......`
	defb 000h,0e0h,0f0h,078h,0b8h,0b8h,078h,0f8h	; bebe  ...x..x.
	defb 0f8h,000h,0a8h,01ch,0dch,0dch,0dch,0dch	; bec6  ........

; ----------------------------------------------------------------------
; DATOS especie_12_4: Tambien especie_13_4, especie_14_4
;   0xbece..0xbeee  (32 bytes)
DATA_especie_12_4:
	defb 01fh,03fh,070h,00fh,000h,00fh,007h,007h	; bece  .?p.....
	defb 007h,000h,003h,003h,000h,01bh,01bh,01bh	; bed6  ........
	defb 0dch,0dch,01ch,0fch,000h,03ch,03ch,0bch	; bede  .....<<.
	defb 0b8h,000h,0b8h,0b8h,038h,0d8h,0c0h,0f8h	; bee6  ....8...

; ----------------------------------------------------------------------
; DATOS especie_12_2: Tambien especie_13_2, especie_14_2
;   0xbeee..0xbf0e  (32 bytes)
DATA_especie_12_2:
	defb 000h,007h,003h,00dh,00eh,00eh,00dh,003h	; beee  ........
	defb 00fh,000h,00ah,01ch,01bh,01bh,01dh,01eh	; bef6  ........
	defb 000h,0e0h,0f0h,0f8h,0f8h,0f8h,0f8h,0f8h	; befe  ........
	defb 0f8h,000h,0a8h,0fch,07ch,0bch,0dch,0ech	; bf06  ....|...

; ----------------------------------------------------------------------
; DATOS especie_12_5: Tambien especie_13_5, especie_14_5
;   0xbf0e..0xbf2e  (32 bytes)
DATA_especie_12_5:
	defb 01dh,013h,00fh,01bh,003h,006h,008h,001h	; bf0e  ........
	defb 003h,000h,007h,007h,007h,03bh,03ch,03fh	; bf16  .....;<?
	defb 0dch,0bch,07ch,07ch,000h,0f8h,0f0h,0f0h	; bf1e  ..||....
	defb 0e0h,0c0h,018h,0bch,08eh,096h,038h,0beh	; bf26  ......8.

; ----------------------------------------------------------------------
; DATOS resplandor_dibujo
;   0xbf2e..0xbf6e  (64 bytes)
DATA_resplandor_dibujo:
	defb 010h,080h,004h,001h,040h,004h,020h,080h	; bf2e  ....@. .
	defb 000h,048h,000h,002h,040h,008h,040h,001h	; bf36  .H..@.@.
	defb 010h,000h,044h,000h,008h,002h,040h,010h	; bf3e  ..D...@.
	defb 000h,002h,010h,000h,041h,008h,042h,008h	; bf46  ....A.B.
	defb 000h,003h,00fh,01fh,03fh,03fh,07fh,07fh	; bf4e  ....??..
	defb 07fh,07fh,03fh,03fh,07fh,0ffh,0ffh,07ch	; bf56  ..??...|
	defb 000h,0c0h,0f0h,0f8h,0fch,0fch,0feh,0feh	; bf5e  ........
	defb 0feh,0feh,0fch,0fch,0feh,0ffh,0ffh,01eh	; bf66  ........

; ======================================================================
; CODIGO 0xbf6e..0xbffc  (142 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== BIBLIOTECA DEL COMPILADOR =====
; ----------------------------------------------------------------------
compara_con_signo:		; HL contra DE, con signo: acarreo si HL es menor
	ld a,h			;bf6e
	xor d			;bf6f   ; si son del mismo signo
	jp p,mismo_signo		;bf70
	ld a,d			;bf73
	cp h			;bf74
	ret			;bf75
mismo_signo:
	ld a,h			;bf76
	cp d			;bf77
	ret nz			;bf78
	ld a,l			;bf79
	cp e			;bf7a
	ret			;bf7b
parte_por_potencia:		; A entre dos, B veces
	inc b			;bf7c
otra_mitad:
	dec b			;bf7d
	ret z			;bf7e
	and a			;bf7f
	rra			;bf80
	jp otra_mitad		;bf81   ; y otra vuelta
corre_hl:		; HL entre dos, B veces
	inc b			;bf84
otra_mitad_de_hl:
	dec b			;bf85
	ret z			;bf86
	and a			;bf87
	ld a,h			;bf88
	rra			;bf89
	ld h,a			;bf8a
	ld a,l			;bf8b
	rra			;bf8c
	ld l,a			;bf8d
	jp otra_mitad_de_hl		;bf8e   ; y otra vuelta
por_potencia:		; A por dos, B veces
	inc b			;bf91
otro_doble:
	dec b			;bf92
	ret z			;bf93
	add a,a			;bf94
	jp otro_doble		;bf95   ; y otra vuelta
divide_8:		; A entre B: el cociente en A y el resto en B
	ld l,a			;bf98
	ld h,000h		;bf99
	ld c,008h		;bf9b   ; ocho bits
otro_bit_de_8:
	add hl,hl			;bf9d
	ld a,h			;bf9e
	jp c,cabe_en_8		;bf9f
	cp b			;bfa2
	jp c,cuenta_de_8		;bfa3
cabe_en_8:
	sub b			;bfa6
	inc l			;bfa7
	ld h,a			;bfa8
cuenta_de_8:
	dec c			;bfa9
	jp nz,otro_bit_de_8		;bfaa
	ld a,l			;bfad
	ld b,h			;bfae
	ret			;bfaf
divide_con_signo:		; HL entre DE, con signo; el resto en DE
	ld a,h			;bfb0
	or a			;bfb1
	push af			;bfb2
	xor d			;bfb3   ; el signo del cociente
	push af			;bfb4
	call valor_absoluto		;bfb5   ; los dos, en positivo
	ex de,hl			;bfb8
	call valor_absoluto		;bfb9
	ex de,hl			;bfbc
	call divide_16		;bfbd   ; sin signo
	pop af			;bfc0
	call m,cambia_el_signo		;bfc1   ; y se pone el signo
	pop af			;bfc4
	ex de,hl			;bfc5
	call m,cambia_el_signo		;bfc6
	ex de,hl			;bfc9
	ret			;bfca
valor_absoluto:
	ld a,h			;bfcb
	or a			;bfcc
	ret p			;bfcd
cambia_el_signo:
	dec hl			;bfce
	ld a,l			;bfcf
	cpl			;bfd0
	ld l,a			;bfd1
	ld a,h			;bfd2
	cpl			;bfd3
	ld h,a			;bfd4
	ret			;bfd5
divide_16:		; HL entre DE sin signo: el cociente en HL y el resto en DE
	ld b,d			;bfd6
	ld c,e			;bfd7
	ld de,00000h		;bfd8
	ld a,010h		;bfdb   ; dieciseis bits
otro_bit_de_16:
	push af			;bfdd
	add hl,hl			;bfde
	ld a,e			;bfdf
	rla			;bfe0
	ld e,a			;bfe1
	ld a,d			;bfe2
	rla			;bfe3
	ld d,a			;bfe4
	jp c,cabe_en_16		;bfe5
	ld a,e			;bfe8
	sub c			;bfe9   ; la resta de 16 bits, para comparar
	ld a,d			;bfea
	sbc a,b			;bfeb
	jp c,cuenta_de_16		;bfec
cabe_en_16:
	ld a,e			;bfef
	sub c			;bff0
	ld e,a			;bff1
	ld a,d			;bff2
	sbc a,b			;bff3
	ld d,a			;bff4
	inc l			;bff5
cuenta_de_16:
	pop af			;bff6
	dec a			;bff7
	jp nz,otro_bit_de_16		;bff8
	ret			;bffb

; ----------------------------------------------------------------------
; DATOS relleno: Ceros hasta el final
;   0xbffc..0xc000  (4 bytes)
DATA_relleno:
	defb 000h,000h,000h,000h	; bffc
