# Chess Engine (x86 Assembly)

A compact chess engine written in x86 assembly (MASM) with modular move generation, evaluation, and a console UI. Built as a course project to explore low-level data structures, search, and gameplay logic.

## Features

- Complete move generation with legality checks (no moving into check).
- Alpha-beta search with material + piece-square table evaluation.
- Interactive console UI with algebraic move input.
- Modular source layout for readability and extension.

## Tech Stack

- MASM (ML.exe)
- Irvine32 library
- Windows console

## Getting Started

### Prerequisites

- Microsoft Macro Assembler (MASM/ML.exe)
- Irvine32 library available on your system
- Windows environment

### Build

1. Using the build script:

```bash
build.bat
```

2. Manual build:

```bash
ml /c /Fo data.obj data.asm
ml /c /Fo util.obj util.asm
ml /c /Fo board.obj board.asm
ml /c /Fo moves.obj moves.asm
ml /c /Fo eval.obj eval.asm
ml /c /Fo ui.obj ui.asm
ml /c /Fo main.obj main.asm

link /SUBSYSTEM:CONSOLE /out:chess_engine.exe ^
   data.obj util.obj board.obj moves.obj eval.obj ui.obj main.obj ^
   Irvine32.lib kernel32.lib
```

### Run

```bash
chess_engine.exe
```

## Usage

- Choose your side when prompted.
- Enter moves in algebraic notation as accepted by the parser.
- The engine responds with its best move each turn.

## Project Layout

```
data.asm   - board state, move lists, PSTs, strings
util.asm   - utility helpers (piece type, attack checks, etc.)
board.asm  - board state management and legality checks
moves.asm  - move generation for all pieces
eval.asm   - evaluation and alpha-beta search
ui.asm     - console UI and input parsing
main.asm   - program entry point and game loop
```

## Architecture Notes

- `generateAllMoves()` drives full legal move generation.
- `legalMove()` ensures the king is not left in check.
- `search()` performs alpha-beta search using `evalPosition()`.
