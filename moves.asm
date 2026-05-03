; ============================================================
; moves.asm
; Move generation functions
; ============================================================

INCLUDE Irvine32.inc

EXTERN board:SBYTE
EXTERN sideToMove:SDWORD
EXTERN movesFrom:DWORD
EXTERN movesTo:DWORD
EXTERN moveCount:DWORD
EXTERN msgHeader:BYTE
EXTERN msgNone:BYTE

; Prototypes
tryMove          PROTO, fromIdx:DWORD, toIdx:DWORD, side:SDWORD
slideMoves       PROTO, fromIdx:DWORD, side:SDWORD, dRow:SDWORD, dCol:SDWORD
legalMove        PROTO, fromIdx:DWORD, toIdx:DWORD, side:SDWORD
pieceType        PROTO, piece:SDWORD
printSquare      PROTO, sqIdx:DWORD

.code

; ============================================================
; tryMove
; Attempt to make a move (validate and add to list if legal)
; ============================================================
tryMove PROC USES eax ebx ecx, fromIdx:DWORD, toIdx:DWORD, side:SDWORD
    mov eax, toIdx
    cmp eax, -1
    jle done
    cmp eax, 64
    jge done

    movsx ebx, BYTE PTR board[eax]
    cmp ebx, 0
    je  legalCheck

    ; cannot capture own piece
    cmp side, 1
    je  whiteTurn
    ; black turn
    cmp ebx, 0
    jl  done
    jmp legalCheck

whiteTurn:
    cmp ebx, 0
    jg  done

legalCheck:
    invoke legalMove, fromIdx, toIdx, side
    test eax, eax
    jz  done
    invoke addMove, fromIdx, toIdx

done:
    ret
tryMove ENDP

; Defined in board.asm
EXTERN addMove:PROTO

; ============================================================
; slideMoves
; Generate sliding moves (rook, bishop, queen lines)
; ============================================================
slideMoves PROC USES eax ebx ecx edx esi edi, fromIdx:DWORD, side:SDWORD, dRow:SDWORD, dCol:SDWORD
    mov eax, fromIdx
    xor edx, edx
    mov ecx, 8
    div ecx
    mov esi, eax            ; row
    mov edi, edx            ; col

slideLoop:
    mov eax, esi
    add eax, dRow
    cmp eax, 0
    js  slideDone
    cmp eax, 8
    jge slideDone
    mov esi, eax

    mov eax, edi
    add eax, dCol
    cmp eax, 0
    js  slideDone
    cmp eax, 8
    jge slideDone
    mov edi, eax

    mov eax, esi
    imul eax, 8
    add eax, edi

    movsx ebx, BYTE PTR board[eax]
    cmp ebx, 0
    je  emptySq

    ; occupied square
    cmp side, 1
    je  whiteSlide

    ; black piece moving
    cmp ebx, 0
    jl  slideDone
    invoke tryMove, fromIdx, eax, side
    jmp slideDone

whiteSlide:
    cmp ebx, 0
    jg  slideDone
    invoke tryMove, fromIdx, eax, side
    jmp slideDone

emptySq:
    invoke tryMove, fromIdx, eax, side
    jmp slideLoop

slideDone:
    ret
slideMoves ENDP

; ============================================================
; genPawn
; Generate pawn moves
; ============================================================
genPawn PROC USES eax ebx ecx edx esi edi, sqIdx:DWORD, side:SDWORD
    LOCAL row:DWORD
    LOCAL col:DWORD

    mov eax, sqIdx
    xor edx, edx
    mov ecx, 8
    div ecx
    mov row, eax
    mov col, edx

    cmp side, 1
    je  whitePawn

blackPawn:
    ; one step forward: row + 1
    mov eax, row
    cmp eax, 7
    je  pawnDone
    inc eax
    mov ebx, eax
    imul ebx, 8
    add ebx, col
    cmp BYTE PTR board[ebx], 0
    jne blackCaps
    invoke tryMove, sqIdx, ebx, side

    ; two steps from row 1
    mov eax, row
    cmp eax, 1
    jne blackCaps
    mov eax, row
    add eax, 2
    cmp eax, 7
    jg  blackCaps
    mov ebx, eax
    imul ebx, 8
    add ebx, col
    cmp BYTE PTR board[ebx], 0
    jne blackCaps

    mov eax, row
    inc eax
    mov esi, eax
    imul esi, 8
    add esi, col
    cmp BYTE PTR board[esi], 0
    jne blackCaps

    invoke tryMove, sqIdx, ebx, side

blackCaps:
    ; capture left
    mov eax, row
    cmp eax, 7
    je  pawnDone
    inc eax
    mov esi, col
    cmp esi, 0
    je  blackCapRight
    dec esi
    mov ebx, eax
    imul ebx, 8
    add ebx, esi
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 0
    je  blackCapRight
    cmp edx, 0
    jg  blackCapDo
    jmp blackCapRight

blackCapDo:
    invoke tryMove, sqIdx, ebx, side

blackCapRight:
    mov eax, row
    cmp eax, 7
    je  pawnDone
    inc eax
    mov esi, col
    cmp esi, 7
    je  pawnDone
    inc esi
    mov ebx, eax
    imul ebx, 8
    add ebx, esi
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 0
    je  pawnDone
    cmp edx, 0
    jg  blackCapDo2
    jmp pawnDone

blackCapDo2:
    invoke tryMove, sqIdx, ebx, side
    jmp pawnDone

whitePawn:
    ; one step forward: row - 1
    mov eax, row
    cmp eax, 0
    je  pawnDone
    dec eax
    mov ebx, eax
    imul ebx, 8
    add ebx, col
    cmp BYTE PTR board[ebx], 0
    jne whiteCaps
    invoke tryMove, sqIdx, ebx, side

    ; two steps from row 6
    mov eax, row
    cmp eax, 6
    jne whiteCaps
    mov eax, row
    sub eax, 2
    cmp eax, 0
    jl  whiteCaps
    mov ebx, eax
    imul ebx, 8
    add ebx, col
    cmp BYTE PTR board[ebx], 0
    jne whiteCaps

    mov eax, row
    dec eax
    mov esi, eax
    imul esi, 8
    add esi, col
    cmp BYTE PTR board[esi], 0
    jne whiteCaps

    invoke tryMove, sqIdx, ebx, side

whiteCaps:
    ; capture left
    mov eax, row
    cmp eax, 0
    je  pawnDone
    dec eax
    mov esi, col
    cmp esi, 0
    je  whiteCapRight
    dec esi
    mov ebx, eax
    imul ebx, 8
    add ebx, esi
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 0
    je  whiteCapRight
    cmp edx, 0
    jl  whiteCapDo
    jmp whiteCapRight

whiteCapDo:
    invoke tryMove, sqIdx, ebx, side

whiteCapRight:
    mov eax, row
    cmp eax, 0
    je  pawnDone
    dec eax
    mov esi, col
    cmp esi, 7
    je  pawnDone
    inc esi
    mov ebx, eax
    imul ebx, 8
    add ebx, esi
    movsx edx, BYTE PTR board[ebx]
    cmp edx, 0
    je  pawnDone
    cmp edx, 0
    jl  whiteCapDo2
    jmp pawnDone

whiteCapDo2:
    invoke tryMove, sqIdx, ebx, side

pawnDone:
    ret
genPawn ENDP

; ============================================================
; genKnight
; Generate knight moves
; ============================================================
genKnight PROC USES eax ebx ecx edx esi edi, sqIdx:DWORD, side:SDWORD
    mov eax, sqIdx
    xor edx, edx
    mov ecx, 8
    div ecx
    mov ebx, eax
    mov ecx, edx

    ; 1: -2,-1
    mov eax, ebx
    sub eax, 2
    cmp eax, 0
    jl  nk2
    mov edx, ecx
    sub edx, 1
    cmp edx, 0
    jl  nk2
    mov esi, eax
    imul esi, 8
    add esi, edx
    invoke tryMove, sqIdx, esi, side
nk2:
    ; 2: -2,+1
    mov eax, ebx
    sub eax, 2
    cmp eax, 0
    jl  nk3
    mov edx, ecx
    add edx, 1
    cmp edx, 7
    jg  nk3
    mov esi, eax
    imul esi, 8
    add esi, edx
    invoke tryMove, sqIdx, esi, side
nk3:
    ; 3: -1,-2
    mov eax, ebx
    sub eax, 1
    cmp eax, 0
    jl  nk4
    mov edx, ecx
    sub edx, 2
    cmp edx, 0
    jl  nk4
    mov esi, eax
    imul esi, 8
    add esi, edx
    invoke tryMove, sqIdx, esi, side
nk4:
    ; 4: -1,+2
    mov eax, ebx
    sub eax, 1
    cmp eax, 0
    jl  nk5
    mov edx, ecx
    add edx, 2
    cmp edx, 7
    jg  nk5
    mov esi, eax
    imul esi, 8
    add esi, edx
    invoke tryMove, sqIdx, esi, side
nk5:
    ; 5: +1,-2
    mov eax, ebx
    add eax, 1
    cmp eax, 7
    jg  nk6
    mov edx, ecx
    sub edx, 2
    cmp edx, 0
    jl  nk6
    mov esi, eax
    imul esi, 8
    add esi, edx
    invoke tryMove, sqIdx, esi, side
nk6:
    ; 6: +1,+2
    mov eax, ebx
    add eax, 1
    cmp eax, 7
    jg  nk7
    mov edx, ecx
    add edx, 2
    cmp edx, 7
    jg  nk7
    mov esi, eax
    imul esi, 8
    add esi, edx
    invoke tryMove, sqIdx, esi, side
nk7:
    ; 7: +2,-1
    mov eax, ebx
    add eax, 2
    cmp eax, 7
    jg  nk8
    mov edx, ecx
    sub edx, 1
    cmp edx, 0
    jl  nk8
    mov esi, eax
    imul esi, 8
    add esi, edx
    invoke tryMove, sqIdx, esi, side
nk8:
    ; 8: +2,+1
    mov eax, ebx
    add eax, 2
    cmp eax, 7
    jg  done
    mov edx, ecx
    add edx, 1
    cmp edx, 7
    jg  done
    mov esi, eax
    imul esi, 8
    add esi, edx
    invoke tryMove, sqIdx, esi, side

done:
    ret
genKnight ENDP

; ============================================================
; genBishop
; Generate bishop moves
; ============================================================
genBishop PROC USES eax, sqIdx:DWORD, side:SDWORD
    invoke slideMoves, sqIdx, side, -1, -1
    invoke slideMoves, sqIdx, side, -1,  1
    invoke slideMoves, sqIdx, side,  1, -1
    invoke slideMoves, sqIdx, side,  1,  1
    ret
genBishop ENDP

; ============================================================
; genRook
; Generate rook moves
; ============================================================
genRook PROC USES eax, sqIdx:DWORD, side:SDWORD
    invoke slideMoves, sqIdx, side, -1,  0
    invoke slideMoves, sqIdx, side,  1,  0
    invoke slideMoves, sqIdx, side,  0, -1
    invoke slideMoves, sqIdx, side,  0,  1
    ret
genRook ENDP

; ============================================================
; genQueen
; Generate queen moves (rook + bishop)
; ============================================================
genQueen PROC USES eax, sqIdx:DWORD, side:SDWORD
    invoke genRook, sqIdx, side
    invoke genBishop, sqIdx, side
    ret
genQueen ENDP

; ============================================================
; genKing
; Generate king moves
; ============================================================
genKing PROC USES eax ebx ecx edx esi edi, sqIdx:DWORD, side:SDWORD
    LOCAL targetSq:DWORD

    mov eax, sqIdx
    xor edx, edx
    mov ecx, 8
    div ecx
    mov ebx, eax            ; ebx = row
    mov ecx, edx            ; ecx = col

    mov esi, -2
rowLoopK:
    inc esi
    cmp esi, 1
    jg  doneK
    mov edi, -2
colLoopK:
    inc edi
    cmp edi, 1
    jg  rowLoopK
    cmp esi, 0
    jne maybeK
    cmp edi, 0
    je  colLoopK
maybeK:
    mov eax, ebx
    add eax, esi
    cmp eax, 0
    jl  colLoopK
    cmp eax, 7
    jg  colLoopK

    mov edx, ecx
    add edx, edi
    cmp edx, 0
    jl  colLoopK
    cmp edx, 7
    jg  colLoopK

    imul eax, 8
    add eax, edx
    mov targetSq, eax
    invoke tryMove, sqIdx, targetSq, side
    jmp colLoopK

doneK:
    ret
genKing ENDP

; ============================================================
; genPiece
; Generate all legal moves for a piece at square
; ============================================================
genPiece PROC USES eax ebx, sqIdx:DWORD
    LOCAL side:SDWORD
    LOCAL kind:DWORD

    mov ebx, sqIdx
    movsx eax, BYTE PTR board[ebx]
    cmp eax, 0
    je  gpDone

    cmp eax, 0
    jg  whitePiece
    mov side, -1
    jmp kindCheck

whitePiece:
    mov side, 1

kindCheck:
    invoke pieceType, eax
    mov kind, eax

    cmp eax, 6
    je  doPawn
    cmp eax, 2
    je  doKnight
    cmp eax, 3
    je  doBishop
    cmp eax, 1
    je  doRook
    cmp eax, 4
    je  doQueen
    cmp eax, 5
    je  doKing
    jmp gpDone

doPawn:
    invoke genPawn, sqIdx, side
    jmp gpDone
doKnight:
    invoke genKnight, sqIdx, side
    jmp gpDone
doBishop:
    invoke genBishop, sqIdx, side
    jmp gpDone
doRook:
    invoke genRook, sqIdx, side
    jmp gpDone
doQueen:
    invoke genQueen, sqIdx, side
    jmp gpDone
doKing:
    invoke genKing, sqIdx, side

gpDone:
    ret
genPiece ENDP

; ============================================================
; generateAllMoves
; Generate all legal moves for current side
; ============================================================
generateAllMoves PROC USES eax ecx esi
    mov moveCount, 0
    mov esi, 0
    mov ecx, 64

scanBoard:
    movsx eax, BYTE PTR board[esi]
    cmp eax, 0
    je  nextSq

    cmp sideToMove, 1
    je  whiteTurn

    ; black to move
    cmp eax, 0
    jg  nextSq
    jmp pieceOk

whiteTurn:
    cmp eax, 0
    jl  nextSq

pieceOk:
    invoke genPiece, esi

nextSq:
    inc esi
    loop scanBoard
    ret
generateAllMoves ENDP

; ============================================================
; printMoves
; Print all legal moves
; ============================================================
printMoves PROC USES eax ecx edx esi
    mov eax, moveCount
    cmp eax, 0
    je  noMoves

    mov edx, OFFSET msgHeader
    call WriteString
    call Crlf

    xor esi, esi
printLoop:
    cmp esi, moveCount
    jae printDone

    invoke printSquare, movesFrom[esi*4]
    mov al, '-'
    call WriteChar
    invoke printSquare, movesTo[esi*4]
    mov al, ' '
    call WriteChar

    inc esi
    jmp printLoop

noMoves:
    mov edx, OFFSET msgNone
    call WriteString
    call Crlf

printDone:
    ret
printMoves ENDP

END
