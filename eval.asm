; ============================================================
; eval.asm
; Evaluation and search functions
; ============================================================

INCLUDE Irvine32.inc

EXTERN board:SBYTE
EXTERN sideToMove:SDWORD
EXTERN moveCount:DWORD
EXTERN movesFrom:DWORD
EXTERN movesTo:DWORD
EXTERN rootDepth:DWORD
EXTERN bestMoveFrom:DWORD
EXTERN bestMoveTo:DWORD
EXTERN bestScore:SDWORD
EXTERN nodeCount:DWORD
EXTERN pieceValues:SDWORD
EXTERN pstTable:DWORD
EXTERN mirrorTable:BYTE
EXTERN STATE_BYTES:EQU

; Prototypes
generateAllMoves PROTO
makeMove         PROTO, fromIdx:DWORD, toIdx:DWORD
saveState        PROTO, pBuf:PTR BYTE
restoreState     PROTO, pBuf:PTR BYTE
printSquare      PROTO, sqIdx:DWORD

.code

; ============================================================
; evalPosition
; Evaluate the position from white's perspective
; Material + positional evaluation using piece-square tables
; ============================================================
evalPosition PROC USES ebx ecx edx esi edi
    LOCAL score:SDWORD

    mov score, 0
    xor esi, esi              ; square index 0-63

evalLoop:
    cmp esi, 64
    jge evalDone

    movsx ebx, BYTE PTR board[esi]
    cmp ebx, 0
    je  nextEval

    mov ecx, ebx
    cmp ecx, 0
    jg  evalWhite

    ; --- BLACK piece ---
    neg ecx                   ; ecx = piece type (1-6)

    ; Subtract material value
    mov eax, pieceValues[ecx*4]
    sub score, eax

    ; Subtract positional bonus (mirrored index for black)
    movzx edi, BYTE PTR mirrorTable[esi]
    mov edx, pstTable[ecx*4]
    movsx eax, BYTE PTR [edx+edi]
    sub score, eax
    jmp nextEval

evalWhite:
    ; --- WHITE piece ---
    ; ecx = piece type (already positive, 1-6)

    ; Add material value
    mov eax, pieceValues[ecx*4]
    add score, eax

    ; Add positional bonus (direct index for white)
    mov edx, pstTable[ecx*4]
    movsx eax, BYTE PTR [edx+esi]
    add score, eax

nextEval:
    inc esi
    jmp evalLoop

evalDone:
    mov eax, score
    ret
evalPosition ENDP

; ============================================================
; search
; Alpha-beta minimax search
; Returns score from white's perspective
; ============================================================
search PROC USES ebx ecx edx esi edi, depth:DWORD, alpha:SDWORD, beta:SDWORD
    LOCAL savedState[STATE_BYTES]:BYTE
    LOCAL curSide:SDWORD
    LOCAL idx:DWORD
    LOCAL fromSq:DWORD
    LOCAL toSq:DWORD
    LOCAL childScore:SDWORD
    LOCAL localAlpha:SDWORD
    LOCAL localBeta:SDWORD

    inc nodeCount
    mov eax, depth
    cmp eax, 0
    je  leafEval

    mov eax, sideToMove
    mov curSide, eax

    call generateAllMoves
    mov eax, moveCount
    cmp eax, 0
    je  leafEval

    ; Copy alpha/beta to local variables
    mov eax, alpha
    mov localAlpha, eax
    mov eax, beta
    mov localBeta, eax

    mov idx, 0

    cmp curSide, 1
    je  loopWhite

    ; ============ BLACK (minimizing) ============
loopBlack:
    mov eax, idx
    cmp eax, moveCount
    jae finishBlack

    invoke saveState, ADDR savedState

    mov eax, idx
    mov ebx, movesFrom[eax*4]
    mov fromSq, ebx
    mov ebx, movesTo[eax*4]
    mov toSq, ebx

    invoke makeMove, fromSq, toSq

    mov eax, depth
    dec eax
    invoke search, eax, localAlpha, localBeta
    mov childScore, eax

    invoke restoreState, ADDR savedState

    ; Update beta if child < beta
    mov eax, childScore
    cmp eax, localBeta
    jge skipUpdateBlack
    mov localBeta, eax

    ; Track root move
    mov eax, depth
    cmp eax, rootDepth
    jne skipRootBlack
    mov eax, fromSq
    mov bestMoveFrom, eax
    mov eax, toSq
    mov bestMoveTo, eax
skipRootBlack:
skipUpdateBlack:

    ; Alpha-beta cutoff: beta <= alpha
    mov eax, localBeta
    cmp eax, localAlpha
    jle finishBlack

    inc idx
    jmp loopBlack

finishBlack:
    mov eax, localBeta
    ret

    ; ============ WHITE (maximizing) ============
loopWhite:
    mov eax, idx
    cmp eax, moveCount
    jae finishWhite

    invoke saveState, ADDR savedState

    mov eax, idx
    mov ebx, movesFrom[eax*4]
    mov fromSq, ebx
    mov ebx, movesTo[eax*4]
    mov toSq, ebx

    invoke makeMove, fromSq, toSq

    mov eax, depth
    dec eax
    invoke search, eax, localAlpha, localBeta
    mov childScore, eax

    invoke restoreState, ADDR savedState

    ; Update alpha if child > alpha
    mov eax, childScore
    cmp eax, localAlpha
    jle skipUpdateWhite
    mov localAlpha, eax

    ; Track root move
    mov eax, depth
    cmp eax, rootDepth
    jne skipRootWhite
    mov eax, fromSq
    mov bestMoveFrom, eax
    mov eax, toSq
    mov bestMoveTo, eax
skipRootWhite:
skipUpdateWhite:

    ; Alpha-beta cutoff: alpha >= beta
    mov eax, localAlpha
    cmp eax, localBeta
    jge finishWhite

    inc idx
    jmp loopWhite

finishWhite:
    mov eax, localAlpha
    ret

leafEval:
    invoke evalPosition
    ret
search ENDP

; ============================================================
; printBestMove
; Print the best move found and its score
; ============================================================
printBestMove PROC USES eax edx
    mov edx, OFFSET bestMoveFrom
    call WriteString

    mov eax, bestMoveFrom
    invoke printSquare, eax
    mov al, '-'
    call WriteChar
    mov eax, bestMoveTo
    invoke printSquare, eax
    call Crlf

    mov edx, OFFSET msgScore
    call WriteString
    mov eax, bestScore
    call WriteInt
    call Crlf
    ret
printBestMove ENDP

EXTERN msgScore:BYTE

END
