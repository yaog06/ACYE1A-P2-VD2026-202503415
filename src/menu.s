.global menu_mostrar

.extern imprimir_texto
.extern leer_linea

.equ CAPACIDAD_OPCION, 32

.section .data

texto_menu:
    .ascii "\n================================\n"
    .ascii "      EDITOR DE IMAGENES BMP\n"
    .ascii "\n================================\n"
    .ascii "1. Filtro sepia\n"
    .ascii "2. Filtro escala de grises\n"
    .ascii "3. Filtro negativo\n"
    .ascii "4. Ocultar mensaje\n"
    .ascii "5. Extraer mensaje\n"
    .ascii "6. Salir\n"
    .ascii "\n================================\n"
    .ascii "Seleccione una opcion: "

len_menu = . - texto_menu

.section .bss

    buffer_opcion: .skip CAPACIDAD_OPCION

.section .text

// Mostrar menu y leer opcion
// Retornar
// x0 = 1 a 6 opcion valida
// x0 = 0: opcion invalida
// x0 = -1: error de lectura

menu_mostrar:

    // Preservar registros
    stp x29, x30, [sp, #-16]!

    // Mostrar menu
    ldr x0, =texto_menu
    mov x1, #len_menu
    bl imprimir_texto

    // Leer opcion ingresada
    ldr x0, =buffer_opcion
    mov x1, #CAPACIDAD_OPCION
    bl leer_linea

    // Verificar entrada demasiado larga o invalida
    cmn x0, #1
    b.eq menu_opcion_invalida

    // Verificar EOF o error de lectura
    cmp x0, #0
    b.lt menu_error_lectura

    // Verificar cantidad de caracteres
    cmp x0, #1
    b.ne menu_opcion_invalida

    // Obtener caracter ingresado
    ldr x1, =buffer_opcion
    ldrb w0, [x1]

    // Convertir ASCII a entero
    sub w0, w0, #48

    // Validar limite inferior
    cmp w0, #1
    b.lt menu_opcion_invalida

    // Validar limite superior
    cmp w0, #6
    b.gt menu_opcion_invalida

    b menu_fin

menu_opcion_invalida:

    mov x0, #0
    b menu_fin

menu_error_lectura:

    mov x0, #-1

menu_fin:

    // Recuperar registros
    ldp x29, x30, [sp], #16

    ret
