.global imprimir_texto
.global imprimir_entero
.global imprimir_lista_u32
.global leer_linea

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

    stp x19, x20, [sp, #-32]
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

// Leer una linea desde el teclado
// x0 = direccion del buffer
// x1 = capacidad del buffer
// Retonrar longitud o -1 si ocurre un error

leer_linea:

    sub sp, sp, #16

    // Guardar direccion y capacidad
    mov x9, x0
    cmp x1, #1
    b.lo leer_linea_error

    sub x10, x1, #1

    // Longitud del texto
    mov x11, #0

    // Indicador de entrada invalida
    mov x12, #0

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
