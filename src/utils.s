.global imprimir_texto
.global imprimir_entero
.global imprimir_lista_u32
.global leer_linea
.global imprimir_binario8
.global validar_extension_bmp

.equ SYS_WRITE, 64
.equ STDOUT, 1

.equ SYS_READ, 63
.equ STDIN, 0

.section .text

// Imprimir texto
// x0 = direccion del texto
// x1 = longitud del texto

imprimir_texto:

    mov x2, x1
    mov x1, x0
    mov x0, #STDOUT
    mov x8, #SYS_WRITE
    svc #0

    ret

// Imprimir entero sin signo
// x0 = numero que queremos imprimir

imprimir_entero:

    // Reservar memoria temporal en la pila
    sub sp, sp, #32

    // Guardar el numero 
    mov x9, x0

    // Divisor decimal
    mov x10, #10

    // Apuntar al final del espacio reservado
    add x1, sp, #32

    // Contador de caracteres
    mov x2, #0

convertir_entero:

    // Obtener cociente
    udiv x11, x9, x10

    // Obtener residuo
    msub x12, x11, x10, x9

    // Convertir residuo a ASCII
    add x12, x12, #48

    // Guardar caracter
    sub x1, x1, #1
    strb w12, [x1]

    // Incrementar longitud
    add x2, x2, #1

    // Actualizar numero
    mov x9, x11

    // Continuar mientras el numero no sea cero
    cbnz x9, convertir_entero

    // Imprimir numero convertido
    mov x0, #STDOUT
    mov x8, #SYS_WRITE
    svc #0

    // Liberar memoria temporal
    add sp, sp, #32

    ret

.section .rodata
    separador_lista: .ascii " "
    salto_lista: .ascii "\n"

.section .text

// Imprimir lista de enteros de 32 bits
// x0 = direccion de la lista
// x1 = cantidad de valores

imprimir_lista_u32:

    stp x19, x20, [sp, #-32]!
    str x30, [sp, #16]

    mov x19, x0
    mov x20, x1

    cbz x20, fin_lista

imprimir_lista_ciclo:

    ldr w0, [x19]
    bl imprimir_entero

    ldr x0, =separador_lista
    mov x1, #1
    bl imprimir_texto

    add x19, x19, #4

    subs x20, x20, #1
    b.ne imprimir_lista_ciclo

fin_lista:

    ldr x0, =salto_lista
    mov x1, #1
    bl imprimir_texto

    ldr x30, [sp, #16]
    ldp x19, x20, [sp], #32

    ret

// Leer una linea desde STDIN
// x0 = direccion del buffer
// x1 = capacidad del buffer
// Retorno:
// x0 >= 0 = longitud de la linea
// x0 = -1 = entrada invalida o demasiado larga 
// x0 = -2 = fin de entrada (EOF)
// x0 = -3 = error de lectura

leer_linea:

    // Validar capacidad
    cbz x1, linea_capacidad_invalida

    // Reservar espacio temporal
    sub sp, sp, #16

    // Guardar argumentos
    mov x9, x0
    sub x10, x1, #1

    // Contador de caracteres
    mov x11, #0

    // Vandera de entrada invalida
    mov x12, #0

linea_leer_byte:

    // Leer un byte 
    mov x0, #STDIN
    mov x1, sp
    mov x2, #1
    mov x8, #SYS_READ
    svc #0

    // Reintentar si la lectura fue interrumpida
    cmn x0, #4
    b.eq linea_leer_byte

    // Verificar error
    cmp x0, #0
    b.lt linea_error_lectura

    // Verificar fin de entrada
    cbz x0, linea_eof 

    // Obtener caracter
    ldrb w13, [sp]

    // Verificar salto de linea
    cmp w13, #10
    b.eq linea_finalizar

    // Descartar byte si la entrada ya es invalida
    cbnz x12, linea_leer_byte

    // Rechazar caracter nulo
    cbz w13, linea_marcar_invalida

    // Verificar espacio disponible
    cmp x11, x10
    b.hs linea_marcar_invalida

    // Guardar caracter
    strb w13, [x9, x11]

    // Incrementar longitud
    add x11, x11, #1

    b linea_leer_byte

linea_marcar_invalida:

    mov x12, #1

    // Continuar leyendo para limpiar la entrada
    b linea_leer_byte

linea_eof: 
    
    cbnz x12, linea_finalizar
    cbnz x11, linea_finalizar

    // No existen mas caracteres
    mov x0, #-2
    b linea_retornar

linea_finalizar:

    // Agregar terminador nulo
    strb wzr, [x9, x11]

    // Verificar bandera
    cbnz x12, linea_invalida 

    // Retornar longitud
    mov x0, x11
    b linea_retornar

linea_invalida: 
    
    mov x0, #-1
    b linea_retornar

linea_error_lectura:

    mov x0, #-3

linea_retornar:

    // Liberar espacio temporal
    add sp, sp, #16
    ret

linea_capacidad_invalida:

    mov x0, #-1
    ret

leer_linea_ciclo:

    // Leer un byte
    mov x0, #STDIN
    mov x1, sp
    mov x2, #1
    mov x8, #SYS_READ
    svc #0

    cmn x0, #4
    b.eq leer_linea_ciclo

    cmp x0, #0
    b.lt leer_linea_error
    b.eq leer_linea_eof

    // Obtener caracter
    ldrb w13, [sp]

    // Comprobar salto de linea
    cmp w13, #10
    b.eq leer_linea_fin

    // Descartar el resto de una linea invalida
    cbnz x12, leer_linea_ciclo

    // Rechazar bytes nulos
    cbz w13, leer_linea_invalida

    // Comprobar capacidad
    cmp x11, x10
    b.hs leer_linea_invalida

    // Guardar caracter
    strb w13, [x9, x11]

    add x11, x11, #1
    b leer_linea_ciclo

leer_linea_invalida:

    mov x12, #1
    b leer_linea_ciclo

leer_linea_eof:

    cbz x11, leer_linea_error

leer_linea_fin:

    cbnz x12, leer_linea_error

    // Colocar terminador nulo
    strb wzr, [x9, x11]

    // Retornar longitud
    mov x0, x11

    add sp, sp, #16
    ret

leer_linea_error:

    mov x0, #-1

    add sp, sp, #16
    ret

// Imprmir un byte en binario 
// w0 = valor a convertir 

imprimir_binario8:

    // Reservar memoria temporal
    sub sp, sp, #32

    // Preservar direccion de retorno
    str x30, [sp, #16]

    // Guardar valor original
    mov w9, w0

    // Posicion dentro del buffer
    mov x10, #0

    // Comenzar desde el bit 7
    mov w11, #7

binario8_convertir:

    // Desplazar el bit
    lsrv w12, w9, w11

    // Obtener solamente un bit
    and w12, w12, #1

    // Convertir bit a ASCII
    add w12, w12, #48

    // Guardar caracter
    strb w12, [sp, x10]

    // Avanzar posicion
    add x10, x10, #1

    // Pasar al siguiente bit
    subs w11, w11, #1
    b.pl binario8_convertir

    // Imprimir los 8 caracteres
    mov x0, sp
    mov x1, #8
    bl imprimir_texto

    // Recuperar direccion de retorno
    ldr x30, [sp, #16]

    // Liberar memoria temporal
    add sp, sp, #32

    ret

// VAlidar extension .bmp
// x0 = direccion de la ruta
// x1 = longitud de la ruta
// Retono:
// x0 = 0 extension valida
// x1 = -1 extension invalida

validar_extension_bmp:

    // Verificar longitud minima
    cmp x1, #5
    b.lo extension_invalida

    // Obtener direccion de los ultimos 4 caracteres
    sub x2, x1, #4
    add x2, x0, x2

    // Verificar punto
    ldrb w3, [x2]
    cmp w3, #46                     // 0x2E
    b.ne extension_invalida

    // Verificar letra b 
    ldrb w3, [x2, #1]
    cmp w3, #98                     // 0x62
    b.ne extension_invalida

    // Verificar letra m 
    ldrb w3, [x2, #2]
    cmp w3, #109                  // 0x6D
    b.ne extension_invalida

    // Validar letra p 
    ldrb w3, [x2, #3]
    cmp w3, #112                  // 0x70
    b.ne extension_invalida

    // Retornar exito 
    mov x0, #0
    ret

extension_invalida:

    mov x0, #-1
    ret
