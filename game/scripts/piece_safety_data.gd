extends RefCounted
## Original Royal Academy teaching positions; indices 10–15 are stable progress IDs.
const LEVELS=[
 {
  "title": "Spot the threat",
  "role": "n",
  "rule": "Before moving, ask: what is attacked and undefended?",
  "explain": "The pawn on e5 attacks your knight on d4.\nMove the knight to a safe square.",
  "positions": [
   {
    "fen": "6k1/8/8/4p3/3N4/8/8/6K1 w - - 0 1",
    "source": "d4",
    "target": "d4",
    "attacker": "e5",
    "task": "Save the attacked knight. Choose a safe square.",
    "moves": [
     "d4b3",
     "d4b5",
     "d4c2",
     "d4c6",
     "d4e2",
     "d4e6",
     "d4f3",
     "d4f5"
    ],
    "wrong": "Moving another piece leaves your knight available to the pawn.",
    "reply": "",
    "follow": ""
   },
   {
    "fen": "6k1/8/8/8/3p4/2N5/8/6K1 w - - 0 1",
    "source": "c3",
    "target": "c3",
    "attacker": "d4",
    "task": "Find the threatened piece and move it to safety.",
    "moves": [
     "c3a2",
     "c3a4",
     "c3b1",
     "c3b5",
     "c3d1",
     "c3d5",
     "c3e2",
     "c3e4"
    ],
    "wrong": "The pawn on d4 attacks c3. Save that knight first.",
    "reply": "",
    "follow": ""
   }
  ]
 },
 {
  "title": "Add a defender",
  "role": "p",
  "rule": "You can save a piece by defending it. Check the recapture.",
  "explain": "The rook on c8 attacks your bishop on c4.\nPlay d2–d3: the pawn then protects c4.",
  "positions": [
   {
    "fen": "2r4k/8/8/8/2B5/8/3P4/6K1 w - - 0 1",
    "source": "d2",
    "target": "c4",
    "attacker": "c8",
    "task": "Keep the bishop on c4. Use your pawn to defend it.",
    "moves": [
     "d2d3"
    ],
    "wrong": "The pawn must stand on d3 to defend c4. From d4 it would attack c5 and e5.",
    "reply": "",
    "follow": ""
   },
   {
    "fen": "5rk1/8/8/8/5B2/8/4P3/6K1 w - - 0 1",
    "source": "e2",
    "target": "f4",
    "attacker": "f8",
    "task": "Keep the bishop on f4. Add a pawn defender.",
    "moves": [
     "e2e3"
    ],
    "wrong": "A pawn on e3 defends f4. Advancing two squares would miss that job.",
    "reply": "",
    "follow": ""
   }
  ]
 },
 {
  "title": "Count the exchange",
  "role": "p",
  "rule": "Compare what you give up with what you win. Count every recapture.",
  "explain": "The pawn on d5 is defended by e6.\nRxd5? loses a rook. Start with cxd5 instead.",
  "positions": [
   {
    "fen": "6k1/8/4p3/3p4/2P5/8/8/3R2K1 w - - 0 1",
    "source": "c4",
    "target": "d5",
    "attacker": "e6",
    "task": "Capture d5 with the cheaper piece, then finish the exchange.",
    "moves": [
     "c4d5"
    ],
    "wrong": "Rxd5? allows exd5: your rook (5) is lost for a pawn (1). Use the pawn first.",
    "reply": "e6d5",
    "follow": "d1d5"
   },
   {
    "fen": "6k1/8/3p4/4p3/5P2/8/8/4R1K1 w - - 0 1",
    "source": "f4",
    "target": "e5",
    "attacker": "d6",
    "task": "Win the central pawn without sacrificing your rook.",
    "moves": [
     "f4e5"
    ],
    "wrong": "Rxe5? allows dxe5. Exchange the pawn first, then recapture with the rook.",
    "reply": "d6e5",
    "follow": "e1e5"
   }
  ]
 },
 {
  "title": "Remove the attacker",
  "role": "r",
  "rule": "Sometimes the safest defence is to capture the attacking piece.",
  "explain": "The pawn on e5 threatens your knight on d4.\nYour rook can safely capture that pawn on e5.",
  "positions": [
   {
    "fen": "6k1/8/8/4p3/3N4/8/8/4R1K1 w - - 0 1",
    "source": "e1",
    "target": "d4",
    "attacker": "e5",
    "task": "Keep the knight on d4. Remove its attacker.",
    "moves": [
     "e1e5"
    ],
    "wrong": "Use the rook to capture e5. A quiet rook move leaves the knight attacked.",
    "reply": "",
    "follow": ""
   },
   {
    "fen": "6k1/8/8/3p4/4N3/8/8/3R2K1 w - - 0 1",
    "source": "d1",
    "target": "e4",
    "attacker": "d5",
    "task": "Keep the knight on e4 and capture the piece threatening it.",
    "moves": [
     "d1d5"
    ],
    "wrong": "The pawn on d5 threatens your knight. Capture that pawn with the rook.",
    "reply": "",
    "follow": ""
   }
  ]
 },
 {
  "title": "Keep your defender",
  "role": "n",
  "rule": "Before moving a defender, ask what it will leave behind.",
  "explain": "Your rook on a1 protects the bishop on a4.\nDevelop the knight while keeping that defence.",
  "positions": [
   {
    "fen": "6k1/8/8/8/B6r/8/8/RN4K1 w - - 0 1",
    "source": "b1",
    "target": "a4",
    "attacker": "h4",
    "task": "Develop your knight. Keep the bishop defended.",
    "moves": [
      "b1c3",
     "b1d2"
    ],
    "wrong": "Moving the rook off the a-file abandons the bishop: ...Rxa4 wins it.",
    "reply": "",
    "follow": ""
   },
   {
    "fen": "6k1/8/8/8/r6B/8/8/5NKR w - - 0 1",
    "source": "f1",
    "target": "h4",
    "attacker": "a4",
    "task": "Develop the knight without abandoning the bishop.",
    "moves": [
     "f1d2",
     "f1e3",
     "f1g3"
    ],
    "wrong": "Keep your rook on the h-file. It protects the bishop from the enemy rook.",
    "reply": "",
    "follow": ""
   }
  ]
 }
]
