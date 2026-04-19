INCLUDE Irvine32.inc

; ------------------------------------------------------------
; Board representation
;   0  = empty
;   >0 = white piece
;   <0 = black piece
;
;   abs(piece):
;     1 = rook
;     2 = knight
;     3 = bishop
;     4 = queen
;     5 = king
;     6 = pawn
; ------------------------------------------------------------

.data
    board       SBYTE 64 DUP(0)
    sideToMove  SDWORD 1              ; 1 = white, -1 = black

    maxMoves    EQU 256
    movesFrom   DWORD maxMoves DUP(0)
    movesTo     DWORD maxMoves DUP(0)
    moveCount   DWORD 0

    rootDepth   DWORD 6
    bestMoveFrom DWORD 0
    bestMoveTo   DWORD 0
    bestScore    SDWORD 0

    msgBest     BYTE "Best move: ",0
    msgScore    BYTE "Score: ",0
    msgHeader   BYTE "Legal moves:",0
    msgNone     BYTE "No legal moves.",0
    nodeCount DWORD 0

    ; Game state variables
    playerSide  SDWORD 1          ; 1 = white, -1 = black
    inputBuffer BYTE 10 DUP(0)    ; for move input like "e2e4"
    validMove   SDWORD 0
    gameOver    SDWORD 0

    ; UI Messages
    titleMsg    BYTE "=== CHESS ENGINE ===",0
    sidePrompt  BYTE "Play as White (1) or Black (2)? ",0
    invalidSide BYTE "Invalid choice. Try again.",0
    movePrompt  BYTE "Enter move (e.g. e2e4): ",0
    invalidMove BYTE "Illegal move. Try again.",0
    engineMsg   BYTE "Engine is thinking...",0
    whiteWins   BYTE "White wins!",0
    blackWins   BYTE "Black wins!",0
    checkMate   BYTE "Checkmate!",0
    staleMate   BYTE "Stalemate!",0
    playerMove  BYTE "Your move: ",0
    engineMove  BYTE "Engine move: ",0
STATE_BYTES EQU (64 + (maxMoves*4) + (maxMoves*4) + 4 + 4)

    ; Piece values indexed by piece type (0-6)
    ; 0=empty, 1=rook, 2=knight, 3=bishop, 4=queen, 5=king, 6=pawn
    pieceValues SDWORD 0, 500, 320, 330, 900, 20000, 100

    ; Pointer table to piece-square tables, indexed by piece type
    pstTable DWORD 0
             DWORD pstRook
             DWORD pstKnight
             DWORD pstBishop
             DWORD pstQueen
             DWORD pstKing
             DWORD pstPawn

    ; Mirror table for black pieces (flip rank)
    mirrorTable BYTE 56,57,58,59,60,61,62,63
                BYTE 48,49,50,51,52,53,54,55
                BYTE 40,41,42,43,44,45,46,47
                BYTE 32,33,34,35,36,37,38,39
                BYTE 24,25,26,27,28,29,30,31
                BYTE 16,17,18,19,20,21,22,23
                BYTE  8, 9,10,11,12,13,14,15
                BYTE  0, 1, 2, 3, 4, 5, 6, 7

    ; Pawn piece-square table (type 6)
    pstPawn SBYTE  0,  0,  0,  0,  0,  0,  0,  0
            SBYTE 50, 50, 50, 50, 50, 50, 50, 50
            SBYTE 10, 10, 20, 30, 30, 20, 10, 10
            SBYTE  5,  5, 10, 25, 25, 10,  5,  5
            SBYTE  0,  0,  0, 20, 20,  0,  0,  0
            SBYTE  5, -5,-10,  0,  0,-10, -5,  5
            SBYTE  5, 10, 10,-20,-20, 10, 10,  5
            SBYTE  0,  0,  0,  0,  0,  0,  0,  0

    ; Knight piece-square table (type 2)
    pstKnight SBYTE -50,-40,-30,-30,-30,-30,-40,-50
              SBYTE -40,-20,  0,  0,  0,  0,-20,-40
              SBYTE -30,  0, 10, 15, 15, 10,  0,-30
              SBYTE -30,  5, 15, 20, 20, 15,  5,-30
              SBYTE -30,  0, 15, 20, 20, 15,  0,-30
              SBYTE -30,  5, 10, 15, 15, 10,  5,-30
              SBYTE -40,-20,  0,  5,  5,  0,-20,-40
              SBYTE -50,-40,-30,-30,-30,-30,-40,-50

    ; Bishop piece-square table (type 3)
    pstBishop SBYTE -20,-10,-10,-10,-10,-10,-10,-20
              SBYTE -10,  0,  0,  0,  0,  0,  0,-10
              SBYTE -10,  0, 10, 10, 10, 10,  0,-10
              SBYTE -10,  5,  5, 10, 10,  5,  5,-10
              SBYTE -10,  0,  5, 10, 10,  5,  0,-10
              SBYTE -10, 10,  5, 10, 10,  5, 10,-10
              SBYTE -10,  5,  0,  0,  0,  0,  5,-10
              SBYTE -20,-10,-10,-10,-10,-10,-10,-20

    ; Rook piece-square table (type 1)
    pstRook SBYTE  0,  0,  0,  0,  0,  0,  0,  0
            SBYTE  5, 10, 10, 10, 10, 10, 10,  5
            SBYTE -5,  0,  0,  0,  0,  0,  0, -5
            SBYTE -5,  0,  0,  0,  0,  0,  0, -5
            SBYTE -5,  0,  0,  0,  0,  0,  0, -5
            SBYTE -5,  0,  0,  0,  0,  0,  0, -5
            SBYTE -5,  0,  0,  0,  0,  0,  0, -5
            SBYTE  0,  0,  0,  5,  5,  0,  0,  0

    ; Queen piece-square table (type 4)
    pstQueen SBYTE -20,-10,-10, -5, -5,-10,-10,-20
             SBYTE -10,  0,  0,  0,  0,  0,  0,-10
             SBYTE -10,  0,  5,  5,  5,  5,  0,-10
             SBYTE  -5,  0,  5,  5,  5,  5,  0, -5
             SBYTE   0,  0,  5,  5,  5,  5,  0, -5
             SBYTE -10,  5,  5,  5,  5,  5,  0,-10
             SBYTE -10,  0,  5,  0,  0,  0,  0,-10
             SBYTE -20,-10,-10, -5, -5,-10,-10,-20

    ; King piece-square table (type 5)
    pstKing SBYTE -30,-40,-40,-50,-50,-40,-40,-30
            SBYTE -30,-40,-40,-50,-50,-40,-40,-30
            SBYTE -30,-40,-40,-50,-50,-40,-40,-30
            SBYTE -30,-40,-40,-50,-50,-40,-40,-30
            SBYTE -20,-30,-30,-40,-40,-30,-30,-20
            SBYTE -10,-20,-20,-20,-20,-20,-20,-10
            SBYTE  20, 20,  0,  0,  0,  0, 20, 20
            SBYTE  20, 30, 10,  0,  0, 10, 30, 20

; ------------------------------------------------------------
; Prototypes
; ------------------------------------------------------------
initBoard        PROTO
pieceType        PROTO, piece:SDWORD
isWhitePiece     PROTO, piece:SDWORD
isBlackPiece     PROTO, piece:SDWORD
isEnemyPiece     PROTO, piece:SDWORD, side:SDWORD
kingSquare       PROTO, side:SDWORD
isAttacked       PROTO, targetSq:DWORD, bySide:SDWORD
legalMove        PROTO, fromIdx:DWORD, toIdx:DWORD, side:SDWORD
addMove          PROTO, fromIdx:DWORD, toIdx:DWORD
tryMove          PROTO, fromIdx:DWORD, toIdx:DWORD, side:SDWORD
slideMoves       PROTO, fromIdx:DWORD, side:SDWORD, dRow:SDWORD, dCol:SDWORD
genPawn          PROTO, sqIdx:DWORD, side:SDWORD
genKnight        PROTO, sqIdx:DWORD, side:SDWORD
genBishop        PROTO, sqIdx:DWORD, side:SDWORD
genRook          PROTO, sqIdx:DWORD, side:SDWORD
genQueen         PROTO, sqIdx:DWORD, side:SDWORD
genKing          PROTO, sqIdx:DWORD, side:SDWORD
genPiece         PROTO, sqIdx:DWORD
generateAllMoves PROTO
printSquare      PROTO, sqIdx:DWORD
printMoves       PROTO

; engine additions
saveState        PROTO, pBuf:PTR BYTE
restoreState     PROTO, pBuf:PTR BYTE
makeMove         PROTO, fromIdx:DWORD, toIdx:DWORD
evalPosition     PROTO
search           PROTO, depth:DWORD, alpha:SDWORD, beta:SDWORD
printBestMove    PROTO

; new UI functions
displayBoard     PROTO
selectSide       PROTO
parseMove        PROTO, pBuffer:PTR BYTE
getPlayerMove    PROTO
checkMoveLegal   PROTO, fromSq:DWORD, toSq:DWORD
gameLoop         PROTO
clearScreen      PROTO
drawBoardFrame   PROTO
printRow         PROTO, row:DWORD
getPieceChar     PROTO

.code

; ------------------------------------------------------------
; initBoard
; Standard chess start position using signed encoding.
; ------------------------------------------------------------
initBoard PROC USES eax ecx edi
    mov edi, OFFSET board
    mov ecx, 64
    xor eax, eax ;zero eax
    cld
    rep stosb ;This sets the [edi] to al then increments edi and decrements ecx (stops when ecx=0)
    ;rep = decrement ecx, stosb = store byte at [edi] and increment edi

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
;function to return the type of piece (returns absolute value of the piece)
pieceType PROC piece:SDWORD
    mov eax, piece
    test eax, eax ;test is AND instruction that only sets the flags and does not change the destination register.
    jge done
    neg eax
done:
    ret
pieceType ENDP
;function to check if a piece is white (returns 1 if white, 0 otherwise)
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
;function to check if a piece is black (returns 1 if black, 0 otherwise)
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
;function to check if a piece belongs to the enemy (returns 1 if enemy, 0 otherwise)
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

; ------------------------------------------------------------
; printSquare(sqIdx)
; prints algebraic square like e2
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; kingSquare(side) -> index of king or -1
; side = 1 for white king (+5)
; side = -1 for black king (-5)
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; isAttacked(targetSq, bySide)
; bySide = 1 means attacked by white
; bySide = -1 means attacked by black
; ------------------------------------------------------------
isAttacked PROC USES ebx ecx edx esi edi, targetSq:DWORD, bySide:SDWORD
    LOCAL row:DWORD
    LOCAL col:DWORD

    mov eax, targetSq
    xor edx, edx
    mov ecx, 8
    div ecx
    mov row, eax
    mov col, edx

    ; ---------------- Pawn attacks ----------------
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
    inc eax                  ; row + 1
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

    ; ---------------- Knight attacks ----------------
knightCheck:
    ; 8 knight offsets, checked one by one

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

    ; ---------------- Rook / Queen lines ----------------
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

    ; ---------------- Bishop / Queen lines ----------------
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

    ; ---------------- King adjacency ----------------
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

; ------------------------------------------------------------
; legalMove(from,to,side)
; make move temporarily, ensure own king is not left in check
; ------------------------------------------------------------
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
    neg eax                  ; enemy side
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

; ------------------------------------------------------------
; addMove
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; tryMove
; ------------------------------------------------------------
tryMove PROC USES eax ebx ecx, fromIdx:DWORD, toIdx:DWORD, side:SDWORD
    mov eax, toIdx
    cmp eax, -1          ; explicitly check for -1 (invalid)
    jle done
    cmp eax, 64          ; check for > 63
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

; ------------------------------------------------------------
; slideMoves
; ------------------------------------------------------------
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
    jl  slideDone            ; own piece blocks
    invoke tryMove, fromIdx, eax, side
    jmp slideDone

whiteSlide:
    cmp ebx, 0
    jg  slideDone            ; own piece blocks
    invoke tryMove, fromIdx, eax, side
    jmp slideDone

emptySq:
    invoke tryMove, fromIdx, eax, side
    jmp slideLoop

slideDone:
    ret
slideMoves ENDP

; ------------------------------------------------------------
; Pawn generation
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; Knight generation
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; Bishop / Rook / Queen / King
; ------------------------------------------------------------
genBishop PROC USES eax, sqIdx:DWORD, side:SDWORD
    invoke slideMoves, sqIdx, side, -1, -1
    invoke slideMoves, sqIdx, side, -1,  1
    invoke slideMoves, sqIdx, side,  1, -1
    invoke slideMoves, sqIdx, side,  1,  1
    ret
genBishop ENDP

genRook PROC USES eax, sqIdx:DWORD, side:SDWORD
    invoke slideMoves, sqIdx, side, -1,  0
    invoke slideMoves, sqIdx, side,  1,  0
    invoke slideMoves, sqIdx, side,  0, -1
    invoke slideMoves, sqIdx, side,  0,  1
    ret
genRook ENDP

genQueen PROC USES eax, sqIdx:DWORD, side:SDWORD
    invoke genRook, sqIdx, side
    invoke genBishop, sqIdx, side
    ret
genQueen ENDP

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

; ------------------------------------------------------------
; genPiece
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; generateAllMoves
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; printMoves
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; saveState
; Copy board, move arrays, moveCount, sideToMove into buffer
; ------------------------------------------------------------
saveState PROC USES eax ecx esi edi, pBuf:PTR BYTE
    mov edi, pBuf
    cld

    mov esi, OFFSET board
    mov ecx, 64
    rep movsb

    mov esi, OFFSET movesFrom
    mov ecx, maxMoves
    rep movsd

    mov esi, OFFSET movesTo
    mov ecx, maxMoves
    rep movsd

    mov eax, moveCount
    stosd

    mov eax, sideToMove
    stosd
    ret
saveState ENDP

; ------------------------------------------------------------
; restoreState
; Restore board, move arrays, moveCount, sideToMove from buffer
; ------------------------------------------------------------
restoreState PROC USES eax ecx esi edi, pBuf:PTR BYTE
    mov esi, pBuf
    cld

    mov edi, OFFSET board
    mov ecx, 64
    rep movsb

    mov edi, OFFSET movesFrom
    mov ecx, maxMoves
    rep movsd

    mov edi, OFFSET movesTo
    mov ecx, maxMoves
    rep movsd

    lodsd
    mov moveCount, eax

    lodsd
    mov sideToMove, eax
    ret
restoreState ENDP

; ------------------------------------------------------------
; makeMove
; Permanent move used by search
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; evalPosition
; Material + positional evaluation using piece-square tables
; Returns score from white's perspective in eax
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; search(depth, alpha, beta)
; Alpha-beta minimax search.
; Returns score from white's perspective.
; At root depth, bestMoveFrom/bestMoveTo are updated.
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; clearScreen
; Clear the console window
; ------------------------------------------------------------
clearScreen PROC
    call Clrscr
    ret
clearScreen ENDP

; ------------------------------------------------------------
; getPieceChar
; Return the character representation for a piece
; Input: piece value in eax
; Output: character in al
; ------------------------------------------------------------
getPieceChar PROC
    cmp eax, 1
    je  gp_whiteRook
    cmp eax, 2
    je  gp_whiteKnight
    cmp eax, 3
    je  gp_whiteBishop
    cmp eax, 4
    je  gp_whiteQueen
    cmp eax, 5
    je  gp_whiteKing
    cmp eax, 6
    je  gp_whitePawn

    ; Black pieces
    cmp eax, -1
    je  gp_blackRook
    cmp eax, -2
    je  gp_blackKnight
    cmp eax, -3
    je  gp_blackBishop
    cmp eax, -4
    je  gp_blackQueen
    cmp eax, -5
    je  gp_blackKing
    cmp eax, -6
    je  gp_blackPawn
    
    mov al, '?'
    ret

gp_whiteRook:
    mov al, 'R'
    ret
gp_whiteKnight:
    mov al, 'N'
    ret
gp_whiteBishop:
    mov al, 'B'
    ret
gp_whiteQueen:
    mov al, 'Q'
    ret
gp_whiteKing:
    mov al, 'K'
    ret
gp_whitePawn:
    mov al, 'P'
    ret

gp_blackRook:
    mov al, 'r'
    ret
gp_blackKnight:
    mov al, 'n'
    ret
gp_blackBishop:
    mov al, 'b'
    ret
gp_blackQueen:
    mov al, 'q'
    ret
gp_blackKing:
    mov al, 'k'
    ret
gp_blackPawn:
    mov al, 'p'
    ret
getPieceChar ENDP

; ------------------------------------------------------------
; printRow
; Print a single board row (rank) given row index 0..7
; Input: row in first parameter
; ------------------------------------------------------------
printRow PROC USES eax ebx ecx edx esi, row:DWORD
    ; Print row number (8 down to 1)
    mov eax, 8
    sub eax, row
    call WriteDec
    mov al, ' '
    call WriteChar

    ; Print squares for this row
    xor ebx, ebx            ; col counter (0-7)
    mov esi, row
    imul esi, 8

colLoopPR:
    mov eax, esi
    add eax, ebx
    movsx edx, BYTE PTR board[eax]

    ; Print piece or empty square
    cmp edx, 0
    jne pr_printPiece
    mov al, '.'
    call WriteChar
    jmp pr_nextCol

pr_printPiece:
    mov eax, edx
    invoke getPieceChar
    call WriteChar

pr_nextCol:
    mov al, ' '
    call WriteChar
    inc ebx
    cmp ebx, 8
    jl  colLoopPR

    call Crlf
    ret
printRow ENDP

; ------------------------------------------------------------
; drawBoardFrame
; Display an 8x8 chess board with piece symbols
; Row 8 is represented as index 0-7
; Row 1 is represented as index 56-63
; Columns a-h are left to right
; ------------------------------------------------------------
drawBoardFrame PROC USES eax ebx ecx edx esi
    mov ecx, 8              ; 8 rows
    xor esi, esi            ; row counter (0-7, representing rank 8-1)

rowLoop:
    ; Print row number (8 down to 1)
    mov eax, 8
    sub eax, esi
    call WriteDec
    mov al, ' '
    call WriteChar

    ; Print squares for this row
    xor ebx, ebx            ; col counter (0-7)

colLoop:
    mov eax, esi
    imul eax, 8
    add eax, ebx
    movsx edx, BYTE PTR board[eax]

    ; Print piece or empty square
    cmp edx, 0
    jne printPiece
    mov al, '.'
    call WriteChar
    jmp nextCol

printPiece:
    mov eax, edx
    invoke getPieceChar
    call WriteChar

nextCol:
    mov al, ' '
    call WriteChar
    inc ebx
    cmp ebx, 8
    jl  colLoop

    call Crlf
    inc esi
    loop rowLoop

    ; Print column labels
    mov al, ' '
    call WriteChar
    mov al, ' '
    call WriteChar
    mov ecx, 0
colLabelLoop:
    mov al, 'a'
    add al, cl
    call WriteChar
    mov al, ' '
    call WriteChar
    inc ecx
    cmp ecx, 8
    jl  colLabelLoop

    call Crlf
    ret
drawBoardFrame ENDP

; ------------------------------------------------------------
; selectSide
; Ask player which side to play (1=white, 2=black)
; ------------------------------------------------------------
selectSide PROC USES eax ebx
    mov edx, OFFSET titleMsg
    call WriteString
    call Crlf
    call Crlf

sideLoop:
    mov edx, OFFSET sidePrompt
    call WriteString
    call ReadChar
    call Crlf

    cmp al, '1'
    je  chooseWhite
    cmp al, '2'
    je  chooseBlack

    mov edx, OFFSET invalidSide
    call WriteString
    call Crlf
    jmp sideLoop

chooseWhite:
    mov playerSide, 1
    ret

chooseBlack:
    mov playerSide, -1
    ret
selectSide ENDP

; ------------------------------------------------------------
; parseMove
; Parse input buffer like "e2e4" into from/to indices
; Input: pointer to 4-char string
; Output: eax = from index, ebx = to index, ecx = 1 if valid, 0 if invalid
; ------------------------------------------------------------
parseMove PROC USES edx esi edi, pBuffer:PTR BYTE
    mov esi, pBuffer
    
    ; Get from square: file (col) and rank (row)
    mov al, BYTE PTR [esi]      ; file a-h
    cmp al, 'a'
    jl  pInvalid
    cmp al, 'h'
    jg  pInvalid
    sub al, 'a'
    movzx ecx, al               ; from col

    mov al, BYTE PTR [esi+1]    ; rank 1-8
    cmp al, '1'
    jl  pInvalid
    cmp al, '8'
    jg  pInvalid
    sub al, '1'
    movzx edx, al
    mov edi, 7
    sub edi, edx                ; from row (inverted)
    imul edi, 8
    add edi, ecx
    mov eax, edi                ; eax = from index

    ; Get to square
    mov cl, BYTE PTR [esi+2]    ; file a-h
    cmp cl, 'a'
    jl  pInvalid
    cmp cl, 'h'
    jg  pInvalid
    sub cl, 'a'
    movzx edx, cl               ; to col

    mov cl, BYTE PTR [esi+3]    ; rank 1-8
    cmp cl, '1'
    jl  pInvalid
    cmp cl, '8'
    jg  pInvalid
    sub cl, '1'
    movzx edi, cl
    mov ecx, 7
    sub ecx, edi                ; to row (inverted)
    imul ecx, 8
    add ecx, edx
    mov ebx, ecx                ; ebx = to index

    mov ecx, 1                  ; valid flag
    ret

pInvalid:
    xor ecx, ecx                ; invalid flag
    ret
parseMove ENDP

; ------------------------------------------------------------
; checkMoveLegal
; Check if move from fromSq to toSq is legal
; Returns 1 in eax if legal, 0 if illegal
; ------------------------------------------------------------
checkMoveLegal PROC USES ebx ecx esi, fromSq:DWORD, toSq:DWORD
    mov ecx, moveCount
    xor esi, esi

chkLoop:
    cmp esi, ecx
    jae chkNotFound

    mov ebx, movesFrom[esi*4]
    cmp ebx, fromSq
    jne chkNext

    mov ebx, movesTo[esi*4]
    cmp ebx, toSq
    je  chkFound

chkNext:
    inc esi
    jmp chkLoop

chkFound:
    mov eax, 1
    ret

chkNotFound:
    xor eax, eax
    ret
checkMoveLegal ENDP

; ------------------------------------------------------------
; getPlayerMove
; Get and validate a move from the player
; Loops until valid move is entered
; Returns from index in eax, to index in ebx on success
; ------------------------------------------------------------
getPlayerMove PROC USES ecx edx esi edi
    LOCAL tempFrom:DWORD
    LOCAL tempTo:DWORD

moveRetry:
    mov edx, OFFSET movePrompt
    call WriteString

    ; Read input (read until Enter key)
    mov ecx, 4
    mov edi, OFFSET inputBuffer

readLoop:
    call ReadChar
    cmp al, 0Dh             ; Enter key
    je  readDone
    mov BYTE PTR [edi], al
    call WriteChar
    inc edi
    loop readLoop

readDone:
    call Crlf
    mov BYTE PTR [edi], 0

    ; Parse the move
    invoke parseMove, OFFSET inputBuffer
    test ecx, ecx           ; ecx = valid flag
    jz  badFormat

    ; eax = from, ebx = to
    mov tempFrom, eax
    mov tempTo, ebx

    ; Check if move is legal
    invoke checkMoveLegal, eax, ebx
    test eax, eax
    jz  badMoveVal

    ; Return valid move
    mov eax, tempFrom
    mov ebx, tempTo
    ret

badFormat:
    mov edx, OFFSET invalidMove
    call WriteString
    call Crlf
    jmp moveRetry

badMoveVal:
    mov edx, OFFSET invalidMove
    call WriteString
    call Crlf
    jmp moveRetry
getPlayerMove ENDP

; ------------------------------------------------------------
; displayBoard
; Clear screen and display the current board state
; Also shows whose turn it is
; ------------------------------------------------------------
displayBoard PROC USES eax edx
    call clearScreen

    mov edx, OFFSET titleMsg
    call WriteString
    call Crlf
    call Crlf

    call drawBoardFrame
    call Crlf

    ; Show whose turn
    mov eax, sideToMove
    cmp eax, playerSide
    je  playersTurn
    mov edx, OFFSET engineMsg
    call WriteString
    ret

playersTurn:
    mov edx, OFFSET playerMove
    call WriteString
    ret
displayBoard ENDP

; ------------------------------------------------------------
; gameLoop
; Main game loop - alternates between player and engine
; ------------------------------------------------------------
gameLoop PROC USES eax ebx ecx edx esi
    mov gameOver, 0

gameStart:
    call displayBoard
    call generateAllMoves

gameLoopMain:
    ; Check if current side is player or engine
    mov eax, sideToMove
    cmp eax, playerSide
    je  playerTurn

engineTurn:
    ; Engine calculates best move
    mov rootDepth, 6
    call generateAllMoves
    mov eax, moveCount
    cmp eax, 0
    je  gameEnded

    invoke search, rootDepth, -2000000000, 2000000000
    mov bestScore, eax

    ; Make engine move
    mov eax, bestMoveFrom
    mov ebx, bestMoveTo
    invoke makeMove, eax, ebx

    call displayBoard
    call Crlf
    mov edx, OFFSET engineMove
    call WriteString
    mov eax, bestMoveFrom
    invoke printSquare, eax
    mov al, '-'
    call WriteChar
    mov eax, bestMoveTo
    invoke printSquare, eax
    call Crlf
    call Crlf

    jmp checkGameState

playerTurn:
    ; Get player move (returns from in eax, to in ebx)
    call getPlayerMove
    ; eax = from, ebx = to

    ; Make player move
    invoke makeMove, eax, ebx

    call displayBoard
    call Crlf

checkGameState:
    ; Generate moves for current side
    call generateAllMoves
    mov eax, moveCount
    cmp eax, 0
    je  gameEnded

    jmp gameLoopMain

gameEnded:
    call Crlf
    mov edx, OFFSET checkMate
    call WriteString
    call Crlf

    cmp sideToMove, 1
    je  blackWon
    mov edx, OFFSET whiteWins
    call WriteString
    ret

blackWon:
    mov edx, OFFSET blackWins
    call WriteString
    ret
gameLoop ENDP

; ------------------------------------------------------------
; printBestMove
; ------------------------------------------------------------
printBestMove PROC USES eax
    mov edx, OFFSET msgBest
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

; ------------------------------------------------------------
; main
; ------------------------------------------------------------
main PROC
    call initBoard
    call selectSide
    call clearScreen
    call gameLoop
    exit
main ENDP

END main