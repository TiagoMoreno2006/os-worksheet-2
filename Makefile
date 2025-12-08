# alvo por defeito
all: task1 task2

build: all

task1: src/driver.c src/asm_io.asm src/asm_io.inc src/task1.asm
	nasm -f elf -I src src/asm_io.asm -o src/asm_io.o
	nasm -f elf -I src src/task1.asm -o src/task1.o
	gcc -m32 -c src/driver.c -o src/driver.o
	gcc -m32 src/driver.o src/asm_io.o src/task1.o -o task1

task2: src/driver.c src/asm_io.asm src/asm_io.inc src/task2.asm
	nasm -f elf -I src src/asm_io.asm -o src/asm_io.o
	nasm -f elf -I src src/task2.asm -o src/task2.o
	gcc -m32 -c src/driver.c -o src/driver.o
	gcc -m32 src/driver.o src/asm_io.o src/task2.o -o task2