.global imprimir_texto
.global imprimir_entero

.equ SYS_WRITE, 64
.equ STDOUT, 1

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
    