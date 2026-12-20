AS = aarch64-linux-gnu-as // ensamblador ARM54
LD = aarch64-linux-gnu-ld // Enlazador ARM64
QEMU = qemu-aarch64		  // Emulador ARM64

SRC = $(wildcard src/*.s) // Todos los archivos .s de la carpeta src
OBJ = $(patsubst src/%.s,build/%.o,$(SRC)) // Arquivos objeto .o generados
TARGET = build/editor_bmp // Ejecutable final del proyecto

.PHONY: all run clean

all: $(TARGET)

$(TARGET): $(OBJ)
	$(LD) -o $@ $^

build/%.o: src/%.s
	mkdir -p build
	$(AS) -g -o $@ $<  // -g Agrega información para depurar con GDB

run: all
	$(QEMU) $(TARGET)

clean:
	rm -rf build