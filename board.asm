; ============================================================
; board.asm
; Board management functions
; ============================================================

INCLUDE Irvine32.inc

EXTERN board:SBYTE
EXTERN sideToMove:SDWORD
EXTERN movesFrom:DWORD
EXTERN movesTo:DWORD
EXTERN moveCount:DWORD
EXTERN maxMoves:EQU
EXTERN STATE_BYTES:EQU

; Prototypes
legalMove        PROTO, fromIdx:DWORD, toIdx:DWORD, side:SDWORD
addMove          PROTO, fromIdx:DWORD, toIdx:DWORD
pieceType        PROTO, piece:SDWORD
kingSquare       PROTO, side:SDWORD
isAttacked       PROTO, targetSq:DWORD, bySide:SDWORD

.code

; ============================================================
; initBoard
; Initialize the board with standard chess starting position
; ============================================================
initBoard PROC USES eax ecx edi
    mov edi, OFFSET board
    mov ecx, 64
    xor eax, eax
    cld
    rep stosb

    ; black back rank
    mov BYTE PTR board[0], -1
    mov BYTE PTR board[1], -2
    mov BYTE PTR board[2], -3
    mov BYTE PTR board[3], -4
    mov BYTE PTR board[4], -5
    mov BYTE PTR board[5], -3
    mov BYTE PTR board[6], -2
    mov BYTE PTR board[7], -1

    ; black pawns
    mov BYTE PTR board[8],  -6
    mov BYTE PTR board[9],  -6
    mov BYTE PTR board[10], -6
    mov BYTE PTR board[11], -6
    mov BYTE PTR board[12], -6
    mov BYTE PTR board[13], -6
    mov BYTE PTR board[14], -6
    mov BYTE PTR board[15], -6

    ; white pawns
    mov BYTE PTR board[48], 6
    mov BYTE PTR board[49], 6
    mov BYTE PTR board[50], 6
    mov BYTE PTR board[51], 6
    mov BYTE PTR board[52], 6
    mov BYTE PTR board[53], 6
    mov BYTE PTR board[54], 6
    mov BYTE PTR board[55], 6

    ; white back rank
    mov BYTE PTR board[56], 1
    mov BYTE PTR board[57], 2
    mov BYTE PTR board[58], 3
    mov BYTE PTR board[59], 4
    mov BYTE PTR board[60], 5
    mov BYTE PTR board[61], 3
    mov BYTE PTR board[62], 2
    mov BYTE PTR board[63], 1

    mov sideToMove, 1
    ret
initBoard ENDP

; ============================================================
; legalMove
; Make move temporarily and check if own king is left in check
; Returns 1 if legal, 0 if illegal
; ============================================================
legalMove PROC USES ebx ecx edx esi edi, fromIdx:DWORD, toIdx:DWORD, side:SDWORD
    LOCAL srcPiece:SBYTE
    LOCAL dstPiece:SBYTE
    LOCAL ksq:DWORD

    mov esi, fromIdx
    mov edi, toIdx

    mov al, board[esi]
    mov srcPiece, al
    mov al, board[edi]
    mov dstPiece, al

    ; make move
    mov al, srcPiece
    mov board[edi], al
    mov BYTE PTR board[esi], 0

    movsx eax, srcPiece
    invoke pieceType, eax
    cmp eax, 5
    jne findKing
    mov eax, edi
    mov ksq, eax
    jmp safety

findKing:
    invoke kingSquare, side
    mov ksq, eax

safety:
    cmp ksq, -1
    je  badMove

    mov eax, side
    neg eax
    invoke isAttacked, ksq, eax
    test eax, eax
    jnz badMove

    mov eax, 1
    jmp restore

badMove:
    xor eax, eax

restore:
    mov bl, srcPiece
    mov board[esi], bl
    mov bl, dstPiece
    mov board[edi], bl
    ret
legalMove ENDP

; ============================================================
; addMove
; Add a move to the moves list
; ============================================================
addMove PROC USES eax edx, fromIdx:DWORD, toIdx:DWORD
    mov eax, moveCount
    cmp eax, maxMoves
    jae done
    mov edx, fromIdx
    mov movesFrom[eax*4], edx
    mov edx, toIdx
    mov movesTo[eax*4], edx
    inc moveCount
done:
    ret
addMove ENDP

; ============================================================
; saveState
; Save current board state to buffer
; ============================================================
saveState PROC USES eax ecx esi edi, pBuf:PTR BYTE
    mov edi, pBuf
    cld

    mov esi, OFFSET board
    mov ecx, 64
    rep movsb

    mov esi, OFFSET movesFrom
    mov ecx, 256
    rep movsd

    mov esi, OFFSET movesTo
    mov ecx, 256
    rep movsd

    mov eax, moveCount
    stosd

    mov eax, sideToMove
    stosd
    ret
saveState ENDP

; ============================================================
; restoreState
; Restore board state from buffer
; ============================================================
restoreState PROC USES eax ecx esi edi, pBuf:PTR BYTE
    mov esi, pBuf
    cld

    mov edi, OFFSET board
    mov ecx, 64
    rep movsb

    mov edi, OFFSET movesFrom
    mov ecx, 256
    rep movsd

    mov edi, OFFSET movesTo
    mov ecx, 256
    rep movsd

    lodsd
    mov moveCount, eax

    lodsd
    mov sideToMove, eax
    ret
restoreState ENDP

; ============================================================
; makeMove
; Make a move permanently (used in search)
; ============================================================
makeMove PROC USES eax ebx, fromIdx:DWORD, toIdx:DWORD
    mov eax, fromIdx
    mov bl, board[eax]

    mov eax, toIdx
    mov board[eax], bl

    mov eax, fromIdx
    mov BYTE PTR board[eax], 0

    mov eax, sideToMove
    neg eax
    mov sideToMove, eax
    ret
makeMove ENDP

END
