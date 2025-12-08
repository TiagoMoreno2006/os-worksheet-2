%include "asm_io.inc"

segment .data
    ; Mensagens que vamos mostrar ao utilizador
    msg1 db "what is your name = ", 0
    msg2 db "how many times would you like to print your name ? minimum 50 max 100? ", 0
    msg3 db "............", 0
    msg4 db ". 1 - Name  .", 0
    msg5 db ". 2 - Array .", 0
    msg6 db "First number of range (1-100): ", 0
    msg7 db "Second number of range (1-100): ", 0

segment .bss
    ; Variáveis "tipo int" (4 bytes → resd 1)
    menu      resd 1           ; opção escolhida no menu
    vezes     resd 1           ; nº de vezes que o nome vai ser impresso
    range1    resd 1           ; início do intervalo (1..100)
    range2    resd 1           ; fim do intervalo (1..100)

    ; Buffers em bytes
    username  resb 256         ; espaço para o nome (até 255 chars + 0 terminal)
    array100  resb 100         ; array de 100 bytes → vamos pôr valores 1..100

segment .text
    global asm_main

asm_main:
    enter 0, 0     ; cria stack frame básica (sem variáveis locais)
    pusha          ; guarda todos os registos (vamos mexer em muitos)

; ==========================
;     CICLO PRINCIPAL
;     (MENU INFINITO)
; ==========================
.menu:
    ; imprimir "caixa" do menu
    mov eax, msg3
    call print_string
    call print_nl

    mov eax, msg4           ; opção 1 - Name
    call print_string
    call print_nl

    mov eax, msg5           ; opção 2 - Array
    call print_string
    call print_nl

    mov eax, msg3
    call print_string
    call print_nl

    ; ler opção do utilizador
    call read_int           ; devolve em EAX
    mov [menu], eax         ; guardar na variável menu (não é estritamente necessário, mas não faz mal)
    call print_nl

    ; decidir para onde vamos
    cmp eax, 1
    je  .name               ; se for 1 → rotina do nome
    cmp eax, 2
    je  .arrayprogram       ; se for 2 → rotina do array
    jmp .menu               ; qualquer outro valor → volta a mostrar o menu

; ==========================
;   OPÇÃO 1: NOME
;   Lê o nome e imprime N vezes (50–100)
; ==========================
.name:
    ; perguntar o nome
    mov eax, msg1
    call print_string

    ; EAX = endereço do buffer username
    mov eax, username
    ; read_string usa o endereço em EAX e faz scanf("%s", username)
    call read_string

.contador:
    ; perguntar nº de vezes
    mov eax, msg2
    call print_string

    call read_int           ; EAX = nº de vezes pedido
    mov [vezes], eax        ; guardar na variável 'vezes'

    ; validar: tem de estar entre 50 e 100
    cmp eax, 50
    jl  .contador           ; se < 50, volta a perguntar
    cmp eax, 100
    jg  .contador           ; se > 100, volta a perguntar

    ; se chegámos aqui, temos um valor válido em [vezes]

    mov ecx, [vezes]        ; ECX vai controlar o número de repetições
    jecxz .back_to_menu     ; se por algum motivo for 0 (não devia), salta

.print_loop:
    mov eax, username       ; EAX = endereço da string com o nome
    call print_string       ; imprime o nome
    call print_nl           ; nova linha

    dec ecx                 ; menos uma repetição
    jnz .print_loop         ; enquanto ECX != 0, continua o loop

.back_to_menu:
    jmp .menu               ; quando terminar, volta ao menu principal

; ==========================
;   OPÇÃO 2: ARRAY
;   Preenche array 1..100 e soma um intervalo pedido pelo utilizador
; ==========================
.arrayprogram:
    ; Preencher array100 com valores 1, 2, ..., 100
    mov edi, array100       ; EDI aponta para o início do array
    mov ecx, 100            ; vamos escrever 100 elementos
    mov al, 1               ; primeiro valor a colocar

.fill:
    mov [edi], al           ; escreve AL no array
    inc al                  ; próximo valor (2, 3, 4, ...)
    inc edi                 ; avança para a posição seguinte no array
    loop .fill              ; ECX -= 1, se ECX != 0 → volta a .fill

.ask_range:
    ; pedir primeiro número (início do intervalo)
    mov eax, msg6
    call print_string
    call read_int           ; EAX = início
    mov [range1], eax

    ; pedir segundo número (fim do intervalo)
    mov eax, msg7
    call print_string
    call read_int           ; EAX = fim
    mov [range2], eax

    ; ==========================
    ;   VALIDAÇÃO DO INTERVALO
    ;   1 <= range1 <= range2 <= 100
    ; ==========================
    mov eax, [range1]       ; eax = início
    cmp eax, 1
    jl  .ask_range          ; se início < 1 → intervalo inválido, perguntar de novo

    mov edx, [range2]       ; edx = fim
    cmp edx, 100
    jg  .ask_range          ; se fim > 100 → inválido, perguntar de novo

    cmp edx, eax            ; comparar fim com início
    jl  .ask_range          ; se fim < início → inválido, perguntar de novo

    ; Se chegámos aqui:
    ;   start = [range1] (em eax)
    ;   end   = [range2] (em edx)
    ;
    ; Vamos calcular:
    ;   nº de elementos = end - start + 1  (guardado em ECX)
    ;   endereço do 1º elemento do intervalo no array (guardado em ESI)

    mov ebx, eax            ; EBX = start
    mov ecx, edx            ; ECX = end
    sub ecx, ebx            ; ECX = end - start
    inc ecx                 ; ECX = end - start + 1  → nº de elementos a somar

    ; Para chegar ao índice zero-based:
    ;   se start = 1 → queremos o elemento 0 → start - 1
    ;   se start = 5 → queremos o elemento 4 → start - 1
    dec ebx                 ; EBX = start - 1  (índice zero-based)

    ; ESI aponta para o primeiro elemento do intervalo dentro de array100
    lea esi, [array100 + ebx]

    ; limpar acumulador da soma
    xor eax, eax            ; EAX = 0 (vai guardar a soma)

.sum_loop:
    ; carregar o valor atual como inteiro (zero-extend)
    movzx edx, byte [esi]   ; EDX = valor do array (0..255)
    add eax, edx            ; soma += valor

    inc esi                 ; avançar para o próximo elemento do array
    loop .sum_loop          ; ECX -= 1; enquanto ECX != 0 continua

    ; No fim do loop, EAX contém a soma do intervalo escolhido
    call print_int          ; imprime a soma
    call print_nl

    ; Volta ao menu principal
    jmp .menu

; ==========================
;   SAÍDA LIMPA (se um dia
;   quiseres ter opção para
;   terminar o programa)
; ==========================
.exit:
    popa          ; repõe todos os registos
    mov eax, 0    ; valor de retorno (se for usado)
    leave         ; desfaz stack frame
    ret           ; volta ao C (main → asm_main)
