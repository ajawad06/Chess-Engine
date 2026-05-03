; ============================================================
; main.asm
; Main entry point - Links all modules
; ============================================================

INCLUDE Irvine32.inc

; Import all external symbols from data module
EXTERN board:SBYTE
EXTERN sideToMove:SDWORD
EXTERN maxMoves:EQU
EXTERN movesFrom:DWORD
EXTERN movesTo:DWORD
EXTERN moveCount:DWORD
EXTERN rootDepth:DWORD
EXTERN bestMoveFrom:DWORD
EXTERN bestMoveTo:DWORD
EXTERN bestScore:SDWORD
EXTERN nodeCount:DWORD
EXTERN playerSide:SDWORD
EXTERN inputBuffer:BYTE
EXTERN gameOver:SDWORD
EXTERN msgBest:BYTE
EXTERN msgScore:BYTE
EXTERN titleMsg:BYTE
EXTERN sidePrompt:BYTE
EXTERN invalidSide:BYTE
EXTERN movePrompt:BYTE
EXTERN invalidMove:BYTE
EXTERN engineMsg:BYTE
EXTERN whiteWins:BYTE
EXTERN blackWins:BYTE
EXTERN checkMate:BYTE
EXTERN staleMate:BYTE
EXTERN playerMove:BYTE
EXTERN engineMove:BYTE
EXTERN STATE_BYTES:EQU
EXTERN pieceValues:SDWORD
EXTERN pstTable:DWORD
EXTERN mirrorTable:BYTE

; Import all function prototypes
EXTERN initBoard:PROTO
EXTERN clearScreen:PROTO
EXTERN selectSide:PROTO
EXTERN displayBoard:PROTO
EXTERN getPlayerMove:PROTO
EXTERN generateAllMoves:PROTO
EXTERN makeMove:PROTO
EXTERN search:PROTO
EXTERN printSquare:PROTO
EXTERN printMoves:PROTO

.code

; ============================================================
; gameLoop
; Main game loop - alternates between player and engine
; ============================================================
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

; ============================================================
; main
; Entry point
; ============================================================
main PROC
    call initBoard
    call selectSide
    call clearScreen
    call gameLoop
    exit
main ENDP

END main
