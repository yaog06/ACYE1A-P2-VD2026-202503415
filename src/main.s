.global _start

// Dichas funciones están definidas en otro módulo
.extern bmp_abrir
.extern bmp_cerrar
.extern bmp_leer_cabecera
.extern bmp_validar_firma
.extern bmp_validar_campos
.extern bmp_tamano_real
.extern bmp_validar_tamano_real
.extern bmp_cargar_imagen
.extern bmp_obtener_pixeles
.extern imprimir_texto
.extern imprimir_entero
.extern bmp_obtener_info
.extern bmp_sumar_pixeles
.extern filtro_grises
.extern bmp_guardar_imagen
.extern filtro_sepia
.extern imprimir_lista_u32
.extern filtro_negativo
.extern leer_linea
.extern ocultar_mensaje
.extern extraer_mensaje
.extern menu_mostrar
.extern bmp_respaldar_imagen
.extern bmp_restaurar_imagen
.extern validar_extension_bmp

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

.equ CAPACIDAD_MENSAJE, 101

.section .data

    mensaje_ruta: .ascii "Ingrese la ruta absoluta de la imagen BMP: "
    len_ruta = . - mensaje_ruta

    mensaje_error: .ascii "Error: debe ingresar una ruta absoluta.\n"
    len_error = . - mensaje_error

    mensaje_abierto: .ascii "Imagen BMP validada y cargada correctamente.\n"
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

    mensaje_error_carga: .ascii "Error: no se pudo cargar la imagen en memoria.\n"
    len_error_carga = . - mensaje_error_carga

    mensaje_bgr: .ascii "Primer pixel (B G R): "
    len_bgr = . - mensaje_bgr

    espacio: .ascii " "
    salto_linea: .ascii "\n"

    mensaje_info: .ascii "Ancho, alto y stride: "
    len_info = . - mensaje_info

    mensaje_suma: .ascii "Suma total de canales BGR: "
    len_suma = . - mensaje_suma

    mensaje_grises: .ascii "Aplicando filtro escala de grises...\n"
    len_grises = . - mensaje_grises

    mensaje_calculos: .ascii "306R, 601G, 117B, S, S+512, Y: "
    len_calculos = . - mensaje_calculos

    mensaje_resultado_grises: .ascii "Filtro de escala de grises aplicado.\n"
    len_resultado_grises = . - mensaje_resultado_grises

    // .asciz Almacena una cadena y agrega 0x00 al final
    // La syscall openat necesita una ruta termina con un byte nulo
    ruta_grises: .asciz "resultados/grises.bmp"

    mensaje_guardado: .ascii "Imagen guardada en resultado/grises.bmp\n"
    len_guardado = . - mensaje_guardado

    mensaje_error_guardado: .ascii "Error: no se pudo guardar la imagen.\n"
    len_error_guardado = . - mensaje_error_guardado

    mensaje_sepia: .ascii "Aplicando filtro sepia...\n"
    len_sepia = . - mensaje_sepia

    mensaje_traza_sepia: .ascii "Producto R,G,B | S | S+512 | Division | Final\n"
    len_traza_sepia = . - mensaje_traza_sepia

    msg_sepia_r: .ascii "R: "
    msg_sepia_g: .ascii "G: "
    msg_sepia_b: .ascii "B: "

    ruta_sepia: .asciz "resultados/sepia.bmp"

    mensaje_sepia_guardado: .ascii "Imagen guardada en resultados/sepia.bmp\n"
    len_sepia_guardado = . - mensaje_sepia_guardado

    mensaje_negativo: .ascii "Aplicando filtro negativo...\n"
    len_negativo = . - mensaje_negativo

    mensaje_traza_negativo: .ascii "B G R | 255-B 255-G 255-R: "
    len_traza_negativo = . - mensaje_traza_negativo

    ruta_negativo: .asciz "resultados/negativo.bmp"

    mensaje_negativo_guardado: .ascii "Imagen guardada en resultados/negativo.bmp\n"
    len_negativo_guardado = . - mensaje_negativo_guardado

    solicitar_mensaje: .ascii "Ingrese el mensaje ASCII a ocultar: "
    len_solictar_mensaje = . - solicitar_mensaje

    mensaje_oculto: .ascii "Mensaje ocultado correctamente.\n"
    len_mensaje_oculto = . - mensaje_oculto

    mensaje_error_espacio: .ascii "Error: espacio insuficiente para el mensaje.\n"
    len_error_espacio = . - mensaje_error_espacio

    mensaje_error_texto: .ascii "Error: mensaje invalido o demasiado largo.\n"
    len_error_texto = . - mensaje_error_texto

    ruta_oculta: .asciz "resultados/oculta.bmp"

    mensaje_oculto_guardado: .ascii "Imagen guardada en resultado/oculta.bmp\n"
    len_oculto_guardado = . - mensaje_oculto_guardado

    mensaje_extrayendo: .ascii "Extrayendo mensaje oculto...\n"
    len_extrayendo = . - mensaje_extrayendo

    mensaje_extraido: .ascii "Mensaje recuperado: "
    len_extraido = . - mensaje_extraido

    mensaje_error_extraccion: .ascii "Error: mensaje oculto invalido o incompleto.\n"
    len_error_extraccion = . - mensaje_error_extraccion

    mensaje_opcion_invalida: .ascii "Error: seleccione una opcion entre 1 y 6.\n"
    len_opcion_invalida = . - mensaje_opcion_invalida

    mensaje_despedida: .ascii "Programa finalizado correctamente.\n"
    len_despedida = . - mensaje_despedida

    solicitar_ruta_salida: .ascii "Ingrese la ruta de salida (.bmp): "
    len_solicitar_salida = . - solicitar_ruta_salida

    mensaje_guardado_salida: .ascii "Imagen guardada correctamente en: "
    len_guardado_salida = . - mensaje_guardado_salida

    mensaje_guardado_cancelado: .ascii "Guardado cencelado.\n"
    len_guardado_cancelado = . - mensaje_guardado_cancelado

    mensaje_ruta_salida_invalida: .ascii "Error: ruta invalida o extension diferente de .bmp.\n"
    len_ruta_salida_invalida = . - mensaje_ruta_salida_invalida

    mensaje_error_extension: .ascii "Error: el archivo debe tener extension .bmp.\n"
    len_error_extension = . - mensaje_error_extension

.section .bss   // sección de memoria para datos sin inicializar

    ruta_imagen: .skip MAX_RUTA     // (.skip 1024) reserva 1024 bytes de memoria

    buffer_mensaje: .skip CAPACIDAD_MENSAJE  // (.skip 101) reserva 101 bytes para almacenar hasta 100 caracteres y su terminador nulo

    buffer_ruta_salida: .skip MAX_RUTA

.section .text

_start:

    // Solicitar la ruta al usuario
    mov x0, #STDOUT
    ldr x1, =mensaje_ruta
    mov x2, #len_ruta
    mov x8, #SYS_WRITE
    svc #0

// Esta parte se usa tanto para leer rutas como para leer mensajes 
    // Leer la ruta ingresada
    ldr x0, =ruta_imagen
    mov x1, #MAX_RUTA
    bl leer_linea

    // Verificar longitud
    cmp x0, #0
    b.le ruta_invalida

    // Recuperar direccion de la ruta
    ldr x1, =ruta_imagen
// -------
validar_ruta:

    // Verificar que la ruta comience con '/'
    ldrb w3, [x1]
    cmp w3, #47             // cmp Compara dos valores
    b.ne ruta_invalida      // b.ne Salta si son diferentes

    // Enviar argumentos
    mov x1, x0
    ldr x0, =ruta_imagen

    // Validar extension
    bl validar_extension_bmp

    // Verificar resultado
    cmp x0, #0
    b.ne error_extension

    // Abrir archivo
    // Enviar la direccion de la ruta
    ldr x0, =ruta_imagen

    // llamar a la función del modulo bmp.s
    bl bmp_abrir

    // Verificar si el archivo se pudo abrir
    cmp x0, #0
    b.lt archivo_invalido

    // Guardar descriptor del archivo
    mov x19, x0

    // Enviar descriptor a la funcion de lectura
    mov x0, x19
    bl bmp_leer_cabecera

    // Leer cabecera
    cmp x0, #0
    b.lt error_cabecera

    // Validar firma
    bl bmp_validar_firma
    cmp x0, #0
    b.lt error_firma

    // Validar campos BMP
    bl bmp_validar_campos
    cmp x0, #0
    b.lt error_campos
    
    // Obtener tamano real
    mov x0, x19
    bl bmp_tamano_real
    mov x21, x0

    // Validar tamano real
    bl bmp_validar_tamano_real
    cmp x0, #0
    b.lt error_tamano

    // Cargar imagen completa
    mov x0, x19
    mov x1, x21
    bl bmp_cargar_imagen
    cmp x0, #0
    b.lt error_carga

    // Cerrar archivo
    mov x0, x19
    bl bmp_cerrar
    cmp x0, #0
    b.lt error_cierre

    // Mostrar mensaje exitoso
    mov x0, #STDOUT
    ldr x1, =mensaje_abierto
    mov x2, #len_abierto
    mov x8, #SYS_WRITE
    svc #0

    // Obtener direccion del primer pixel
    bl bmp_obtener_pixeles

    // Guardar direccion del pixel
    mov x22, x0

    // Mostrar mensaje BGR
    ldr x0, =mensaje_bgr
    mov x1, #len_bgr
    bl imprimir_texto

    // Obtener canal azul
    ldrb w0, [x22]
    bl imprimir_entero

    // Imprimir espacio
    ldr x0, =espacio
    mov x1, #1
    bl imprimir_texto

    // Obtener canal verde
    ldrb w0, [x22, #1]
    bl imprimir_entero

    // Imprimir espacio
    ldr x0, =espacio
    mov x1, #1
    bl imprimir_texto

    // Obtener canal rojo
    ldrb w0, [x22, #2]
    bl imprimir_entero

    // Imprimir salto de linea
    ldr x0, =salto_linea
    mov x1, #1
    bl imprimir_texto

    // Obtener informacion de la imagen
    bl bmp_obtener_info

    // Guardar ancho, alto y stride
    ldr x23, [x0]
    ldr x24, [x0, #8]
    ldr x25, [x0, #16]

    // Mostrar mensaje
    ldr x0, =mensaje_info
    mov x1, #len_info
    bl imprimir_texto

    // Imprimir ancho
    mov x0, x23
    bl imprimir_entero

    ldr x0, =espacio
    mov x1, #1
    bl imprimir_texto

    // Imprimir alto
    mov x0, x24
    bl imprimir_entero

    ldr x0, =espacio
    mov x1, #1
    bl imprimir_texto

    // Imprimir stride
    mov x0, x25
    bl imprimir_entero

    ldr x0, =salto_linea
    mov x1, #1
    bl imprimir_texto

    // Configurar argumentos para recorrer la imagen
    mov x0, x22
    mov x1, x23
    mov x2, x24
    mov x3, x25

    // Recorrer y sumar canales BGR
    bl bmp_sumar_pixeles

    // Guardar resultado
    mov x26, x0

    // Mostrar mensaje de suma
    ldr x0, =mensaje_suma
    mov x1, #len_suma
    bl imprimir_texto

    // Imprimir resultado
    mov x0, x26
    bl imprimir_entero

    ldr x0, =salto_linea
    mov x1, #1
    bl imprimir_texto

// Respaldar imagen original una sola vez
mov x0, x21
bl bmp_respaldar_imagen

// Esta funcion ciclo_menu funciona de manera similar a un switch en un lenguaje de alto nivel
ciclo_menu:

    // Restaurar imagen original
    mov x0, x21
    bl bmp_restaurar_imagen

    // Mostrar menu y obtener opcion
    bl menu_mostrar

    // Verificar error de lectura
    cmp x0, #0
    b.lt fin_programa

    // Seleccionr operacion
    cmp x0, #1
    b.eq ejecutar_sepia

    cmp x0, #2
    b.eq ejecutar_grises

    cmp x0, #3
    b.eq ejecutar_negativo

    cmp x0, #4
    b.eq ejecutar_ocultar

    cmp x0, #5
    b.eq ejecutar_extraer

    cmp x0, #6
    b.eq ejecutar_salir

    // Mostrar error de opcion invalida
    ldr x0, =mensaje_opcion_invalida
    mov x1, #len_opcion_invalida
    bl imprimir_texto

    b ciclo_menu

ejecutar_grises:    
    // =================== PROCESO PARA APLICAR EL FILTRO GRIS ================
    // Mostrar mensaje del filtro
    ldr x0, =mensaje_grises
    mov x1, #len_grises
    bl imprimir_texto

    // Enviar argumentos
    mov x0, x22
    mov x1, x23
    mov x2, x24
    mov x3, x25

    // Aplicar filtro
    bl filtro_grises

    // Guardar direccion de los calculos
    mov x27, x0

    // Mostrar encabezado de calculos
    ldr x0, =mensaje_calculos
    mov x1, #len_calculos
    bl imprimir_texto

    // Cantidad de valores a mostrar
    mov x28, #6

    mostrar_calculos_grises:

        // Leer valor
        ldr w0, [x27]
        bl imprimir_entero

        // Mostrar espacio
        ldr x0, =espacio
        mov x1, #1
        bl imprimir_texto

        // Avanzar al siguiente valor
        add x27, x27, #4

        subs x28, x28, #1
        b.ne mostrar_calculos_grises
    
    // Salto de linea
    ldr x0, =salto_linea
    mov x1, #1
    bl imprimir_texto
    
    // Mostrar mensaje final
    ldr x0, =mensaje_resultado_grises
    mov x1, #len_resultado_grises
    bl imprimir_texto

    b guardar_resultado

ejecutar_sepia:
    // =================== PROCESO PARA APLICAR EL FILTRO SEPIA ================
    // Mostrar mensaje del filtro
    ldr x0, =mensaje_sepia
    mov x1, #len_sepia
    bl imprimir_texto

    // Enviar argumentos
    mov x0, x22
    mov x1, x23
    mov x2, x24
    mov x3, x25

    bl filtro_sepia

    mov x27, x0

    // Mostrar encabezado
    ldr x0, =mensaje_traza_sepia
    mov x1, #len_traza_sepia
    bl imprimir_texto

    // Mostrar calculos del rojo
    ldr x0, =msg_sepia_r
    mov x1, #3
    bl imprimir_texto

    mov x0, x27
    mov x1, #7
    bl imprimir_lista_u32

    // Mostrar calculos del verde
    ldr x0, =msg_sepia_g
    mov x1, #3
    bl imprimir_texto

    add x0, x27, #28
    mov x1, #7
    bl imprimir_lista_u32

    // Mostrar calculos del azul
    ldr x0, =msg_sepia_b
    mov x1, #3
    bl imprimir_texto

    add x0, x27, #56
    mov x1, #7
    bl imprimir_lista_u32

    b guardar_resultado

ejecutar_negativo:
    // =================== PROCESO PARA APLICAR EL FILTRO NEGATIVO ================
    // Mostrar mensaje del filtro
    ldr x0, =mensaje_negativo
    mov x1, #len_negativo
    bl imprimir_texto

    // Enviar argumentos
    mov x0, x22
    mov x1, x23
    mov x2, x24
    mov x3, x25

    // Aplicar filtro
    bl filtro_negativo

    // Guardar direccion de los calculos
    mov x27, x0

    // Mostrar encabezado
    ldr x0, =mensaje_traza_negativo
    mov x1, #len_traza_negativo
    bl imprimir_texto

    // Imprimir los seis valores
    mov x0, x27
    mov x1, #6
    bl imprimir_lista_u32

    b guardar_resultado

ejecutar_ocultar:

    // Solicitar mensaje
    ldr x0, =solicitar_mensaje
    mov x1, #len_solictar_mensaje
    bl imprimir_texto

    // Leer mensaje
    ldr x0, =buffer_mensaje
    mov x1, #CAPACIDAD_MENSAJE
    bl leer_linea

    // Verificar entrada
    cmp x0, #0
    b.lt error_texto

    // Enviar longitud del mensaje
    mov x5, x0

    // Enviar argumentos
    mov x0, x22
    mov x1, x23
    mov x2, x24
    mov x3, x25
    ldr x4, =buffer_mensaje

    // Ocultar mensaje
    bl ocultar_mensaje

    // Verificar resultado
    cmp x0, #-1
    b.eq error_espacio 

    cmp x0, #0
    b.ne error_texto

    // Mostrar confirmacion
    ldr x0, =mensaje_oculto
    mov x1, #len_mensaje_oculto
    bl imprimir_texto

    b guardar_resultado

ejecutar_extraer:

    // Mostrar mensaje de extraccion
    ldr x0, =mensaje_extrayendo
    mov x1, #len_extrayendo
    bl imprimir_texto

    // Enviar argumentos
    mov x0, x22
    mov x1, x23
    mov x2, x24
    mov x3, x25
    ldr x4, =buffer_mensaje

    // Extraer mensaje
    bl extraer_mensaje

    // Verificar resultado
    cmp x0, #0
    b.lt error_extraccion 

    // Guardar longitud del mensaje
    mov x26, x0

    // Mostrar encabezado
    ldr x0, =mensaje_extraido
    mov x1, #len_extraido
    bl imprimir_texto

    // Mostrar mensaje recuperado
    ldr x0, =buffer_mensaje
    mov x1, x26
    bl imprimir_texto

    // Mostrar salto de linea
    ldr x0, =salto_linea
    mov x1, #1
    bl imprimir_texto

    b ciclo_menu

guardar_resultado:

    // Solicitar ruta de salida
    ldr x0, =solicitar_ruta_salida
    mov x1, #len_solicitar_salida
    bl imprimir_texto

    // Leer ruta ingresada
    ldr x0, =buffer_ruta_salida
    mov x1, #MAX_RUTA
    bl leer_linea

    // Verificar ruta demasiado larga o invalida
    cmn x0, #1
    b.eq error_ruta_salida

    // Verificar entrada
    cmp x0, #0
    b.le cancelar_guardado

    // Guardar longitud de la ruta
    mov x26, x0

    // Enviar argumentos
    mov x1, x0
    ldr x0, =buffer_ruta_salida

    // validar extension
    bl validar_extension_bmp

    // Verificar resultado
    cmp x0, #0
    b.ne error_ruta_salida

    // Enviar argumentos
    ldr x0, =buffer_ruta_salida
    mov x1, x21

    // Guardar imagen modificada
    bl bmp_guardar_imagen

    // Verificar resultado
    cmp x0, #0
    b.lt error_guardado

    // Mostrar mensaje exitoso
    ldr x0, =mensaje_guardado_salida
    mov x1, #len_guardado_salida
    bl imprimir_texto

    // Mostrar ruta utilizada
    ldr x0, =buffer_ruta_salida
    mov x1, x26
    bl imprimir_texto

    // Imprimir salto de linea
    ldr x0, =salto_linea
    mov x1, #1
    bl imprimir_texto

    b ciclo_menu

cancelar_guardado:

    ldr x0, =mensaje_guardado_cancelado
    mov x1, #len_guardado_cancelado
    bl imprimir_texto

    b ciclo_menu

ejecutar_salir:

    // Mostrar mensaje de despedida
    ldr x0, =mensaje_despedida
    mov x1, #len_despedida
    bl imprimir_texto

    b fin_programa

fin_programa:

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

    // Como ahora mantenemos abierto el archivo hasta que termina la carga,
    // debemos cerrarlo también cuando alguna validación falle.
    mov x0, x19
    bl bmp_cerrar

    mov x0, #STDOUT
    ldr x1, =mensaje_error_cabecera
    mov x2, #len_error_cabecera
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_firma:

    // Como ahora mantenemos abierto el archivo hasta que termina la carga,
    // debemos cerrarlo también cuando alguna validación falle.
    mov x0, x19
    bl bmp_cerrar

    mov x0, #STDOUT
    ldr x1, =mensaje_error_firma
    mov x2, #len_error_firma
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_campos:

    // Como ahora mantenemos abierto el archivo hasta que termina la carga,
    // debemos cerrarlo también cuando alguna validación falle.
    mov x0, x19
    bl bmp_cerrar

    mov x0, #STDOUT
    ldr x1, =mensaje_error_campos
    mov x2, #len_error_campos
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_tamano:

    // Como ahora mantenemos abierto el archivo hasta que termina la carga,
    // debemos cerrarlo también cuando alguna validación falle.
    mov x0, x19
    bl bmp_cerrar

    mov x0, #STDOUT
    ldr x1, =mensaje_error_tamano
    mov x2, #len_error_tamano
    mov x8, #SYS_WRITE
    svc #0

    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_carga:

    // Cerrar archivo
    mov x0, x19
    bl bmp_cerrar

    // Mostrar mensaje de error
    mov x0, #STDOUT
    ldr x1, =mensaje_error_carga
    mov x2, #len_error_carga
    mov x8, #SYS_WRITE
    svc #0

    // Finalizar programa
    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0

error_guardado:

    ldr x0, =mensaje_error_guardado
    mov x1, #len_error_guardado
    bl imprimir_texto

    // Se coloca para que cuando no se pueda guardar una imagen, se tenga
    // la oportunidad de ingresar otra ruta sin aplicar nuevamente el filtro
    b guardar_resultado

error_espacio:

    ldr x0, =mensaje_error_espacio
    mov x1, #len_error_espacio
    bl imprimir_texto

    b ciclo_menu

error_texto:

    ldr x0, =mensaje_error_texto
    mov x1, #len_error_texto
    bl imprimir_texto

    b ciclo_menu

error_extraccion:

    ldr x0, =mensaje_error_extraccion
    mov x1, #len_error_extraccion
    bl imprimir_texto

    b ciclo_menu

error_ruta_salida:

    ldr x0, =mensaje_ruta_salida_invalida
    mov x1, #len_ruta_salida_invalida
    bl imprimir_texto

    b guardar_resultado

error_extension:

    // Mostrar mensaje de error
    ldr x0, =mensaje_error_extension
    mov x1, #len_error_extension
    bl imprimir_texto

    // Finalizar con error
    mov x0, #1
    mov x8, #SYS_EXIT
    svc #0
