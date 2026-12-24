.global bmp_abrir   // Permite utilizar esta función desde otros módulos
.global bmp_cerrar  // Permite llamar a la función de cierre desde otros módulos
.global bmp_leer_cabecera
.global bmp_validar_firma
.global bmp_validar_campos
.global bmp_tamano_real
.global bmp_validar_tamano_real

// Constantes de llamadas al sistema
// Abrir un archivo
.equ SYS_OPENAT, 56
// Cerrar un archivo
.equ SYS_CLOSE, 57

// Constantes para apertura de archivos
// Permite utilizar el directorio de trabajo como referencia para ruta relativas; se ignora con rutas absolutas
.equ AT_FDCWD, -100
// Abrir un archivo únicamente para lectura, NO modifica la imagen original
.equ O_RDONLY, 0

// Número de la syscall para leer archivos
.equ SYS_READ, 63
// Cantidad de bytes de la cabecera básica que leeremos inicialmente
.equ TAM_CABECERA, 54

.equ FIRMA_BMP, 0x4D42

// Caracteristicas admitidas
.equ BITS_VALIDOS, 24
.equ SIN_COMPRENSION, 0
.equ PLANOS_VALIDOS, 1
.equ TAM_DIB_MINIMO, 40

// Posiciones de los campos BMP
// Servira para utilizar nombres descriptivos en lugar de escribir directamente los números hexadecimales
.equ OFFSET_TAM_ARCHIVO, 0x02
.equ OFFSET_PIXELES, 0x0A
.equ OFFSET_DIB, 0x0E
.equ OFFSET_ANCHO, 0x12
.equ OFFSET_ALTO, 0x16
.equ OFFSET_PLANOS, 0x1A
.equ OFFSET_BITS, 0x1C
.equ OFFSET_COMPRESION, 0x1E

.equ SYS_LSEEK, 62
.equ SEEK_END, 2
.section .bss   // Se reserva 54 bytes de memoria para almacenar la cabecera de la imagen
    .balign 4   // alinea el inicio del búfer a un múltiplo de cuatro bytes
    cabecera_bmp: .skip TAM_CABECERA

.section .text

// Funcion para abrir el archivo BMP
bmp_abrir:

    // Recibe la direccion de la ruta en x0
    mov x1, x0

    // Configurar los argumentos de openat
    mov x0, #AT_FDCWD   // Configura el primer argumento
    mov x2, #O_RDONLY   // Abre el archivo en modo lectura
    mov x3, #0          // Configura el argumento de permisos

    // Ejecutar openat
    mov x8, #SYS_OPENAT
    svc #0              // Solicita al sistema operativo ejecutar la operación

    // Retornar el descriptor o error en x0
    ret


// Funcion para cerrar el archivo BMP
bmp_cerrar:

    // Recibe el descriptor del archivo en x0
    mov x8, #SYS_CLOSE
    svc #0

    // Retornar al programa principal
    ret

// Funcion para leer la cabecera BMP
bmp_leer_cabecera:

    // Guardar el descriptor del archivo (x9)
    mov x9, x0

    // Obtener la direccion del buffer (x10)
    ldr x10, =cabecera_bmp

    // Cantidad de bytes pendientes (x11)
    mov x11, #TAM_CABECERA

leer_cabecera:

    // Configurar argumentos de read
    mov x0, x9  // Argumento y resultado de la syscall (x0)
    mov x1, x10 // Direccion de memoria de destino (x1)
    mov x2, x11 // Cantidad de bytes solicitados (x2)

    mov x8, #SYS_READ   // Identificador de la syscall (x8)
    svc #0

    // Reintentar si la lectura fue interrumpida
    cmn x0, #4
    b.eq leer_cabecera

    // Verificar si se leyeron datos cmp x0, #0
    cmp x0, #0
    b.le error_lectura_cabecera

    // Avanzar la direccion del buffer
    add x10, x10, x0

    // Restar los bytes que ya fueron leídos
    sub x11, x11, x0

    // Comprobar si faltan bytes por leer
    // cbnz Salta a una etiqueta si el registro es diferente de cero
    cbnz x11, leer_cabecera

    // Lectura exitosa
    mov x0, #0
    ret

error_lectura_cabecera:

    mov x0, #-1
    ret

// Funcion para validar la firma BMP
bmp_validar_firma:

    // Obtener la dirección de la cabecera
    ldr x1, =cabecera_bmp

    // Leer los primeros 2 bytes
    ldrh w2, [x1]

    // Cargar la firma esperada
    mov w3, #FIRMA_BMP

    // Comparar ambas firmas
    cmp w2, w3
    b.ne firma_invalida

    // Firma correctamente
    mov x0, #0
    ret

firma_invalida:
    
    mov x0, #-1
    ret
    
// Función para validar los campos de la cabecera BMP
bmp_validar_campos:

    // Obtener la direccion de la cabecera
    ldr x1, =cabecera_bmp

    // Validar el tamaño de la cabecera DIB
    ldur w2, [x1, #OFFSET_DIB]
    cmp w2, #TAM_DIB_MINIMO
    b.lo campos_invalidos

    // Validar posicion inicial de los pixeles
    ldur w6, [x1, #OFFSET_PIXELES]
    add x2, x2, #14
    cmp x6, x2
    b.lo campos_invalidos

    // Validar cantidad de planos
    ldrh w2, [x1, #OFFSET_PLANOS]
    cmp w2, #PLANOS_VALIDOS
    b.ne campos_invalidos

    // Validar bits por pixel
    ldrh w2, [x1, #OFFSET_BITS]
    cmp w2, #BITS_VALIDOS
    b.ne campos_invalidos

    // Validar compresion
    ldur w2, [x1, #OFFSET_COMPRESION]
    cmp w2, #SIN_COMPRENSION
    b.ne campos_invalidos

    // Validar ancho
    ldur w3, [x1, #OFFSET_ANCHO]
    cmp w3, #0
    b.le campos_invalidos

    // Validar alto
    ldur w4, [x1, #OFFSET_ALTO]
    cbz w4, campos_invalidos

    // Obtener valor absoluto del alto
    sxtw x4, w4
    cmp x4, #0
    cneg x4, x4, lt

    // Obtener tamano declarado del archivo
    ldur w5, [x1, #OFFSET_TAM_ARCHIVO]

    // Calcular bytes de cada fila: ancho * 3
    add x7, x3, x3, lsl #1

    // Alinear el tamaño de la fila a 4 bytes
    add x7, x7, #3
    and x7, x7, #-4

    // Calcular posicion final de los pixeles
    madd x8, x7, x4, x6

    // Verificar que los pixeles quepan
    cmp x8, x5
    b.hi campos_invalidos

    // Todos los campos son validos
    mov x0, #0
    ret

campos_invalidos:

    mov x0, #-1
    ret

// Obtener el tamano real del archivo
bmp_tamano_real:

    // x0 conteiene l descriptor del archivo
    mov x1, #0
    mov x2, #SEEK_END

    // Ejecutar LSEEK
    mov x8, #SYS_LSEEK
    svc #0

    // Retornar el tamano real en x0
    ret

// Comparar el tamano declarado con el real
bmp_validar_tamano_real:

    // Verificar si lseek devolvio un error
    cmp x0, #0
    b.lt tamano_invalido

    // Obtener la dirección de la cabecera
    ldr x1, =cabecera_bmp

    // Leer el tamano declarado
    ldur w2, [x1, #OFFSET_TAM_ARCHIVO]

    // Comparar ambos tamanos
    cmp x0, x2
    b.ne tamano_invalido

    // Tamano correctamente
    mov x0, #0
    ret

tamano_invalido:

    mov x0, #-1
    ret
    