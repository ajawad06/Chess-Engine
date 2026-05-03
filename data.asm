; ============================================================
; data.asm
; Shared data declarations for Chess Engine
; ============================================================

INCLUDE Irvine32.inc

.data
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

END
