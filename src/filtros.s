.global filtro_grises

// Coeficientes del filtro
.equ PESO_R, 306
.equ PESO_G, 601
.equ PESO_B, 117
.equ REDONDEO, 512
.equ DESPLAZAMIENTO, 10

.section .bss

    // Resultados matematicos del primer pixel
    .balign 4
    traza_grises: .skip 24

.section .text

// Aplicar filtro de escala de grises
// x0 = direccion del primer pixel
// x1 = ancho
// x2 = alto
// x3 = stride

filtro_grises:

    // Direccion de la fila actual
    mov x4, x0

    // Cantidad de filas
    mov x5, x2

    // Direccion para guardar los calculos
    ldr x8, =traza_grises

grises_fila:

    // Cantidad de pixeles de la fila
    mov x6, x1

    // Direccion del pixel actual
    mov x7, x4

grises_pixel:

    // Leer los colores originales
    ldrb w9, [x7]       // azul original
    ldrb w10, [x7, #1]  // verde original
    ldrb w11, [x7, #2]  // rojo original

    // Calcular 306 * R
    mov w12, #PESO_R
    mul w13, w11, w12

    // Calcular 601 * G
    mov w12, #PESO_G
    mul w14, w10, w12

    // Calcular 117 * B
    mov w12, #PESO_B
    mul w15, w9, w12

    // Sumar los tres productos
    add w16, w13, w14
    add w16, w16, w15

    // Aplicar redondeo
    add w17, w16, #REDONDEO

    // Dividir entre 1024
    lsr w12, w17, #DESPLAZAMIENTO

    // Guardar calculos del primer pixel
    cbz x8, guardar_grises

    str w13, [x8]
    str w14, [x8, #4]
    str w15, [x8, #8]
    str w16, [x8, #12]
    str w17, [x8, #16]
    str w12, [x8, #20]

    // Evitar guardar calculos de otros pixeles
    mov x8, #0

guardar_grises:

    // Sustituir los tres canales
    strb w12, [x7]
    strb w12, [x7, #1]
    strb w12, [x7, #2]

    // Avanzar al siguiente pixel
    add x7, x7, #3

    subs x6, x6, #1
    b.ne grises_pixel

    // Avanzar a la siguiente fila
    add x4, x4, x3

    subs x5, x5, #1
    b.ne grises_fila

    // Retornar direccion de los calculos
    ldr x0, =traza_grises

    ret
