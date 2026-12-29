**UNIVERSIDAD DE SAN CARLOS DE GUATEMALA**
Facultad de Ingenieria
Arquitectura de Computadores y Ensambladores 1 - Proyecto 2
Nombre: Yosselin Aracely Oxlaj González
Carne: 202503415

---

## 1. Descripcion del proyecto

El proyecto consiste en una aplicación de consola desarrollada en ensamblador ARM64 que permite procesar archivos BMP de 24 bits sin compresión. El programa lee la imagen directamente desde el archivo, valida su estructura, almacena sus datos en memoria y permite aplicar filtros de color u ocultar y recuperar mensajes ASCII mediante el bit menos significativo (LSB).

Los filtros sepia y escala de grises se implementan mediante aritmética entera de punto fijo, utilizando un factor de escala de 1024. El filtro negativo opera directamente sobre cada canal de color. No se utilizan instrucciones de punto flotante, NEON, bibliotecas externas de procesamiento de imágenes ni funciones de la biblioteca estándar de C para el procesamiento.

## 2. Entorno de desarrollo y ejecución
| Herramienta | Función |
|---|---|
| WSL / Linux | Entorno de desarrollo |
| Visual Studio Code | Edición del código fuente |
| GNU Assembler para AArch64 | Ensamblado de los módulos |
| GNU Linker para AArch64 | Enlazado del ejecutable |
| QEMU User (AArch64) | Emulación del ejecutable ARM64 |

### Compilación y ejecución

Desde la carpeta principal del repositorio ejecute los siguiente comando:

- Para ensamblar los archivos fuente

```bash
aarch64-linux-gnu-as -g -o build/main.o src/main.s

aarch64-linux-gnu-as -g -o build/bmp.o src/bmp.s

aarch64-linux-gnu-as -g -o build/filtros.o src/filtros.s

aarch64-linux-gnu-as -g -o build/esteganografia.o src/esteganografia.s

aarch64-linux-gnu-as -g -o build/utils.o src/utils.s

aarch64-linux-gnu-as -g -o build/menu.o src/menu.s
```

- Para enlazar los archivos objeto

```bash
aarch64-linux-gnu-ld -o build/editor_bmp build/main.o build/bmp.o build/filtros.o build/esteganografia.o build/utils.o build/menu.o
```

- Para ejecutar el programa

```bash
qemu-aarch64 build/editor_bmp
```

## 3. Arquitectura del programa

El código se divide en seis módulos, cada uno con una responsabilidad específica.

| Módulo | Responsabilidad |
|---|---|
| `main.s` | Coordina la carga, el menú, las operaciones y el guardado. |
| `bmp.s` | Maneja archivos, valida cabeceras, calcula dimensiones y administra los búferes de la imagen. |
| `filtros.s` | Aplica los tres filtros y conserva los cálculos del primer píxel. |
| `esteganografia.s` | Oculta y extrae mensajes ASCII y muestra la traza LSB de la segunda letra. |
| `utils.s` | Proporciona lectura de líneas, impresión y validación reutilizable de la extensión BMP. |
| `menu.s` | Presenta las opciones del menú y valida la selección. |

```mermaid
flowchart TD
    M["main.s - Control principal"]
    M --> BMP["bmp.s - Carga y guardado"]
    M --> F["filtros.s - Filtros"]
    M --> E["esteganografia.s - LSB"]
    M --> MN["menu.s - Menú"]
    M --> U["utils.s - Utilidades"]
    MN --> U
    E --> U
    BMP --> L["Linux - Syscalls"]
    U --> L
```

## 4. Flujo de funcionamiento

1. El programa solicita la ruta absoluta de una imagen BMP.
2. Comprueba la extensión, abre el archivo y lee su cabecera.
3. Valida el formato y el tamaño; carga la imagen completa en memoria.
4. Obtiene la dirección de los píxeles, el ancho, la altura absoluta y el stride.
5. Respalda la imagen original en un segundo búfer.
6. Presenta el menú y ejecuta la opción seleccionada.
7. Solicita una ruta de salida cuando se modifica la imagen.
8. Regresa al menú y restaura el búfer original para que cada operación se aplique de forma independiente.
9. Finaliza cuando se selecciona la opción de salir.

![Diagrama_general](img/Diagrama_General.png)

### Formato del menú

| Opción | Operación |
|---:|---|
| 1 | Filtro sepia |
| 2 | Filtro escala de grises |
| 3 | Filtro negativo |
| 4 | Ocultar mensaje |
| 5 | Extraer mensaje |
| 6 | Salir |

La ruta de entrada debe ser absoluta y terminar en `.bmp`; la ruta de salida puede ser absoluta o relativa. La validación distingue mayúsculas de minúsculas. El programa crea un archivo nuevo y evita sobrescribir archivos existentes.

Para aplicar un filtro y ocultar un mensaje en su resultado, primero se guarda la imagen filtrada, luego se vuelve a ejecutar el programa cargando dicha imagen y se selecciona la opción 4. Esto permite respetar el orden filtro → ocultamiento sin aplicar operaciones acumulativas accidentalmente.

## 5. Formato del archivo BMP y gestión de memoria

El formato compatible es BMP de 24 bits, sin compresión. Los datos numéricos de la cabecera se encuentran en orden little-endian. La cabecera básica ocupa 54 bytes: 14 bytes de la cabecera de archivo y 40 bytes de la cabecera DIB mínima.

### Campos de cabecera

| Offset (decimal) | Tamaño | Campo | Validación o uso |
|---:|---:|---|---|
| 0 | 2 bytes | Firma | `BM` (0x4D42 leído como entero little-endian) |
| 2 | 4 bytes | Tamaño del archivo | Debe coincidir con el tamaño real |
| 10 | 4 bytes | Offset de píxeles | Localiza el inicio de la matriz de colores |
| 14 | 4 bytes | Tamaño DIB | Mínimo 40 bytes |
| 18 | 4 bytes | Ancho | Mayor que cero |
| 22 | 4 bytes | Altura con signo | Distinta de cero; se utiliza su valor absoluto |
| 26 | 2 bytes | Planos | 1 |
| 28 | 2 bytes | Bits por píxel | 24 |
| 30 | 4 bytes | Compresión | 0 (sin compresión) |
| 34 | 4 bytes | Tamaño de datos de imagen | Campo informativo del formato BMP |

La posición final de los píxeles, calculada con el stride y la altura absoluta, debe encontrarse dentro del tamaño declarado del archivo. El programa no supone que el offset de píxeles siempre sea 54: lo lee de la cabecera.

### Orden de color y padding

Cada píxel está formado por tres bytes en orden **B, G, R**. Cada fila del BMP se alinea a un múltiplo de cuatro bytes:

```text
bytes_utiles = ancho * 3
stride       = (bytes_utiles + 3) & ~3
padding      = stride - bytes_utiles
```

Ejemplo: con ancho 5, una fila tiene 15 bytes útiles y 1 byte de relleno; por tanto, el stride es 16.

```text
Fila: [B G R][B G R][B G R][B G R][B G R][PAD]
      |----------- 15 bytes ------------|  1
      |--------------- 16 bytes -----------|
```

Los filtros y la esteganografía recorren los bytes útiles y avanzan mediante el stride al pasar de una fila a otra. El padding se conserva sin modificaciones.

Cuando la altura es positiva, las filas se almacenan de abajo hacia arriba. Cuando es negativa, se almacenan de arriba hacia abajo. Para ambos casos se recorren las filas en el orden físico del archivo utilizando la altura absoluta y se conserva el signo original en la cabecera.

### Búferes de memoria

| Búfer | Capacidad | Uso |
|---|---:|---|
| `cabecera_bmp` | 54 bytes | Lectura y validación inicial |
| `buffer_imagen` | 16 MiB | Archivo BMP completo en memoria |
| `buffer_original` | 16 MiB | Respaldo de la imagen cargada |
| `info_bmp` | 24 bytes | Ancho, altura absoluta y stride (64 bits cada uno) |
| `buffer_mensaje` | 101 bytes | Hasta 100 caracteres y byte nulo |
| `traza_grises` | 24 bytes | Seis resultados de 32 bits |
| `traza_sepia` | 84 bytes | 21 resultados de 32 bits |
| `traza_negativo` | 24 bytes | Seis resultados de 32 bits |
| `traza_segundo_lsb` | 16 bytes | Ocho pares original/modificado |

La memoria se reserva de forma estática en la sección `.bss`. Se valida que el archivo completo no sobrepase los 16 MiB del búfer antes de cargarlo. Al finalizar el proceso, Linux libera la memoria asociada.

## 6. Filtros de color

### 6.1 Aritmética de punto fijo

Los coeficientes decimales se multiplican por 1024 (2¹⁰) y se redondean a enteros. Para cada canal se calcula un acumulado S, se suma 512 para redondear y se realiza un desplazamiento de 10 bits a la derecha.

```text
S = K_R * R + K_G * G + K_B * B
C = (S + 512) >> 10
C_final = min(255, C)
```

Todos los coeficientes de estos filtros son no negativos. La saturación evita superar el valor máximo de un byte. En escala de grises los pesos suman 1024, por lo que el resultado ya está dentro del rango.

La aproximación de los coeficientes puede producir pequeñas diferencias respecto del cálculo decimal. El resultado del ensamblador debe coincidir exactamente con la referencia de aritmética entera.

### 6.2 Escala de grises

La luminancia de un píxel se calcula con los siguientes coeficientes:

```text
Y = 0.299 R + 0.587 G + 0.114 B
```

En la implementación entera:

```text
S = 306 R + 601 G + 117 B
Y = (S + 512) >> 10
R' = G' = B' = Y
```

La rutina `filtro_grises` almacena en la traza los tres productos, la suma, la suma redondeada y el valor final. El programa principal utiliza `imprimir_lista_u32` para mostrar esos seis valores.

### 6.3 Sepia

La transformación se realiza mediante una matriz de coeficientes:

| Canal de salida | Coeficientes decimales R, G, B | Coeficientes enteros R, G, B |
|---|---|---|
| R' | 0.393, 0.769, 0.189 | 402, 787, 194 |
| G' | 0.349, 0.686, 0.168 | 357, 702, 172 |
| B' | 0.272, 0.534, 0.131 | 279, 547, 134 |

La rutina `filtro_sepia` conserva los tres canales originales antes de calcular y escribir los nuevos valores. Llama a `sepia_canal` una vez por canal. Esta subrutina multiplica, suma, redondea, divide por desplazamiento y satura el resultado a 255.

Se imprimen siete valores por canal del primer píxel: los tres productos, S, S+512, el cociente y el valor final saturado.

### 6.4 Negativo

Se invierte de forma independiente la intensidad de cada canal:

```text
R' = 255 - R
G' = 255 - G
B' = 255 - B
```

No requiere factor de escala ni punto flotante. La traza de `filtro_negativo` muestra los tres canales originales y los tres modificados.

## 7. Esteganografía mediante LSB

La técnica LSB permite almacenar información en el bit menos significativo de cada byte de color. Al cambiar exclusivamente ese bit, la intensidad de un canal varía como máximo en una unidad.

### 7.1 Capacidad

Cada carácter ASCII requiere ocho bytes de color. El byte nulo que indica el fin del mensaje también requiere ocho bytes.

```text
bits_requeridos = (longitud_mensaje + 1) * 8
capacidad       = ancho * altura_absoluta * 3
```

Se acepta el mensaje cuando los bits requeridos no superan la capacidad y su longitud no excede 100 caracteres. Se rechazan los caracteres cuyo valor supera 127 o contiene un byte nulo dentro del texto. La rutina de entrada sustituye el salto de línea por el terminador nulo en el búfer.

### 7.2 Ocultamiento

Por cada carácter, se procesan sus ocho bits desde el menos significativo. Para cada canal de color:

```text
bit = caracter & 1
byte_modificado = (byte_original & 0xFE) | bit
caracter = caracter >> 1
```

La máscara 0xFE limpia el bit menos significativo y la operación OR inserta el bit del mensaje. Se avanza al siguiente canal y se omite el padding al cambiar de fila. Se oculta el terminador nulo al finalizar.

### 7.3 Traza de la segunda letra

La primera letra consume los primeros ocho bytes de color. La segunda comienza en el índice 8, correspondiente al canal rojo, y utiliza los canales en orden R, B, G, R, B, G, R, B.

Para el mensaje `Hola mundo`, la segunda letra es `o`, con valor ASCII 111 y representación binaria 01101111. Los bits se insertan en el orden 1, 1, 1, 1, 0, 1, 1, 0.

Ejemplo ilustrativo cuando los ocho canales originales valen 255:

```text
Segunda letra: o
R 11111111 -> 11111111
B 11111111 -> 11111111
G 11111111 -> 11111111
R 11111111 -> 11111111
B 11111111 -> 11111110
G 11111111 -> 11111111
R 11111111 -> 11111111
B 11111111 -> 11111110
Binario de la segunda letra: 01101111
```

La traza conserva los bytes originales y modificados en memoria para imprimirlos después del ocultamiento. El binario final corresponde al valor ASCII original de la segunda letra. En mensajes de menos de dos caracteres no se imprime esa traza.

### 7.4 Extracción

La rutina `extraer_mensaje` obtiene el LSB de ocho bytes útiles y reconstruye un carácter colocando cada bit en su posición correspondiente:

```text
bit = byte_color & 1
caracter = caracter | (bit << posicion_bit)
```

El proceso termina al reconstruir el byte nulo. Si se agota la capacidad, aparece un carácter no ASCII o se supera el límite sin un terminador válido, se informa un error. El máximo de salida es de 100 caracteres.

```mermaid
flowchart LR
    A["Texto ASCII"] --> B["Separar 8 bits por carácter"]
    B --> C["Limpiar LSB e insertar bit"]
    C --> D["BMP con mensaje"]
    D --> E["Leer LSB de 8 canales"]
    E --> F["Reconstruir carácter"]
    F --> G{"Byte nulo"}
    G -- No --> E
    G -- Sí --> H["Mostrar mensaje"]
```
La esteganografía implementada no es cifrado ni incorpora una firma de autenticidad del mensaje; una imagen sin texto ocultado podría tener por coincidencia una secuencia de LSB válida.

## 8. Rutinas principales y convención de llamada

| Rutina | Argumentos | Resultado |
|---|---|---|
| `bmp_abrir` | x0: ruta terminada en nulo | x0: descriptor o error |
| `bmp_leer_cabecera` | x0: descriptor | x0: 0 o -1 |
| `bmp_validar_firma`, `bmp_validar_campos` | Cabecera almacenada | x0: 0 o -1 |
| `bmp_tamano_real` | x0: descriptor | x0: tamaño o error |
| `bmp_validar_tamano_real` | x0: tamaño real | x0: 0 o -1 |
| `bmp_cargar_imagen` | x0: descriptor, x1: tamaño | x0: 0 o -1 |
| `bmp_cerrar` | x0: descriptor | x0: resultado de cierre |
| `bmp_obtener_pixeles` | Búfer de imagen | x0: dirección de los píxeles |
| `bmp_obtener_info` | Búfer de imagen | x0: dirección de ancho, alto y stride |
| `bmp_sumar_pixeles` | x0: píxeles, x1: ancho, x2: alto, x3: stride | x0: suma BGR |
| `bmp_respaldar_imagen`, `bmp_restaurar_imagen` | x0: tamaño | Copia entre búferes |
| `bmp_guardar_imagen` | x0: ruta, x1: tamaño | x0: 0 o -1 |
| `filtro_grises`, `filtro_sepia`, `filtro_negativo` | x0: píxeles, x1: ancho, x2: alto, x3: stride | x0: dirección de la traza |
| `sepia_canal` | w0–w2: R,G,B; w3–w5: coeficientes; x6: traza o cero | w0: canal calculado |
| `ocultar_mensaje` | x0–x3: datos de imagen; x4: mensaje; x5: longitud | x0: 0 (éxito), -1 (espacio), -2 (mensaje inválido) |
| `extraer_mensaje` | x0–x3: datos de imagen; x4: búfer de salida | x0: longitud o -1 |
| `leer_linea` | x0: búfer, x1: capacidad | x0: longitud o error |
| `validar_extension_bmp` | x0: ruta, x1: longitud | x0: 0 o -1 |
| `imprimir_texto` | x0: dirección, x1: longitud | Escritura en consola |
| `imprimir_entero` | x0: entero sin signo | Escritura decimal |
| `imprimir_lista_u32` | x0: lista, x1: cantidad | Escritura de los valores |
| `imprimir_binario8` | w0: byte | Escritura de ocho bits |
| `menu_mostrar` | Sin argumentos | x0: 1–6, 0 (inválida), -1 (EOF/error) |

### AAPCS64

Los argumentos de las funciones se pasan mediante x0–x7 y el valor de retorno se entrega en x0. Se utilizan registros temporales para cálculos de vida corta. Las funciones que modifican registros preservados por el callee (x19–x28) los guardan y restauran; las que llaman a otras funciones conservan x30 antes de ejecutar BL. La pila se mantiene alineada a 16 bytes.

### Llamadas al sistema de Linux

| Syscall | Número ARM64 | Uso |
|---|---:|---|
| openat | 56 | Abrir o crear archivos |
| close | 57 | Cerrar descriptores |
| lseek | 62 | Obtener tamaño o mover posición de lectura |
| read | 63 | Lectura de archivos y entrada estándar |
| write | 64 | Escritura en archivos y consola |
| unlinkat | 35 | Eliminar un archivo de salida incompleto |
| exit | 93 | Finalizar el proceso |

Las funciones utilizan x8 para el número de syscall, x0–x5 para sus argumentos según corresponda y la instrucción `svc #0` para solicitar el servicio al sistema operativo.

## 10. Pruebas realizadas y resultados

### 10.1. Conservación de los bytes de padding

Para verificar el correcto recorrido de la matriz de píxeles, se utilizó una imagen BMP de 24 bits con dimensiones de 5 × 8 píxeles. Debido a que cada píxel ocupa tres bytes, cada fila contiene 15 bytes de color y un byte adicional de relleno, obteniendo un stride de 16 bytes.

Mediante la extensión Hex Editor de Visual Studio Code, se identificaron las posiciones correspondientes a los bytes de padding en la imagen original, con el propósito de comprobar que estos permanecieran intactos después de aplicar los filtros y el procedimiento de esteganografía.

| Parámetro | Valor |
|---|---:|
| Ancho | 5 píxeles |
| Alto | 8 píxeles |
| Bytes útiles por fila | 15 |
| Padding por fila | 1 byte |
| Stride | 16 bytes |
| Offset de píxeles | 54 bytes |

Las posiciones hexadecimales correspondientes a los bytes de relleno son: `0x45`, `0x55`, `0x65`, `0x75`, `0x85`, `0x95`, `0xA5` y `0xB5`.

- IMAGEN ORIGINAL

<img src="imagenes/prueba_padding.bmp"
     width="250">

- IMAGEN APLICANDO FILTRO SEPIA

<img src="resultados/sepia_padding.bmp"
     width="250">

Las siguientes imagenes sirven como comprobacion de que el filtro sepia modificó los canales de color, pero conservó los ocho bytes de padding

También con dichas imagenes se puede verificar que el resultado matematico del filtro, el primer pixel comienza en el offset 0x36

Primer pixel:
B G R = 1E 32 64 = 30, 50, 100

Imagen original 

![original](img/evidencia_original.png)

Imagen con filtro sepia

Primer pixel:
B G R = 3A 4A 53 = 58, 74, 83

![sepia](img/evidencia_sepia.png)

Resultado obtenido al ejecutar el programa:
![sepia_terminal](img/sepia_terminal.png)

- IMAGEN APLICANDO FILTRO ESCALA DE GRISES

<img src="resultados/grises_padding.bmp"
     width="250">

Las siguientes imagenes sirven como comprobacion de que el filtro escala de grises modificó los canales de color, pero conservó los ocho bytes de padding

También con dichas imagenes se puede verificar que el resultado matematico del filtro, el primer pixel comienza en el offset 0x36

Primer pixel:
B G R = 1E 32 64 = 30, 50, 100

Imagen original 

![original](img/evidencia_original.png)

Imagen con filtro escala de grises

Primer pixel:
B G R = 3F 3F 3F = 63, 63, 63

![grises](img/evidencia_grises.png)

Resultado obtenido al ejecutar el programa:
![grises_terminal](img/grises_terminal.png)

- IMAGEN APLICANDO FILTRO NEGATIVO

<img src="resultados/negativo_padding.bmp"
     width="250">

Las siguientes imagenes sirven como comprobacion de que el filtro negativo modificó los canales de color, pero conservó los ocho bytes de padding

También con dichas imagenes se puede verificar que el resultado matematico del filtro, el primer pixel comienza en el offset 0x36

Primer pixel:
B G R = 1E 32 64 = 30, 50, 100

Imagen original 

![original](img/evidencia_original.png)

Imagen con filtro negativo

Primer pixel:
B G R = E1 CD 9B = 255, 205, 155

![grises](img/evidencia_negativo.png)

Resultado obtenido al ejecutar el programa:
![grises_terminal](img/negativo_terminal.png)

- IMAGEN APLICANDO ESTEGANOGRAFIA LSB

Imagen original 

![original](img/evidencia_original.png)

Imagen con el mensaje oculto "Hola mundo"


![oculto](img/evidencia_oculto.png)

Mediante la comparación hexadecimal de la imagen original y la imagen que contiene el mensaje oculto, se comprobó que las modificaciones de los ocho bytes correspondientes a la segunda letra se limitaron al bit menos significativo de cada canal de color.

La secuencia de bits recuperada corresponde al código ASCII de la letra «o», cuyo valor binario es `01101111`. Asimismo, se verificó que el algoritmo omite correctamente los bytes de padding durante el recorrido entre filas, conservando su valor original y manteniendo intacta la cabecera del archivo BMP.

### 10.2. Procesamiento de imágenes BMP con altura negativa

Para comprobar el tratamiento de imágenes almacenadas de arriba hacia abajo, se utilizó una imagen BMP de 24 bits con un ancho de 5 píxeles y una altura de -8 píxeles.

Mediante Hex Editor, se verificó que los cuatro bytes correspondientes al campo de altura, ubicado en el offset `0x16`, contienen la secuencia hexadecimal `F8 FF FF FF`, equivalente a -8 en complemento a dos de 32 bits.

El programa utiliza el valor absoluto de la altura para recorrer la matriz de píxeles, mientras conserva el signo original en la cabecera del archivo.

![altura_negativa](img/altura_negativa.png)

#### Resultados obtenidos — Filtro sepia con altura negativa

Después de aplicar el filtro sepia, se comprobó mediante la inspección hexadecimal que el campo de altura conservó su valor original de `F8 FF FF FF`, manteniendo la orientación de la imagen.

Los nuevos valores de los canales BGR del primer píxel fueron `0x85`, `0xAA` y `0xBF`, respectivamente, coincidiendo con los resultados esperados. Asimismo, se verificó la conservación de los bytes de padding y de la cabecera del archivo BMP.

![sepia_altura_negativa](img/sepia_altura_negativa.png)

## 10.3 Comparación de aritmética entera y punto flotante

El objetivo de esta prueba es comprobar que los resultados obtenidos
mediante aritmética entera con un factor de escala de 1024 coinciden
con los resultados obtenidos mediante operaciones en punto flotante,
dentro de la precisión esperada.

Para realizar la comprobación se utilizará el primer píxel de la
imagen `prueba_padding.bmp`, cuyos canales son:

| Canal | Valor decimal | Valor hexadecimal |
|-------|---------------|-------------------|
| Rojo (R)  | 100 | 64 |
| Verde (G) | 50  | 32 |
| Azul (B)  | 30  | 1E |

#### Filtro escala de grises

**Cálculo en punto flotante**

Gris = (0.299 × R) + (0.587 × G) + (0.114 × B)

Gris = (0.299 × 100) + (0.587 × 50) + (0.114 × 30)

Gris = 29.90 + 29.35 + 3.42

Gris = 62.67

**Resultado redondeado: 63**

**Cálculo mediante aritmética entera**

Se utilizan los coeficientes escalados por un factor de 1024.

| Coeficiente original | Coeficiente entero |
|----------------------|--------------------|
| 0.299 | 306 |
| 0.587 | 601 |
| 0.114 | 117 |

S = (306 × R) + (601 × G) + (117 × B)

S = (306 × 100) + (601 × 50) + (117 × 30)

S = 30600 + 30050 + 3510

S = 64160

Se suma 512 para realizar el redondeo:

S = 64160 + 512 = 64672

Se realiza un corrimiento de 10 bits hacia la derecha,
equivalente a una división entera entre 1024:

Gris = 64672 >> 10

**Resultado final: 63**

![grises_terminal](img/grises_terminal.png)

#### Filtro sepia

**Cálculo en punto flotante**

Canal rojo:

- R' = (0.393 × 100) + (0.769 × 50) + (0.189 × 30)
- R' = 39.30 + 38.45 + 5.67
- R' = 83.42 ≈ 83

Canal verde:

- G' = (0.349 × 100) + (0.686 × 50) + (0.168 × 30)
- G' = 34.90 + 34.30 + 5.04
- G' = 74.24 ≈ 74

Canal azul:

- B' = (0.272 × 100) + (0.534 × 50) + (0.131 × 30)
- B' = 27.20 + 26.70 + 3.93
- B' = 57.83 ≈ 58

**Resultado final RGB: (83, 74, 58)**

**Cálculo mediante aritmética entera**

Se utilizan los siguientes coeficientes escalados:

| Canal | Coeficiente R | Coeficiente G | Coeficiente B |
|-------|---------------|---------------|---------------|
| Rojo  | 402 | 787 | 194 |
| Verde | 357 | 702 | 172 |
| Azul  | 279 | 547 | 134 |

Canal rojo:

- S = (402 × 100) + (787 × 50) + (194 × 30)
- S = 40200 + 39350 + 5820
- S = 85370
- S + 512 = 85882
- R' = 85882 >> 10
- R' = 83

Canal verde:

- S = (357 × 100) + (702 × 50) + (172 × 30)
- S = 35700 + 35100 + 5160
- S = 75960
- S + 512 = 76472
- G' = 76472 >> 10
- G' = 74

Canal azul:

- S = (279 × 100) + (547 × 50) + (134 × 30)
- S = 27900 + 27350 + 4020
- S = 59270
- S + 512 = 59782
- B' = 59782 >> 10
- B' = 58

**Resultado final RGB: (83, 74, 58)**
![sepia_terminal](img/sepia_terminal.png)

#### Comparación de resultados

| Filtro | Canal | Punto flotante | Valor redondeado | Aritmética entera | Diferencia |
|--------|-------|----------------|------------------|-------------------|------------|
| Grises | Gris  | 62.67 | 63 | 63 | 0 |
| Sepia  | R     | 83.42 | 83 | 83 | 0 |
| Sepia  | G     | 74.24 | 74 | 74 | 0 |
| Sepia  | B     | 57.83 | 58 | 58 | 0 |

#### Resultado de la prueba

Se comprobó que, para el píxel evaluado, los cálculos realizados
mediante aritmética entera producen los mismos valores que los
obtenidos mediante operaciones en punto flotante después del redondeo.

El uso de un factor de escala de 1024, la suma de 512 y el corrimiento
de 10 bits permite aproximar las operaciones decimales sin utilizar
registros ni instrucciones de punto flotante, cumpliendo con las
restricciones establecidas para el proyecto.

## Conclusión

Mediante el desarrollo de este proyecto se logró implementar un editor
de imágenes BMP utilizando lenguaje ensamblador ARM64, aplicando
conocimientos sobre el manejo de memoria, registros, operaciones
aritméticas y manipulación de datos binarios.

Se implementaron correctamente los filtros sepia, escala de grises y
negativo, utilizando exclusivamente aritmética entera. Asimismo, se
comprobó que los cálculos realizados mediante un factor de escala de
1024 permiten obtener resultados equivalentes a los cálculos en punto
flotante dentro de la precisión esperada.

También se implementó la técnica de esteganografía LSB, permitiendo
ocultar y recuperar mensajes ASCII sin alterar perceptiblemente la
apariencia visual de las imágenes. A través de las pruebas realizadas
se verificó la conservación de la cabecera, los bytes de padding y el
correcto procesamiento de imágenes con altura negativa.

Finalmente, el desarrollo del proyecto permitió fortalecer los
conocimientos sobre la arquitectura ARM64 y comprender cómo se pueden
procesar archivos binarios directamente a bajo nivel, sin depender
de bibliotecas externas para el procesamiento de imágenes.