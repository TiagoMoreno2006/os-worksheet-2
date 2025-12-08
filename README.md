# UFCFWK-15-2 – Operating Systems  
## Worksheet 1 – An Echo of Assembler

**Student ID:** 24042392  

This repository contains my work for Worksheet 1. It focuses on:

- calling x86 assembly from C;
- using the `asm_io` library for simple console I/O;
- practising loops, conditions and arrays in assembly;
- using `make` and a `Makefile` to build the programmes.

---

## Repository structure

The repository is organised as follows:

```text
os-worksheet-2/
  Makefile          # Root makefile – builds all targets
  README.md         # This file
  src/
    asm_io.asm      # I/O helper routines (provided, with read_string added)
    asm_io.inc
    driver.c        # C entry point, calls asm_main
    task1.asm       # Task 1 – simple integer addition
    task2.asm       # Task 2 – menu: name printer + array range sum
```

The code is designed to run in the UWE Linux environment using:

- `nasm` with `-f elf` (32-bit);
- `gcc` with `-m32`.

---

## Building with make

The worksheet asks for a simple makefile with a default rule that builds all executables from the previous tasks.

### Makefile (root)

The `Makefile` in the root directory is:

```text
# Default target: build everything
all: task1 task2

# Convenience alias
build: all

# Build task1 from sources in src/
task1: src/driver.c src/asm_io.asm src/asm_io.inc src/task1.asm
	nasm -f elf -I src src/asm_io.asm -o src/asm_io.o
	nasm -f elf -I src src/task1.asm -o src/task1.o
	gcc -m32 -c src/driver.c -o src/driver.o
	gcc -m32 src/driver.o src/asm_io.o src/task1.o -o task1

# Build task2 from sources in src/
task2: src/driver.c src/asm_io.asm src/asm_io.inc src/task2.asm
	nasm -f elf -I src src/asm_io.asm -o src/asm_io.o
	nasm -f elf -I src src/task2.asm -o src/task2.o
	gcc -m32 -c src/driver.c -o src/driver.o
	gcc -m32 src/driver.o src/asm_io.o src/task2.o -o task2

# Clean up object files and executables
clean:
	rm -f src/*.o task1 task2
```

> Note: commands under each target are indented with a **TAB**, as required by `make`.

### Build and run usage

From the repository root (`os-worksheet-2`):

```text
# Build everything (task1 and task2)
make
# or
make all
make build

# Run the programmes
./task1
./task2

# Build only one target
make task1
make task2

# Clean generated files
make clean
```

---

## Common C entry point

Both assembly tasks share the same C driver:

```text
/* src/driver.c */

int asm_main(void);

int main(void) {
    int ret_status;
    ret_status = asm_main();
    return ret_status;
}
```

- `main` is written in C.
- The real work is done in `asm_main`, which is implemented in assembly (`task1.asm` or `task2.asm`).
- This keeps the interface between C and assembly consistent.

---

## asm_io and read_string

The file `asm_io.asm` provides helper routines for input/output, such as:

- `print_int`
- `print_string`
- `read_int`
- `print_char`
- `read_char`
- `print_nl`

For this worksheet I also use a `read_string` routine to read a word (string without spaces) into a buffer.

### Calling convention for read_string

- The caller places the address of the destination buffer in `EAX`.
- `read_string` internally calls `scanf("%s", buffer)` using that address.
- The caller is responsible for providing a buffer large enough.

### Implementation of read_string (in asm_io.asm)

```assembler
read_string:
    enter 0,0              ; create an empty stack frame
    pusha                  ; save all general-purpose registers
    pushf                  ; save FLAGS

    ; EAX already contains the address of the buffer.
    ; We want to call: scanf("%s", buffer);

    push    eax                 ; 2nd argument: buffer
    push    dword string_format ; 1st argument: "%s"
    call    _scanf              ; _scanf is mapped to scanf
    add     esp, 8              ; remove the two arguments

    popf                        ; restore FLAGS
    popa                        ; restore registers
    leave                       ; restore stack frame
    ret
```

### Example usage of read_string

```assembler
mov eax, username   ; EAX = address of buffer
call read_string    ; reads a word into username
```

---

## Task 1 – Integer addition in assembly

### Aim

Task 1 implements `asm_main` to:

1. load two integers from global memory;
2. add them using registers;
3. store the result in a third global variable;
4. print the result via `print_int`.

### Code (src/task1.asm)

```assembler
%include "asm_io.inc"

segment .data
    integer1 dd 15          ; first integer
    integer2 dd 6           ; second integer

segment .bss
    result   resd 1         ; space for the result

segment .text
    global asm_main

asm_main:
    pusha                   ; save all registers

    ; Load the two integers and add them
    mov eax, [integer1]     ; EAX = integer1
    add eax, [integer2]     ; EAX = integer1 + integer2

    ; Store result in memory
    mov [result], eax

    ; Print result (value is still in EAX)
    call print_int

    popa                    ; restore registers
    mov eax, 0              ; return code to C (main)
    ret
```

### Example output

```text
$ ./task1
21
```

This task demonstrates:

- data and BSS declarations in NASM;
- moving data between memory and registers;
- simple arithmetic and printing via `asm_io`.

---

## Task 2 – Menu, name printer and array range sum

All of Task 2 is implemented in `src/task2.asm`.  
It reuses `driver.c` and `asm_io` and implements a simple interactive menu.

### Behaviour

When `./task2` runs, it repeatedly displays a menu with two options:

- **Option 1 – Name**
  - asks for the user’s name;
  - asks how many times to print it (must be between 50 and 100);
  - prints the name that many times, one per line;
  - returns to the main menu.

- **Option 2 – Array**
  - fills an array of 100 bytes with the values `1, 2, ..., 100`;
  - asks the user for a start and end position, with `1 ≤ start ≤ end ≤ 100`;
  - sums all array elements in that range;
  - prints the sum;
  - returns to the main menu.

The programme loops until it is terminated manually (for example with `Ctrl+C`).

### Data and BSS layout (src/task2.asm)

```assembler
segment .data
    msg1 db "what is your name = ", 0
    msg2 db "how many times would you like to print your name ? minimum 50 max 100? ", 0
    msg3 db "............", 0
    msg4 db ". 1 - Name  .", 0
    msg5 db ". 2 - Array .", 0
    msg6 db "First number of range (1-100): ", 0
    msg7 db "Second number of range (1-100): ", 0

segment .bss
    menu      resd 1           ; menu choice
    vezes     resd 1           ; number of repetitions
    range1    resd 1           ; start of range (1–100)
    range2    resd 1           ; end of range (1–100)
    username  resb 256         ; buffer for the user’s name
    array100  resb 100         ; bytes storing values 1..100
```

### Main menu loop

```assembler
segment .text
    global asm_main

asm_main:
    enter 0, 0
    pusha

.menu:
    ; Print simple text menu
    mov eax, msg3
    call print_string
    call print_nl

    mov eax, msg4           ; ". 1 - Name  ."
    call print_string
    call print_nl

    mov eax, msg5           ; ". 2 - Array ."
    call print_string
    call print_nl

    mov eax, msg3
    call print_string
    call print_nl

    ; Read user choice into EAX
    call read_int
    mov [menu], eax
    call print_nl

    cmp eax, 1
    je  .name               ; option 1 → name routine
    cmp eax, 2
    je  .arrayprogram       ; option 2 → array routine
    jmp .menu               ; any other value → show menu again
```

### Option 1 – Name printer

```assembler
.name:
    ; Ask for the name
    mov eax, msg1
    call print_string

    mov eax, username       ; EAX = address of buffer
    call read_string        ; reads a word into username

.contador:
    ; Ask how many times to print the name
    mov eax, msg2
    call print_string

    call read_int           ; EAX = number entered
    mov [vezes], eax

    ; Validate: must be between 50 and 100
    cmp eax, 50
    jl  .contador
    cmp eax, 100
    jg  .contador

    mov ecx, [vezes]        ; loop counter
    jecxz .back_to_menu

.print_loop:
    mov eax, username
    call print_string
    call print_nl
    dec ecx
    jnz .print_loop

.back_to_menu:
    jmp .menu
```

### Option 2 – Array and range sum

```assembler
.arrayprogram:
    ; Fill array100 with values 1..100
    mov edi, array100       ; EDI → start of array
    mov ecx, 100            ; number of elements
    mov al, 1               ; first value

.fill:
    mov [edi], al           ; store AL at current position
    inc al                  ; next value
    inc edi                 ; next position in array
    loop .fill              ; repeat 100 times

.ask_range:
    ; Ask for start of range
    mov eax, msg6
    call print_string
    call read_int
    mov [range1], eax

    ; Ask for end of range
    mov eax, msg7
    call print_string
    call read_int
    mov [range2], eax

    ; Validate: 1 <= start <= end <= 100
    mov eax, [range1]
    cmp eax, 1
    jl  .ask_range          ; start < 1 → invalid

    mov edx, [range2]
    cmp edx, 100
    jg  .ask_range          ; end > 100 → invalid

    cmp edx, eax
    jl  .ask_range          ; end < start → invalid

    ; Compute number of elements: ecx = end - start + 1
    mov ebx, eax            ; ebx = start
    mov ecx, edx            ; ecx = end
    sub ecx, ebx
    inc ecx                 ; ecx = end - start + 1

    ; Convert to zero-based index: start - 1
    dec ebx                 ; ebx = start - 1

    ; ESI points to first element in the chosen range
    lea esi, [array100 + ebx]

    ; Sum the range into EAX
    xor eax, eax            ; EAX = 0

.sum_loop:
    movzx edx, byte [esi]   ; EDX = current array element
    add eax, edx            ; EAX += EDX
    inc esi                 ; next element
    loop .sum_loop          ; repeat ecx times

    ; Print the result
    call print_int
    call print_nl

    jmp .menu               ; back to main menu
```

---

## Summary

In this worksheet I:

- implemented a simple arithmetic routine (`task1`) using global data and `print_int`;
- wrote an interactive programme (`task2`) combining:
  - string input (`read_string`),
  - integer input (`read_int`),
  - loops and conditions,
  - an in-memory array and a range sum;
- integrated everything with a shared C driver (`driver.c`);
- created a root `Makefile` with:
  - a default `all` target,
  - separate `task1` and `task2` targets,
  - a `clean` target.

To build and run:

```text
make        # build all
./task1     # run Task 1
./task2     # run Task 2
```
