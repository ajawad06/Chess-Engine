; ============================================================
; util.asm
; Utility functions for chess operations
; ============================================================

INCLUDE Irvine32.inc

EXTERN board:SBYTE
EXTERN pieceValues:SDWORD
EXTERN pstTable:DWORD
EXTERN mirrorTable:BYTE
EXTERN sideToMove:SDWORD

; Prototypes
pieceType        PROTO, piece:SDWORD
isWhitePiece     PROTO, piece:SDWORD
isBlackPiece     PROTO, piece:SDWORD
isEnemyPiece     PROTO, piece:SDWORD, side:SDWORD
kingSquare       PROTO, side:SDWORD
isAttacked       PROTO, targetSq:DWORD, bySide:SDWORD
printSquare      PROTO, sqIdx:DWORD

.code

; ============================================================
; pieceType
; Return the type of piece (returns absolute value of the piece)
; ============================================================
pieceType PROC piece:SDWORD
    mov eax, piece
    test eax, eax
    jge done
    neg eax
done:
    ret
pieceType ENDP

; ============================================================
; isWhitePiece
; Check if a piece is white (returns 1 if white, 0 otherwise)
; ============================================================
isWhitePiece PROC piece:SDWORD
    mov eax, piece
    cmp eax, 0
    jg  yes
    xor eax, eax
    ret
yes:
    mov eax, 1
    ret
isWhitePiece ENDP

; ============================================================
; isBlackPiece
; Check if a piece is black (returns 1 if black, 0 otherwise)
; ============================================================
isBlackPiece PROC piece:SDWORD
    mov eax, piece
    cmp eax, 0
    jl  yes
    xor eax, eax
    ret
yes:
    mov eax, 1
    ret
isBlackPiece ENDP

; ============================================================
; isEnemyPiece
; Check if a piece belongs to the enemy (returns 1 if enemy, 0 otherwise)
; ============================================================
isEnemyPiece PROC piece:SDWORD, side:SDWORD
    mov eax, piece
    cmp eax, 0
    je  no

    cmp side, 1
    je  whiteSideCheck

    ; side = black
    cmp eax, 0
    jg  yes
    jmp no

whiteSideCheck:
    cmp eax, 0
    jl  yes
    jmp no

yes:
    mov eax, 1
    ret
no:
    xor eax, eax
    ret
isEnemyPiece ENDP

; ============================================================
; printSquare
; Prints algebraic square like e2
; ============================================================
printSquare PROC USES ebx ecx edx, sqIdx:DWORD
    mov eax, sqIdx
    xor edx, edx
    mov ecx, 8
    div ecx                 ; eax=row, edx=col

    mov ebx, edx            ; col
    mov ecx, eax            ; row

    mov al, 'a'
    add al, bl
    call WriteChar

    mov eax, 8
    sub eax, ecx
    call WriteDec
    ret
printSquare ENDP

; ============================================================
; kingSquare
; Find the index of a side's king
; side = 1 for white king (+5), side = -1 for black king (-5)
; Returns: king index in eax, or -1 if not found
; ============================================================
kingSquare PROC USES ecx esi, side:SDWORD
    mov esi, OFFSET board
    mov ecx, 64

ksLoop:
    movsx eax, BYTE PTR [esi]
    cmp side, 1
    je  findWhite
    cmp eax, -5
    je  found
    jmp nextSq

findWhite:
    cmp eax, 5
    je  found

nextSq:
    inc esi
    loop ksLoop
    mov eax, -1
    ret

found:
    sub esi, OFFSET board
    mov eax, esi
    ret
kingSquare ENDP

; ============================================================
; isAttacked
; Check if a square is attacked by a side
; targetSq = square index (0-63)
; bySide = 1 means attacked by white, -1 means attacked by black
; Returns: 1 in eax if attacked, 0 otherwise
; ============================================================
isAttacked PROC USES ebx ecx edx esi edi, targetSq:DWORD, bySide:SDWORD
    LOCAL row:DWORD
    LOCAL col:DWORD

    mov eax, targetSq
    xor edx, edx
    mov ecx, 8
    div ecx
    mov row, eax
    mov col, edx

    ; -------- Pawn attacks --------
    cmp bySide, 1
    je  whitePawnAttack

blackPawnAttack:
    mov eax, row
    cmp eax, 0
    je  knightCheck
    dec eax
    mov esi, eax

    ; left diagonal
    mov eax, col
    cmp eax, 0
    je  blackPawnRight
    dec eax
    mov ebx, esi
    imul ebx, 8
    add ebx, eax
    movsx edx, BYTE PTR board[ebx]
    cmp edx, -6
    je  attackedYes

blackPawnRight:
    mov eax, col
    cmp eax, 7
    je  knightCheck
    inc eax
    mov ebx, esi
    imul ebx, 8
    add ebx, eax
    movsx edx, BYTE PTR board[ebx]
    cmp edx, -6
    je  attackedYes
    jmp knightCheck

whitePawnAttack:
    mov eax, row
    cmp eax, 7
    je  knightCheck
    inc eax
    mov esi, eax

    ; left diagonal
    mov eax, col
    cmp eax, 0
    je  whitePawnRight
    dec eax
    mov ebx, esi
    imul ebx, 8
    add ebx, eax
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 6
    je  attackedYes

whitePawnRight:
    mov eax, col
    cmp eax, 7
    je  knightCheck
    inc eax
    mov ebx, esi
    imul ebx, 8
    add ebx, eax
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 6
    je  attackedYes

    ; -------- Knight attacks --------
knightCheck:
    ; Check 8 knight positions
    
    ; 1: -2,-1
    mov eax, row
    sub eax, 2
    cmp eax, 0
    jl  k2
    mov ebx, col
    sub ebx, 1
    cmp ebx, 0
    jl  k2
    imul eax, 8
    add eax, ebx
    movsx edx, BYTE PTR board[eax]
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle k2
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 2
    je  attackedYes

k2:
    ; 2: -2,+1
    mov eax, row
    sub eax, 2
    cmp eax, 0
    jl  k3
    mov ebx, col
    add ebx, 1
    cmp ebx, 7
    jg  k3
    imul eax, 8
    add eax, ebx
    movsx edx, BYTE PTR board[eax]
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle k3
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 2
    je  attackedYes

k3:
    ; 3: -1,-2
    mov eax, row
    sub eax, 1
    cmp eax, 0
    jl  k4
    mov ebx, col
    sub ebx, 2
    cmp ebx, 0
    jl  k4
    imul eax, 8
    add eax, ebx
    movsx edx, BYTE PTR board[eax]
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle k4
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 2
    je  attackedYes

k4:
    ; 4: -1,+2
    mov eax, row
    sub eax, 1
    cmp eax, 0
    jl  k5
    mov ebx, col
    add ebx, 2
    cmp ebx, 7
    jg  k5
    imul eax, 8
    add eax, ebx
    movsx edx, BYTE PTR board[eax]
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle k5
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 2
    je  attackedYes

k5:
    ; 5: +1,-2
    mov eax, row
    add eax, 1
    cmp eax, 7
    jg  k6
    mov ebx, col
    sub ebx, 2
    cmp ebx, 0
    jl  k6
    imul eax, 8
    add eax, ebx
    movsx edx, BYTE PTR board[eax]
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle k6
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 2
    je  attackedYes

k6:
    ; 6: +1,+2
    mov eax, row
    add eax, 1
    cmp eax, 7
    jg  k7
    mov ebx, col
    add ebx, 2
    cmp ebx, 7
    jg  k7
    imul eax, 8
    add eax, ebx
    movsx edx, BYTE PTR board[eax]
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle k7
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 2
    je  attackedYes

k7:
    ; 7: +2,-1
    mov eax, row
    add eax, 2
    cmp eax, 7
    jg  k8
    mov ebx, col
    sub ebx, 1
    cmp ebx, 0
    jl  k8
    imul eax, 8
    add eax, ebx
    movsx edx, BYTE PTR board[eax]
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle k8
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 2
    je  attackedYes

k8:
    ; 8: +2,+1
    mov eax, row
    add eax, 2
    cmp eax, 7
    jg  slidingCheck
    mov ebx, col
    add ebx, 1
    cmp ebx, 7
    jg  slidingCheck
    imul eax, 8
    add eax, ebx
    movsx edx, BYTE PTR board[eax]
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle slidingCheck
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 2
    je  attackedYes

    ; -------- Rook / Queen lines --------
slidingCheck:
    ; up
    mov eax, row
upLoop:
    cmp eax, 0
    je  downCheck
    dec eax
    mov ebx, eax
    imul ebx, 8
    add ebx, col
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 0
    je  upLoop
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle downCheck
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 1
    je  attackedYes
    cmp eax, 4
    je  attackedYes

downCheck:
    ; down
    mov eax, row
downLoop:
    cmp eax, 7
    je  leftCheck
    inc eax
    mov ebx, eax
    imul ebx, 8
    add ebx, col
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 0
    je  downLoop
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle leftCheck
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 1
    je  attackedYes
    cmp eax, 4
    je  attackedYes

leftCheck:
    ; left
    mov eax, col
leftLoop:
    cmp eax, 0
    je  rightCheck
    dec eax
    mov ebx, row
    imul ebx, 8
    add ebx, eax
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 0
    je  leftLoop
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle rightCheck
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 1
    je  attackedYes
    cmp eax, 4
    je  attackedYes

rightCheck:
    ; right
    mov eax, col
rightLoop:
    cmp eax, 7
    je  bishopCheck
    inc eax
    mov ebx, row
    imul ebx, 8
    add ebx, eax
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 0
    je  rightLoop
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle bishopCheck
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 1
    je  attackedYes
    cmp eax, 4
    je  attackedYes

    ; -------- Bishop / Queen lines --------
bishopCheck:
    ; up-left
    mov eax, row
    mov ebx, col
diag1:
    cmp eax, 0
    je  diag2
    cmp ebx, 0
    je  diag2
    dec eax
    dec ebx
    mov ecx, eax
    imul ecx, 8
    add ecx, ebx
    movsx edx, BYTE PTR board[ecx]
    cmp edx, 0
    je  diag1
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle diag2
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 3
    je  attackedYes
    cmp eax, 4
    je  attackedYes

diag2:
    ; up-right
    mov eax, row
    mov ebx, col
diag2Loop:
    cmp eax, 0
    je  diag3
    cmp ebx, 7
    je  diag3
    dec eax
    inc ebx
    mov ecx, eax
    imul ecx, 8
    add ecx, ebx
    movsx edx, BYTE PTR board[ecx]
    cmp edx, 0
    je  diag2Loop
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle diag3
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 3
    je  attackedYes
    cmp eax, 4
    je  attackedYes

diag3:
    ; down-left
    mov eax, row
    mov ebx, col
diag3Loop:
    cmp eax, 7
    je  diag4
    cmp ebx, 0
    je  diag4
    inc eax
    dec ebx
    mov ecx, eax
    imul ecx, 8
    add ecx, ebx
    movsx edx, BYTE PTR board[ecx]
    cmp edx, 0
    je  diag3Loop
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle diag4
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 3
    je  attackedYes
    cmp eax, 4
    je  attackedYes

diag4:
    ; down-right
    mov eax, row
    mov ebx, col
diag4Loop:
    cmp eax, 7
    je  kingCheck
    cmp ebx, 7
    je  kingCheck
    inc eax
    inc ebx
    mov ecx, eax
    imul ecx, 8
    add ecx, ebx
    movsx edx, BYTE PTR board[ecx]
    cmp edx, 0
    je  diag4Loop
    mov eax, edx
    imul eax, bySide
    test eax, eax
    jle kingCheck
    mov eax, edx
    invoke pieceType, eax
    cmp eax, 3
    je  attackedYes
    cmp eax, 4
    je  attackedYes

    ; -------- King adjacency --------
kingCheck:
    mov eax, row
    mov ebx, col

    ; (-1,-1)
    cmp eax, 0
    je  kAdj2
    cmp ebx, 0
    je  kAdj2
    mov ecx, eax
    dec ecx
    mov edx, ebx
    dec edx
    imul ecx, 8
    add ecx, edx
    movsx esi, BYTE PTR board[ecx]
    mov eax, esi
    imul eax, bySide
    test eax, eax
    jle kAdj2
    mov eax, esi
    invoke pieceType, eax
    cmp eax, 5
    je  attackedYes

kAdj2:
    ; (-1,0)
    mov eax, row
    cmp eax, 0
    je  kAdj3
    mov ecx, eax
    dec ecx
    imul ecx, 8
    add ecx, col
    movsx esi, BYTE PTR board[ecx]
    mov eax, esi
    imul eax, bySide
    test eax, eax
    jle kAdj3
    mov eax, esi
    invoke pieceType, eax
    cmp eax, 5
    je  attackedYes

kAdj3:
    ; (-1,+1)
    mov eax, row
    cmp eax, 0
    je  kAdj4
    mov ebx, col
    cmp ebx, 7
    je  kAdj4
    mov ecx, eax
    dec ecx
    mov edx, ebx
    inc edx
    imul ecx, 8
    add ecx, edx
    movsx esi, BYTE PTR board[ecx]
    mov eax, esi
    imul eax, bySide
    test eax, eax
    jle kAdj4
    mov eax, esi
    invoke pieceType, eax
    cmp eax, 5
    je  attackedYes

kAdj4:
    ; (0,-1)
    mov eax, col
    cmp eax, 0
    je  kAdj5
    mov ecx, row
    mov edx, eax
    dec edx
    imul ecx, 8
    add ecx, edx
    movsx esi, BYTE PTR board[ecx]
    mov eax, esi
    imul eax, bySide
    test eax, eax
    jle kAdj5
    mov eax, esi
    invoke pieceType, eax
    cmp eax, 5
    je  attackedYes

kAdj5:
    ; (0,+1)
    mov eax, col
    cmp eax, 7
    je  kAdj6
    mov ecx, row
    mov edx, eax
    inc edx
    imul ecx, 8
    add ecx, edx
    movsx esi, BYTE PTR board[ecx]
    mov eax, esi
    imul eax, bySide
    test eax, eax
    jle kAdj6
    mov eax, esi
    invoke pieceType, eax
    cmp eax, 5
    je  attackedYes

kAdj6:
    ; (+1,-1)
    mov eax, row
    cmp eax, 7
    je  kAdj7
    mov ebx, col
    cmp ebx, 0
    je  kAdj7
    mov ecx, eax
    inc ecx
    mov edx, ebx
    dec edx
    imul ecx, 8
    add ecx, edx
    movsx esi, BYTE PTR board[ecx]
    mov eax, esi
    imul eax, bySide
    test eax, eax
    jle kAdj7
    mov eax, esi
    invoke pieceType, eax
    cmp eax, 5
    je  attackedYes

kAdj7:
    ; (+1,0)
    mov eax, row
    cmp eax, 7
    je  kAdj8
    mov ecx, eax
    inc ecx
    imul ecx, 8
    add ecx, col
    movsx esi, BYTE PTR board[ecx]
    mov eax, esi
    imul eax, bySide
    test eax, eax
    jle kAdj8
    mov eax, esi
    invoke pieceType, eax
    cmp eax, 5
    je  attackedYes

kAdj8:
    ; (+1,+1)
    mov eax, row
    cmp eax, 7
    je  notAttacked
    mov ebx, col
    cmp ebx, 7
    je  notAttacked
    mov ecx, eax
    inc ecx
    mov edx, ebx
    inc edx
    imul ecx, 8
    add ecx, edx
    movsx esi, BYTE PTR board[ecx]
    mov eax, esi
    imul eax, bySide
    test eax, eax
    jle notAttacked
    mov eax, esi
    invoke pieceType, eax
    cmp eax, 5
    je  attackedYes

notAttacked:
    xor eax, eax
    ret

attackedYes:
    mov eax, 1
    ret
isAttacked ENDP

END
