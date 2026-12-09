class_name ChessRules
extends RefCounted
## Pure chess state. No scenes, animations, physics or timers.
## Squares: a1=0, h8=63. Uppercase = ivory, lowercase = jade.

var board: Array = []
var turn := "w"
var castling := "KQkq"
var ep := -1
var halfmove := 0
var fullmove := 1
var history: Array = []
var repetitions: Dictionary = {}

func _init(fen := "") -> void:
	load_fen(fen if fen != "" else "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1")

static func square_name(s: int) -> String:
	return "abcdefgh"[s % 8] + str(s / 8 + 1)

static func square_index(s: String) -> int:
	return "abcdefgh".find(s[0]) + (int(s[1]) - 1) * 8

static func side(p: String) -> String:
	if p == "": return ""
	return "w" if p == p.to_upper() else "b"

static func enemy(c: String) -> String:
	return "b" if c == "w" else "w"

func load_fen(fen: String) -> void:
	board = []; board.resize(64); board.fill("")
	var fields := fen.split(" ")
	var ranks := fields[0].split("/")
	for r in range(8):
		var f := 0
		for p in ranks[r]:
			if p.is_valid_int(): f += int(p)
			else:
				board[(7-r)*8+f] = p; f += 1
	turn = fields[1]; castling = fields[2]
	ep = square_index(fields[3]) if fields[3] != "-" else -1
	halfmove = int(fields[4]) if fields.size() > 4 else 0
	fullmove = int(fields[5]) if fields.size() > 5 else 1
	history = []; repetitions = {}; repetitions[_position_key()] = 1

func fen() -> String:
	var rows: Array[String] = []
	for r in range(7, -1, -1):
		var row := ""; var blanks := 0
		for f in range(8):
			var p: String = board[r*8+f]
			if p == "": blanks += 1
			else:
				if blanks: row += str(blanks); blanks = 0
				row += p
		if blanks: row += str(blanks)
		rows.append(row)
	return "/".join(rows) + " " + turn + " " + (castling if castling != "" else "-") + " " + (square_name(ep) if ep >= 0 else "-") + " " + str(halfmove) + " " + str(fullmove)

func _position_key() -> String:
	# An en-passant target only distinguishes repetition when a legal EP move exists.
	var fields := fen().split(" ")
	if ep >= 0:
		var usable := false
		for m in legal_moves():
			if m.get("ep", false): usable = true; break
		if not usable: fields[3] = "-"
	return " ".join([fields[0], fields[1], fields[2], fields[3]])

func attacked(s: int, by: String) -> bool:
	for i in range(64):
		if side(board[i]) == by and _attacks_from(i,s): return true
	return false

func _attacks_from(i: int,s: int) -> bool:
	var p: String=board[i]
	var dx: int=s%8-i%8; var dy: int=s/8-i/8
	match p.to_lower():
		"p": return abs(dx)==1 and dy==(1 if side(p)=="w" else -1)
		"n": return (abs(dx)==1 and abs(dy)==2) or (abs(dx)==2 and abs(dy)==1)
		"k": return maxi(abs(dx),abs(dy))==1
	var t:=p.to_lower()
	var diagonal: bool=abs(dx)==abs(dy) and dx!=0
	var straight: bool=(dx==0)!=(dy==0)
	if not ((diagonal and t in ["b","q"]) or (straight and t in ["r","q"])): return false
	var step_x:=int(sign(dx)); var step_y:=int(sign(dy))
	var x: int=i%8+step_x; var y: int=i/8+step_y
	while x!=s%8 or y!=s/8:
		if board[y*8+x]!="": return false
		x+=step_x; y+=step_y
	return true

func in_check(c := "") -> bool:
	if c == "": c = turn
	var king := board.find("K" if c == "w" else "k")
	return king >= 0 and attacked(king, enemy(c))

func checking_squares() -> Array:
	var king:=board.find("K" if turn=="w" else "k")
	var out: Array=[]
	if king<0: return out
	for i in range(64):
		if side(board[i])==enemy(turn) and _attacks_from(i,king): out.append(i)
	return out

func _add(out: Array, a: int, b: int, extra := {}) -> void:
	var p: String = board[a]
	if side(board[b]) == side(p) or str(board[b]).to_lower() == "k": return
	var m := {"from":a, "to":b, "piece":p, "captured":board[b]}
	m.merge(extra,true)
	if p.to_lower() == "p" and b/8 in [0,7]:
		for promotion in ["q","r","b","n"]:
			var v := m.duplicate(); v["promotion"] = promotion; out.append(v)
	else: out.append(m)

func _pseudo() -> Array:
	var out: Array = []
	for i in range(64):
		var p: String = board[i]
		if side(p) != turn: continue
		var x := i%8; var y := i/8; var t := p.to_lower()
		if t == "p":
			var d := 1 if turn=="w" else -1
			var ny := y+d
			if ny < 0 or ny > 7: continue
			if board[ny*8+x] == "":
				_add(out,i,ny*8+x)
				if y == (1 if turn=="w" else 6) and board[(y+d*2)*8+x] == "": _add(out,i,(y+d*2)*8+x)
			for nx in [x-1,x+1]:
				if nx < 0 or nx > 7: continue
				var target: int = ny*8+nx
				if side(board[target]) == enemy(turn): _add(out,i,target)
				elif target == ep and board[target-d*8] == ("p" if turn=="w" else "P"):
					_add(out,i,target,{"ep":true,"captured":board[target-d*8],"capture_square":target-d*8})
			continue
		var dirs: Array = []
		if t == "n": dirs = [Vector2i(1,2),Vector2i(2,1),Vector2i(-1,2),Vector2i(-2,1),Vector2i(1,-2),Vector2i(2,-1),Vector2i(-1,-2),Vector2i(-2,-1)]
		else:
			if t in ["b","q","k"]: dirs.append_array([Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)])
			if t in ["r","q","k"]: dirs.append_array([Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)])
		for d in dirs:
			var nx: int = x+d.x; var ny: int = y+d.y
			while nx>=0 and nx<8 and ny>=0 and ny<8:
				var target: int = ny*8+nx
				_add(out,i,target)
				if board[target] != "" or t in ["k","n"]: break
				nx += d.x; ny += d.y
		if t == "k" and i == (4 if turn=="w" else 60) and not in_check():
			var base := 0 if turn=="w" else 56
			var rook := "R" if turn=="w" else "r"
			if castling.contains("K" if turn=="w" else "k") and board[base+7]==rook and board[base+5]=="" and board[base+6]=="" and not attacked(base+5,enemy(turn)) and not attacked(base+6,enemy(turn)):
				_add(out,i,base+6,{"castle":true,"rook_from":base+7,"rook_to":base+5})
			if castling.contains("Q" if turn=="w" else "q") and board[base]==rook and board[base+1]=="" and board[base+2]=="" and board[base+3]=="" and not attacked(base+3,enemy(turn)) and not attacked(base+2,enemy(turn)):
				_add(out,i,base+2,{"castle":true,"rook_from":base,"rook_to":base+3})
	return out

func _snapshot() -> Dictionary:
	return {"board":board.duplicate(),"turn":turn,"castling":castling,"ep":ep,"halfmove":halfmove,"fullmove":fullmove}

func _restore(s: Dictionary) -> void:
	board=s.board; turn=s.turn; castling=s.castling; ep=s.ep; halfmove=s.halfmove; fullmove=s.fullmove

func _apply(m: Dictionary) -> void:
	var a: int=m.from; var b: int=m.to; var p: String=board[a]
	board[a]=""; board[b]=p
	if m.get("ep",false): board[m.capture_square]=""
	if m.has("promotion"): board[b]=str(m.promotion).to_upper() if turn=="w" else m.promotion
	if m.get("castle",false): board[m.rook_to]=board[m.rook_from]; board[m.rook_from]=""
	if p=="K": castling=castling.replace("K","").replace("Q","")
	if p=="k": castling=castling.replace("k","").replace("q","")
	for pair in [[0,"Q"],[7,"K"],[56,"q"],[63,"k"]]:
		if a==pair[0] or b==pair[0]: castling=castling.replace(pair[1],"")
	ep=(a+b)/2 if p.to_lower()=="p" and abs(b-a)==16 else -1
	halfmove=0 if p.to_lower()=="p" or m.captured!="" else halfmove+1
	if turn=="b": fullmove+=1
	turn=enemy(turn)

func legal_moves(from_square := -1) -> Array:
	var out: Array=[]; var original:=_snapshot(); var moving_side:=turn
	for m in _pseudo():
		if from_square>=0 and m.from!=from_square: continue
		_apply(m)
		if not in_check(moving_side): out.append(m)
		_restore(original.duplicate(true))
	return out

func play(a: int, b: int, promotion := "q") -> Dictionary:
	for m in legal_moves(a):
		if m.to!=b or (m.has("promotion") and m.promotion!=promotion): continue
		var snap:=_snapshot(); var record: Dictionary=m.duplicate(true)
		record["before"]=snap; _apply(m)
		repetitions[_position_key()]=int(repetitions.get(_position_key(),0))+1
		record["check"]=in_check(); record["result"]=outcome(); history.append(record)
		return record
	return {}

func undo() -> bool:
	if history.is_empty(): return false
	var key:=_position_key(); repetitions[key]=int(repetitions.get(key,1))-1
	var m: Dictionary=history.pop_back(); _restore(m.before); return true

func outcome() -> String:
	if legal_moves().is_empty(): return "checkmate" if in_check() else "stalemate"
	var material: Array=[]
	for i in range(64):
		var p: String=board[i]
		if p!="" and p.to_lower()!="k": material.append([p,i])
	if material.is_empty(): return "insufficient"
	if material.size()==1 and str(material[0][0]).to_lower() in ["b","n"]: return "insufficient"
	var bishops_only:=true; var colors: Array=[]
	for entry in material:
		if str(entry[0]).to_lower()!="b": bishops_only=false; break
		colors.append((int(entry[1])%8+int(entry[1])/8)%2)
	if bishops_only and colors.count(colors[0])==colors.size(): return "insufficient"
	if halfmove>=150: return "seventy_five_move"
	var reps:=int(repetitions.get(_position_key(),0))
	if reps>=5: return "fivefold"
	return ""

func claimable_draw() -> String:
	if halfmove>=100: return "fifty_move"
	if int(repetitions.get(_position_key(),0))>=3: return "threefold"
	return ""

func perft(depth: int) -> int:
	if depth==0: return 1
	var count:=0; var snap:=_snapshot()
	for m in legal_moves():
		_apply(m); count+=perft(depth-1); _restore(snap.duplicate(true))
	return count
