.global ocultar_mensaje
.global extraer_mensaje

.equ MAX_MENSAJE, 100
.equ MASCARA_LIMPIAR, 0xFE

.section .bss

    // 8 bytes para almacenar los valores orignales de los canales
    // 8 bytes para almacenar los valores modificados
    traza_segundo_lsb: .skip 16

.section .rodata

    separador_lsb: .ascii " -> "
    salto_lsb: .ascii "\n"

    mensaje_segunda_letra: .ascii "Segunda letra: "
    len_segunda_letra = . - mensaje_segunda_letra

    mensaje_binario_letra: .ascii "Binario de la segunda letra: "
    len_binario_letra = . - mensaje_binario_letra

    //orden_canales_lsb: .ascii "R B G R B G R B "


.section .text

// Ocultar mensaje mediante LSB
// x0 = direccion del primer pixel
// x1 = ancho
// x2 = alto
// x3 = stride
// x4 = direccion del mensaje
// x5 = longitud del mensaje

ocultar_mensaje:

    // Validar longitud maxima
    cmp x5, #MAX_MENSAJE
    b.hi mensaje_invalido

    // Calcular bytes utiles por fila, sin padding
    add x6, x1, x1, lsl #1

    // Calcular capacidad total en bits
    mul x7, x6, x2

    // Calcular bits requeridos
    add x8, x5, #1
    lsl x8, x8, #3

    // Comprobar capacidad
    cmp x8, x7
    b.hi mensaje_sin_espacio

    // Validar caracteres ASCII
    mov x10, #0

validar_ascii:

    cmp x10, x5
    b.hs iniciar_ocultamiento

    ldrb w11, [x4, x10]

    cbz w11, mensaje_invalido

    cmp w11, #127
    b.hi mensaje_invalido

    add x10, x10, #1
    b validar_ascii

iniciar_ocultamiento:

    // Direccion de la fila actual
    mov x7, x0

    // Posicion dentro de la fila
    mov x9, #0

    // Indice del caracter
    mov x10, #0

ocultar_caracter:

    // Comprobar si llegamos al final
    cmp x10, x5
    b.eq ocultar_terminador

    // Leer caracter ASCII
    ldrb w11, [x4, x10]

    b preparar_bits

ocultar_terminador:

    // Ocultar byte nulo
    mov w11, #0

preparar_bits:

    // Cada caracter contiene 8 bits
    mov x12, #8

ocultar_bit:

    // Leer byte original
    ldrb w14, [x7, x9]

    // Conservar valor original
    mov w13, w14

    // Obtener bit del caracter
    and w15, w11, #1

    // Limpiar LSB del byte original
    and w14, w14, #MASCARA_LIMPIAR

    // Insertar bit del mensaje
    orr w14, w14, w15

    // Verificar si estamos en el segundo caracter
    cmp x10, #1
    b.ne ocultar_escribir_bit

    // Evitar registrar el terminador nulo
    cmp x10, x5
    b.hs ocultar_escribir_bit

    // Calcular posicion dentro de la traza
    mov x16, #8
    sub x16, x16, x12

    // Multiplicar posicion por 2
    lsl x16, x16, #1

    // Obtener direccion de la traza
    ldr x17, =traza_segundo_lsb
    add x17, x17, x16

    // Guardar valor original y modificado
    strb w13, [x17]
    strb w14, [x17, #1]

    ocultar_escribir_bit:

        // Modificar byte de la imagen
        strb w14, [x7, x9]

    // Preparar siguiente bit
    lsr w11, w11, #1

    // Avanzar al siguiente byte
    add x9, x9, #1

    // Verificar final de fila
    cmp x9, x6
    b.ne continuar_ocultamiento

    // Saltar padding
    add x7, x7, x3
    mov x9, #0

continuar_ocultamiento:

    subs x12, x12, #1
    b.ne ocultar_bit

    // Verificar si ocultamos el terminador
    cmp x10, x5
    b.eq mensaje_ocultado

    // Avanzar al siguiente caracter
    add x10, x10, #1
    b ocultar_caracter

mensaje_ocultado:

    // Verificar que exista una segunda letra
    cmp x5, #2
    b.lo retornar_ocultamiento

    // Preservar registros y direccion de retorno
    stp x19, x20, [sp, #-32]!
    stp x21, x30, [sp, #16]

    // Obtener direccion de la traza
    ldr x19, =traza_segundo_lsb

    // Cantidad de pares a imprimir
    mov x20, #8

    // Guardar direccion de la segunda letra
    add x21, x4, #1

    // Mostrar encabezado
    ldr x0, =mensaje_segunda_letra
    mov x1, #len_segunda_letra
    bl imprimir_texto

    // Imprimir segunda letra
    mov x0, x21
    mov x1, #1
    bl imprimir_texto

    // Imprimir salto de linea
    ldr x0, =salto_lsb
    mov x1, #1
    bl imprimir_texto

imprimir_traza_lsb:

    // Imprimir byte original
    ldrb w0, [x19]
    bl imprimir_binario8

    // Imprmir separador
    ldr x0, =separador_lsb
    mov x1, #4
    bl imprimir_texto

    // Imprimir byte modificado
    ldrb w0, [x19, #1]
    bl imprimir_binario8

    // Imprmir salto de linea
    ldr x0, =salto_lsb
    mov x1, #1
    bl imprimir_texto

    // Avanzar al siguiente par
    add x19, x19, #2

    // Repetir hasta imprimir los 8 pares
    subs x20, x20, #1
    b.ne imprimir_traza_lsb

    // Mostrar encabezado del binario
    ldr x0, =mensaje_binario_letra
    mov x1, #len_binario_letra
    bl imprimir_texto

    // Imprimir segunda letra en binario
    ldrb w0, [x21]
    bl imprimir_binario8

    // Imprimir salto de linea
    ldr x0, =salto_lsb
    mov x1, #1
    bl imprimir_texto

    // Recuperar registros
    ldp x21, x30, [sp, #16]
    ldp x19, x20, [sp], #32

retornar_ocultamiento:

    mov x0, #0
    ret

mensaje_sin_espacio:

    mov x0, #-1
    ret

mensaje_invalido:

    mov x0, #-2
    ret

// Extraer mensaje mediante LSB
// x0 = direccion del primer pixel
// x1 = ancho
// x2 = alto absoluto
// x3 = stride
// x4 = direccion del buffer del mensaje

// Retorno:
// x0 >= 0 = cantidad de caracteres extraidos
// x0 = -1 = mensaje invalido o incompleto

extraer_mensaje:

    // Calcular bytes utiles por fila
    add x6, x1, x1, lsl #1

    // Calcular total de bytes utiles
    mul x7, x6, x2

    // Guardar direccion de la fila
    mov x8, x0

    // Posicion dentro de la fila
    mov x9, #0

    // Contador de caracteres extraidos
    mov x10, #0

extraer_caracter:

    // Verificar que existan 8 bytes disponibles
    cmp x7, #8
    b.lo extraccion_invalida

    // Posicion del bit
    mov x11, #0

    // Caracter que estamos reconstruyendo
    mov w12, #0

extraer_bit:

    // Leer byte de color
    ldrb w13, [x8, x9]

    // Obtener el bit menos significativo
    and w14, w13, #1

    // Colocar el bit en su posicion
    lsl w14, w14, w11

    // Incorporar el bit al caracter
    orr w12, w12, w14

    // Reducir bytes disponibles
    sub x7, x7, #1

    // Avanzar al siguiente byte
    add x9, x9, #1

    // Verificar fin de fila
    cmp x9, x6
    b.ne continuar_extraccion

    // Avanzar a la siguiente fila
    add x8, x8, x3

    // Reiniciar posicion
    mov x9, #0

continuar_extraccion:

    // Avanzar al siguiente bit
    add x11, x11, #1

    cmp x11, #8
    b.ne extraer_bit

    // Verificar terminador nulo
    cbz w12, extraccion_correcta

    // Validar caracter ASCII
    cmp w12, #127
    b.hi extraccion_invalida

    // Verificar limite de caracteres
    cmp x10, #MAX_MENSAJE
    b.hs extraccion_invalida

    // Guardar caracter en el buffer
    strb w12, [x4, x10]

    // Incrementar contador
    add x10, x10, #1

    b extraer_caracter

extraccion_correcta:

    // Agregar terminador nulo al buffer
    strb wzr, [x4, x10]

    // Retornar longitud del mensaje
    mov x0, x10
    ret

extraccion_invalida:

    // Retornar error
    mov x0, #-1
    ret
