.global bmp_abrir   // Permite utilizar esta función desde otros módulos
.global bmp_cerrar  // Permite llamar a la función de cierre desde otros módulos
.global bmp_leer_cabecera
.global bmp_validar_firma
.global bmp_validar_campos
.global bmp_tamano_real
.global bmp_validar_tamano_real
.global bmp_cargar_imagen
.global bmp_obtener_pixeles
.global bmp_obtener_info
.global bmp_sumar_pixeles
.global bmp_guardar_imagen
.global bmp_respaldar_imagen
.global bmp_restaurar_imagen

// Constantes de llamadas al sistema
// Abrir un archivo
.equ SYS_OPENAT, 56
// Cerrar un archivo
.equ SYS_CLOSE, 57

// Constantes para apertura de archivos
// Permite utilizar el directorio de trabajo como referencia para ruta relativas, se ignora con rutas absolutas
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

.equ MAX_IMAGEN, 16777216   // Capacidad maxima del bufer de la imagen
.equ SEEK_SET, 0            // Permite desplazarnos al inicio del archivo

.equ SYS_WRITE, 64          // Escribir datos en el archivo
.equ SYS_UNLINKAT, 35       // Eliminar un archivo en caso de que falle su escritura

.equ O_WRONLY, 1            // Abrir únicamente para escritura
.equ O_CREAT, 64            // Crear un archivo nuevo
.equ O_EXCL, 128            // Evitar sobrescribir archivos existentes cuando se usa con O_CREAT

.equ PERMISOS_ARCHIVO, 420  // Permisos 0644, expresados en decimal

.section .bss   
    .balign 4                           // alinea el inicio del búfer a un múltiplo de cuatro bytes
    cabecera_bmp: .skip TAM_CABECERA    // Se reserva 54 bytes de memoria para almacenar la cabecera de la imagen, y validar el archivo

    .balign 16
    buffer_imagen: .skip MAX_IMAGEN     // Capacidad de 16MiB, almacenar y procesar la imagen completa
    buffer_original: .skip MAX_IMAGEN

    .balign 8
    info_bmp: .skip 24                  // Almacenara tres valores, cada uno de 8 bytes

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

// Cargar el archivo BMP completo en memoria
// x0 = descriptor del archivo
// x1 = tamano real del archivo

bmp_cargar_imagen:

    // Guardar descriptor y tamano
    mov x9, x0
    mov x11, x1

    // Verificar que el tamano se mayor a cero
    cmp x11, #0
    b.le error_carga_imagen

    // Verificar capacidad del buffer
    ldr x12, =MAX_IMAGEN
    cmp x11, x12
    b.hi error_carga_imagen

    // Regresar al inicio del archivo
    mov x0, x9
    mov x1, #0
    mov x2, #SEEK_SET
    mov x8, #SYS_LSEEK
    svc #0

    // Verificar dezplazamiento
    cbnz x0, error_carga_imagen

    // Obtener direccion del buffer
    ldr x10, =buffer_imagen

cargar_imagen:

    // Configurar argumentos de read
    mov x0, x9
    mov x1, x10
    mov x2, x11
    mov x8, #SYS_READ
    svc #0

    // Reintar si la lectura fue interrumpida
    cmn x0, #4
    b.eq cargar_imagen

    // Verificar lectura
    cmp x0, #0
    b.le error_carga_imagen

    // Avanzar direccion del buffer
    add x10, x10, x0

    // Restar bytes leidos
    sub x11, x11, x0

    // Continuar si faltan bytes
    cbnz x11, cargar_imagen

    // Imagen cargada correctamente
    mov x0, #0
    ret

error_carga_imagen:

    mov x0, #-1
    ret

// Obtener la dirección del primer pixel
bmp_obtener_pixeles:

    // Obtener direccion inicial del buffer
    ldr x0, =buffer_imagen

    // Leer el valor del offset de los pixeles
    ldur w1, [x0, #OFFSET_PIXELES]

    // Calcular direccion exacta del primer pixel
    add x0, x0, x1

    // Retornar la direccion mediante x0
    ret

// Obtener ancho, alto y stride
bmp_obtener_info:

    // Obtener direccion de la imagen
    ldr x1, =buffer_imagen

    // Obtener ancho
    ldur w2, [x1, #OFFSET_ANCHO]

    // Obtener alto
    ldur w3, [x1, #OFFSET_ALTO]

    // Convertir alto a valor absoluto
    sxtw x3, w3
    cmp x3, #0
    cneg x3, x3, lt

    // Calcular stride
    add x4, x2, x2, lsl #1
    add x4, x4, #3
    and x4, x4, #-4

    // Obtener direccion de info_bmp
    ldr x0, =info_bmp

    // Almacenar los tres valores
    str x2, [x0]
    str x3, [x0, #8]
    str x4, [x0, #16]

    // Retornar la direccion de info_bmp
    ret

// Sumar los canales BGR de todos los pixeles
// x0 = direccion del primer pixel
// x1 = ancho
// x2 = alto absoluto
// x3 = stride
// Es una prueba que consiste en sumar todos los valores de sus canales BGR.
// Esta prueba permitira comprobar el recorrido antes de implementar los filtros.
bmp_sumar_pixeles:

    // Direccion de la fila actual
    mov x4, x0

    // Contador de filas (x5)
    mov x5, x2

    // Acumulador de colores (x8)
    mov x8, #0

recorrer_fila:

    // Cantidad de pixeles de la fila, (x6 contador de pixeles)
    mov x6, x1

    // Direccion del pixel actual (x7)
    mov x7, x4

recorrer_pixel:

    // Leer los canales BGR
    ldrb w9, [x7]
    ldrb w10, [x7, #1]
    ldrb w11, [x7, #2]

    // Sumar colores
    // x9, x10, x11 Valores BGR
    add x8, x8, x9
    add x8, x8, x10
    add x8, x8, x11

    // Avanzar al siguiente pixel
    add x7, x7, #3

    // Disminuir contador de pixeles
    subs x6, x6, #1
    b.ne recorrer_pixel

    // Avanzar al inicio de la siguiente fila
    // Esto permite saltar el padding
    add x4, x4, x3

    // Disminuir contador de filas
    subs x5, x5, #1
    b.ne recorrer_fila

    // Retornar suma total
    mov x0, x8
    ret

// Guardar la imagen completa en un archivo nuevo
// x0 = direccion de la ruta de Salida
// x1 = tamano de la imagen

bmp_guardar_imagen:

    // Guardar ruta y tamano
    mov x13, x0
    mov x11, x1

    // Verificar tamano
    cmp x11, #0
    b.le guardar_error

    ldr x12, =MAX_IMAGEN
    cmp x11, x12
    b.hi guardar_error

    // Configurar apertura del archivo
    mov x1, x13
    mov x0, #AT_FDCWD
    mov x2, #(O_WRONLY | O_CREAT | O_EXCL)
    mov x3, #PERMISOS_ARCHIVO

    mov x8, #SYS_OPENAT
    svc #0

    // Verificar apertura
    cmp x0, #0
    b.lt guardar_error

    // Guardar descriptor del archivo
    mov x9, x0

    // Obtener direccion de la imagen
    ldr x10, =buffer_imagen

guardar_imagen_ciclo:

    // Configurar argumentos de write
    mov x0, x9
    mov x1, x10
    mov x2, x11

    mov x8, #SYS_WRITE
    svc #0

    // Reintentar si fue interrumpida
    cmn x0, #4
    b.eq guardar_imagen_ciclo

    // Verificar escritura
    cmp x0, #0
    b.le guardar_error_cerrar

    // Avanzar direccion del buffer
    add x10, x10, x0

    // Restar bytes escritos
    sub x11, x11, x0

    // Continuar si faltan bytes
    cbnz x11, guardar_imagen_ciclo

    // Cerrar archivo
    mov x0, x9
    mov x8, #SYS_CLOSE
    svc #0

    cmp x0, #0
    b.lt guardar_error_eliminar

    // Imagen guardada correctamente
    mov x0, #0
    ret

guardar_error_cerrar:

    // Cerrar archivo incompleto
    mov x0, x9
    mov x8, #SYS_CLOSE
    svc #0

guardar_error_eliminar:

    // Eliminar archivo incompleto
    mov x0, #AT_FDCWD
    mov x1, x13
    mov x2, #0
    mov x8, #SYS_UNLINKAT
    svc #0

guardar_error:

    mov x0, #-1
    ret

// Respaldar imagen original
// x0 = cantidad de bytes de la imagen

bmp_respaldar_imagen:

    // Origen
    ldr x1, =buffer_imagen

    // Destino
    ldr x2, =buffer_original

    b bmp_copiar_buffer

// Restaurar imagen original
// x0 = cantidad de bytes de la imagen

bmp_restaurar_imagen:

    // Origen
    ldr x1, =buffer_original

    // Destino
    ldr x2, =buffer_imagen

    b bmp_copiar_buffer

// Copiar contenido entre buffers 
// x0 = cantidad de bytes
// x1 = direccion de origen 
// x2 = direccion de destino

bmp_copiar_buffer:

    cbz x0, bmp_copia_finalizada

bmp_copiar_byte:

    // Leer byte del origen
    ldrb w3, [x1]

    // Escribir byte en destino
    strb w3, [x2]

    // Avanzar las direcciones
    add x1, x1, #1
    add x2, x2, #1

    // Reducir contador
    subs x0, x0, #1
    b.ne bmp_copiar_byte

bmp_copia_finalizada:

    ret
