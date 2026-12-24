.global _start

// Dichas funciones están definidas en otro módulo
.extern bmp_abrir
.extern bmp_cerrar
.extern bmp_leer_cabecera
.extern bmp_validar_firma
.extern bmp_validar_campos
.extern bmp_tamano_real
.extern bmp_validar_tamano_real

// Constantes de llamadas al sistema
// El número 63 identifica la llamada al sistema "read" en Linux
// Su función es leer información desde el teclado o desde un archivo
.equ SYS_READ, 63
// El número 64 identifica la llamada al sistema "write"
// Sirve para escribir información en la terminal o en un archivo
.equ SYS_WRITE, 64
// El número 93 identifica la llamada al sistema "exit"
// Su función es finalizar la ejecución del programa
.equ SYS_EXIT, 93
// Entrada estándar
.equ STDIN, 0
// Salida estándar
.equ STDOUT, 1
// Determina la capacidad de memoria que reservaremos para almacenar la ruta de la imagen (Capacidad del búfer de la ruta)
.equ MAX_RUTA, 1024

.section .data

    mensaje_ruta: .ascii "Ingrese la ruta absoluta de la imagen BMP: "
    len_ruta = . - mensaje_ruta

    mensaje_error: .ascii "Error: debe ingresar una ruta absoluta.\n"
    len_error = . - mensaje_error

    mensaje_abierto: .ascii "Cabecera BMP validada correctamente. Firma BM valida.\n"
    len_abierto = . - mensaje_abierto

    mensaje_error_archivo: .ascii "Error: no se pudo abrir el archivo.\n"
    len_error_archivo = . - mensaje_error_archivo

    mensaje_error_cierre: .ascii "Error: no se pudo cerrar el archivo.\n"
    len_error_cierre = . - mensaje_error_cierre

    mensaje_error_cabecera: .ascii "Error: no se pudo leer la cabecera.\n"
    len_error_cabecera = . - mensaje_error_cabecera

    mensaje_error_firma: .ascii "Error: el archivo no tiene firma BMP.\n"
    len_error_firma = . - mensaje_error_firma

    mensaje_error_campos: .ascii "Error: campos BMP invalidos o formato no compatible.\n"
    len_error_campos = . - mensaje_error_campos

    mensaje_error_tamano: .ascii "Error: el tamaño real del archivo no coincide con la cabecera.\n"
    len_error_tamano = . - mensaje_error_tamano

.section .bss   // sección de memoria para datos sin inicializar

    ruta_imagen: .skip MAX_RUTA     // (.skip 1024) reserva 1024 bytes de memoria

.section .text

_start:

    // Solicitar la ruta al usuario
    mov x0, #STDOUT
    ldr x1, =mensaje_ruta
    mov x2, #len_ruta
    mov x8, #SYS_WRITE
    svc #0

    // Leer la ruta ingresada
    mov x0, #STDIN
    ldr x1, =ruta_imagen
    // #(MAX_RUTA - 1) Permite leer hasta 1023 bytes porque se reserva el último espacio para el caracter nulo 0x00
    mov x2, #(MAX_RUTA - 1)
    mov x8, #SYS_READ
    svc #0

    // Verificar que se leyeron datos
    cmp x0, #0
    b.le ruta_invalida          // b.le Salta si es menor o igual

    // Colocar un byte nulo al final
    ldr x1, =ruta_imagen
    strb wzr, [x1, x0]

    // Buscar el salto de linea
    mov x2, #0

buscar_salto:

    cmp x2, x0
    b.ge validar_ruta       // b.ge Salta si es mayor o igual

    ldrb w3, [x1, x2]       // ldrb Lee un byte desde memoria
    cmp w3, #10
    b.eq eliminar_salto     // b.eq Salta sin son iguales

    add x2, x2, #1
    b buscar_salto

eliminar_salto:

    strb wzr, [x1, x2]      // strb Escribe un byte en memoria. wzr Registro cuyo valor siempre es cero.

validar_ruta:

    // Verificar que la ruta comience con '/'
    ldrb w3, [x1]
    cmp w3, #47             // cmp Compara dos valores
    b.ne ruta_invalida      // b.ne Salta si son diferentes

    // Enviar la direccion de la ruta
    ldr x0, =ruta_imagen

    // llamar a la función del modulo bmp.s
    bl bmp_abrir

    // Verificar si el archivo se pudo abrir
    cmp x0, #0
    b.lt archivo_invalido

    // Guardar descriptor del archivo
    mov x19, x0

    // Leer cabecera BMP
    bl bmp_leer_cabecera

    // Guardar resultado de la lectura
    mov x20, x0

    // Obtener el tamano real del archivo
    mov x0, x19
    bl bmp_tamano_real

    // Guardar el tamano real
    mov x21, x0

    // Recuperar descriptor y cerrar archivo
    mov x0, x19
    bl bmp_cerrar

    // Verificar el cierre
    cmp x0, #0
    b.lt error_cierre

    // Verificar resultado de la lectura
    cmp x20, #0
    b.lt error_cabecera

    // Validar la firma BMP
    bl bmp_validar_firma

    cmp x0, #0
    b.lt error_firma

    // Validar los campos de la cabecera
    bl bmp_validar_campos

    cmp x0, #0
    b.lt error_campos

    // Validar el tamano real del archivo
    mov x0, x21
    bl bmp_validar_tamano_real
    
    cmp x0, #0
    b.lt error_tamano

    // Mostrar mensaje de confirmacion
    mov x0, #STDOUT
    ldr x1, =mensaje_abierto
    mov x2, #len_abierto
    mov x8, #SYS_WRITE
    svc #0

    // Finalizar correctamente
    mov x0, #0
    mov x8, #SYS_EXIT
    svc #0

ruta_invalida:

    // Mostrar mensaje de error
    mov x0, #STDOUT
    ldr x1, =mensaje_error
    mov x2, #len_error
    mov x8, #SYS_WRITE
    svc #0

    // Finalizar con error
    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

archivo_invalido:

    mov x0, #STDOUT
    ldr x1, =mensaje_error_archivo
    mov x2, #len_error_archivo
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_cierre:

    mov x0, #STDOUT
    ldr x1, =mensaje_error_cierre
    mov x2, #len_error_cierre
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_cabecera:

    mov x0, #STDOUT
    ldr x1, =mensaje_error_cabecera
    mov x2, #len_error_cabecera
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_firma:

    mov x0, #STDOUT
    ldr x1, =mensaje_error_firma
    mov x2, #len_error_firma
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_campos:

    mov x0, #STDOUT
    ldr x1, =mensaje_error_campos
    mov x2, #len_error_campos
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_tamano:

    mov x0, #STDOUT
    ldr x1, =mensaje_error_tamano
    mov x2, #len_error_tamano
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0
    