; ============================================================
; ui.asm
; User interface and display functions
; ============================================================

INCLUDE Irvine32.inc

EXTERN board:SBYTE
EXTERN sideToMove:SDWORD
EXTERN playerSide:SDWORD
EXTERN moveCount:DWORD
EXTERN movesFrom:DWORD
EXTERN movesTo:DWORD
EXTERN inputBuffer:BYTE
EXTERN titleMsg:BYTE
EXTERN sidePrompt:BYTE
EXTERN invalidSide:BYTE
EXTERN movePrompt:BYTE
EXTERN invalidMove:BYTE
EXTERN engineMsg:BYTE
EXTERN playerMove:BYTE
EXTERN engineMove:BYTE

; Prototypes
printSquare      PROTO, sqIdx:DWORD

.code

; ============================================================
; clearScreen
; Clear the console window
; ============================================================
clearScreen PROC
    call Clrscr
    ret
clearScreen ENDP

; ============================================================
; getPieceChar
; Return the character representation for a piece
; ============================================================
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

; ============================================================
; drawBoardFrame
; Display an 8x8 chess board with piece symbols
; ============================================================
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

; ============================================================
; selectSide
; Ask player which side to play (1=white, 2=black)
; ============================================================
selectSide PROC USES eax edx
    call clearScreen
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

; ============================================================
; parseMove
; Parse input buffer like "e2e4" into from/to indices
; Returns: eax = from index, ebx = to index, ecx = 1 if valid, 0 if invalid
; ============================================================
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

; ============================================================
; checkMoveLegal
; Check if move from fromSq to toSq is legal
; Returns 1 in eax if legal, 0 if illegal
; ============================================================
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

; ============================================================
; getPlayerMove
; Get and validate a move from the player
; Returns from index in eax, to index in ebx
; ============================================================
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
    call displayBoard
    ret

badFormat:
    call displayBoard
    mov edx, OFFSET invalidMove
    call WriteString
    call Crlf
    jmp moveRetry

badMoveVal:
    call displayBoard
    mov edx, OFFSET invalidMove
    call WriteString
    call Crlf
    jmp moveRetry
getPlayerMove ENDP

; ============================================================
; displayBoard
; Clear screen and display the current board state
; ============================================================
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

END
