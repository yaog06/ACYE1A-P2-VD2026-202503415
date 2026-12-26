.global filtro_grises
.global filtro_sepia
.global filtro_negativo

// Coeficientes del filtro
.equ PESO_R, 306
.equ PESO_G, 601
.equ PESO_B, 117
.equ REDONDEO, 512
.equ DESPLAZAMIENTO, 10

// Coeficientes sepia para el rojo
.equ SEPIA_RR, 402
.equ SEPIA_RG, 787
.equ SEPIA_RB, 194

// Coeficientes sepia para el verde
.equ SEPIA_GR, 357
.equ SEPIA_GG, 702
.equ SEPIA_GB, 172

// Coeficientes sepia para el azul
.equ SEPIA_BR, 279
.equ SEPIA_BG, 547
.equ SEPIA_BB, 134

.equ MAX_COLOR, 255

.section .bss

    // Resultados matematicos del primer pixel
    .balign 4
    traza_grises: .skip 24

    // Reservar 84 bytes, para guardar 7 resultados
    // de 4 bytes para cada uno de los tres canales
    .balign 4
    traza_sepia: .skip 84

    // Este buffer guardara 6 valores.
    // Los 3 canales originales y los 3 canales modificados del primer pixel
    .balign 4
    traza_negativo: .skip 24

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

// Calcular un canal del filtro sepia
// w0 = R original
// w1 = G original
// w2 = B original
// w3 = coeficiente R
// w4 = coeficiente G
// w5 = coeficiente B
// w6 = direccion de traza o cero

sepia_canal:

    // Multipliar colores por coeficiente
    mul w7, w0, w3
    mul w8, w1, w4
    mul w9, w2, w5

    // Sumar productos
    add w10, w7, w8
    add w10, w10, w9

    // Aplicar redondeo
    add w11, w10, #REDONDEO

    // Dividir entre 1024
    lsr w12, w11, #DESPLAZAMIENTO

    // Limitar resultado a 255
    mov w13, #MAX_COLOR
    cmp w12, w13
    csel w13, w12, w13, ls  // Si w12 =< 255 en una comparacion sin signo, utilizamos w12. De lo contrario, utilizamos 255

    // Guardar calculos solamente si corresponde
    cbz x6, sepia_canal_fin

    str w7, [x6]
    str w8, [x6, #4]
    str w9, [x6, #8]
    str w10, [x6, #12]
    str w11, [x6, #16]
    str w12, [x6, #20]
    str w13, [x6, #24]

sepia_canal_fin:

    // Retornar color calculado
    mov w0, w13
    ret

// Aplicar filtro sepia
// x0 = direccion del primer pixel
// x1 = ancho
// x2 = alto
// x3 = stride

filtro_sepia:

    // Preservar registros
    stp x19, x20, [sp, #-96]!
    stp x21, x22, [sp, #16]
    stp x23, x24, [sp, #32]
    stp x25, x26, [sp, #48]
    stp x27, x28, [sp, #64]
    str x30, [sp, #80]

    // Guardar argumentos
    mov x19, x0
    mov x20, x2
    mov x21, x1
    mov x22, x3

    ldr x28, =traza_sepia

sepia_fila:

    mov x23, x19
    mov x24, x21

sepia_pixel:

    // Leer colores originales
    ldrb w25, [x23]         // B
    ldrb w26, [x23, #1]     // G
    ldrb w27, [x23, #2]     // R

    // Calcular nuevo rojo
    mov w0, w27
    mov w1, w26
    mov w2, w25

    mov w3, #SEPIA_RR
    mov w4, #SEPIA_RG
    mov w5, #SEPIA_RB

    mov x6, x28

    bl sepia_canal

    strb w0, [x23, #2]

    // Calcular nuevo verde
    mov w0, w27
    mov w1, w26
    mov w2, w25

    mov w3, #SEPIA_GR
    mov w4, #SEPIA_GG
    mov w5, #SEPIA_GB

    add x6, x28, #28
    cmp x28, #0
    csel x6, x6, xzr, ne

    bl sepia_canal

    strb w0, [x23, #1]

    // Calcular nuevo azul
    mov w0, w27
    mov w1, w26
    mov w2, w25

    mov w3, #SEPIA_BR
    mov w4, #SEPIA_BG
    mov w5, #SEPIA_BB

    add x6, x28, #56
    cmp x28, #0
    csel x6, x6, xzr, ne

    bl sepia_canal

    strb w0, [x23]

    // No guardar calculos de otros pixeles
    mov x28, #0

    // Avanzar al siguiente pixel
    add x23, x23, #3

    subs x24, x24, #1
    b.ne sepia_pixel

    // Avanzar a la siguiente fila
    add x19, x19, x22

    subs x20, x20, #1
    b.ne sepia_fila

    // Retornar direccion de la traza
    ldr x0, =traza_sepia

    // Recuperar registros
    ldr x30, [sp, #80]
    ldp x27, x28, [sp, #64]
    ldp x25, x26, [sp, #48]
    ldp x23, x24, [sp, #32]
    ldp x21, x22, [sp, #16]
    ldp x19, x20, [sp], #96

    ret

// Aplicar filtro negativo 
// x0 = direccion del primer pixel
// x1 = ancho
// x2 = alto
// x3 = stride

filtro_negativo:

    // Direccion de la fila actual
    mov x4, x0

    // Cantidad de filas
    mov x5, x2

    // Direccion de los calculos
    ldr x8, =traza_negativo

    // Validar maximo de un canal
    mov w12, #MAX_COLOR

negativo_fila:

    // Cantidad de pixeles por fila
    mov x6, x1

    // Direccion del pixel actual
    mov x7, x4

negativo_pixel:

    // Leer colores originales
    ldrb w9, [x7]       // B 
    ldrb w10, [x7, #1]  // G 
    ldrb w11, [x7, #2]  // R 

    // Calcular colores negativos
    // El registro w12 contiene el valor máximo 255
    sub w13, w12, w9    // Nuevo azul
    sub w14, w12, w10   // Nuevo verde
    sub w15, w12, w11   // Nuevo rojo

    // Guardar calculos del primer pixel
    cbz x8, guardar_negativo

    str w9, [x8]
    str w10, [x8, #4]
    str w11, [x8, #8]

    str w13, [x8, #12]
    str w14, [x8, #16]
    str w15, [x8, #20]

    // No guardar los demas calculos
    mov x8, #0

guardar_negativo:

    // Guardar nuevos colores
    strb w13, [x7]
    strb w14, [x7, #1]
    strb w15, [x7, #2]

    // Avanzar al siguiente pixel
    add x7, x7, #3

    subs x6, x6, #1
    b.ne negativo_pixel

    // Avanzar a la siguiente fila
    add x4, x4, x3

    subs x5, x5, #1
    b.ne negativo_fila

    // Retornar direccion de los calculos
    ldr x0, =traza_negativo

    ret
