extends Node
## 对话运行器（Autoload: DialogueManager）——只负责逻辑，UI 通过信号显示。
##
## 对话脚本是一个命令数组，每条命令是一个字典：
##   {"who":"xiaoyu","expr":"smile","text":"……","voice":"xiaoyu/xy_v01"}   台词（无 who 为旁白，who=player 为主角）
##   {"choice":[{"text":"…","if":{条件},"effects":[…],"goto":"标签"}]}      多选项
##   {"label":"a"} / {"goto":"a"} / {"if":{条件},"goto":"a","else":"b"}      跳转与条件分支
##   {"effects":[…]}                                                        属性/关系变化
##   {"bg":"cafe"} {"show":"xiaoyu","expr":"smile","pos":"left"} {"hide":"xiaoyu"|"all"}
##   {"cg":"xy_cg_umbrella"} {"cg":""} {"bgm":"romance"} {"sfx":"door"} {"video":"id"} {"wait":0.8}
##   {"end":true}
## 未认识的角色第一次 show 时会先播放人物登场演出（CharacterIntro）；"intro":false 关闭，"intro":true 强制播放。
## 任意命令都可以带 "if" 条件，不满足时跳过（有 "else" 则跳到 else 标签）。

signal started(dialogue_id: String)
signal line(data: Dictionary)
signal choices(options: Array)
signal command(cmd: Dictionary)
signal finished(dialogue_id: String, ctx: Dictionary)

const MAX_HISTORY := 300
const BLOCKING := ["wait", "video"]
const STAGE_KEYS := ["bg", "show", "hide", "cg", "bgm", "stop_bgm", "sfx", "video", "wait", "flash", "shake"]

var active := false
## 测试用：为 true 时 start 立即执行而不是延迟到下一帧
var sync_mode := false
var replay := false
var dialogue_id := ""
var ctx: Dictionary = {}
var history: Array = []
var _script: Array = []
var _pc := 0
var _labels: Dictionary = {}
var _pending: Array = []
## 正在等待 UI 播完人物登场演出（演出结束后 UI 仅在此为 true 时调用 next，避免与外部推进重复）
var intro_pending := false
var _intro_seen: Dictionary = {}


func start(id: String, context: Dictionary = {}) -> bool:
	var data := DataDB.get_dialogue(id)
	if data.is_empty():
		push_warning("对话不存在: %s" % id)
		return false
	return start_script(data, id, context)


func start_script(data: Array, id: String = "inline", context: Dictionary = {}) -> bool:
	if active:
		push_warning("已有对话在进行中，忽略: %s" % id)
		return false
	_script = data
	_pc = 0
	_pending = []
	intro_pending = false
	_intro_seen.clear()
	dialogue_id = id
	ctx = context
	replay = bool(context.get("replay", false))
	_labels.clear()
	for i in data.size():
		var c = data[i]
		if c is Dictionary and c.has("label"):
			_labels[str(c["label"])] = i
	active = true
	started.emit(id)
	if sync_mode:
		_step()
	else:
		_step.call_deferred()
	return true


func has_pending_choices() -> bool:
	return _pending.size() > 0


func pending_choices() -> Array:
	return _pending.duplicate()


## UI 在当前台词显示完毕、玩家点击后调用
func next() -> void:
	if not active or _pending.size() > 0:
		return
	intro_pending = false
	_step()


func choose(index: int) -> void:
	if index < 0 or index >= _pending.size():
		return
	var opt: Dictionary = _pending[index]
	_pending = []
	_add_history("", "→ " + _subst(str(opt.get("text", ""))), Color("ffd27a"))
	if not replay:
		Fx.apply(opt.get("effects", []))
	if opt.has("goto"):
		_jump(str(opt["goto"]))
	_step()


## 立即结束（例如退出到标题）
func abort() -> void:
	if not active:
		return
	active = false
	_pending = []
	_script = []


func _jump(label: String) -> void:
	if _labels.has(label):
		_pc = int(_labels[label]) + 1
	else:
		push_warning("对话 %s 中找不到标签 %s" % [dialogue_id, label])
		_pc = _script.size()


func _step() -> void:
	while active:
		if _pc >= _script.size():
			_finish()
			return
		var c = _script[_pc]
		_pc += 1
		if not (c is Dictionary):
			continue
		if c.has("if") and not Cond.check(c["if"]):
			if c.has("else"):
				_jump(str(c["else"]))
			continue
		if c.has("label"):
			continue
		if c.has("end"):
			_finish()
			return
		if c.has("effects"):
			if not replay:
				Fx.apply(c["effects"])
		var is_stage := false
		for k in STAGE_KEYS:
			if c.has(k):
				is_stage = true
				break
		if is_stage:
			if c.has("cg") and str(c["cg"]) != "":
				Gallery.unlock_cg(str(c["cg"]))
			if c.has("video") and not replay:
				Gallery.unlock_video(str(c["video"]))
			if _wants_intro(c):
				_intro_seen[str(c["show"])] = true
				var ic: Dictionary = c.duplicate()
				ic["intro"] = true
				intro_pending = true
				command.emit(ic)
				return   # 等待 UI 播完演出后调用 next()
			command.emit(c)
			for b in BLOCKING:
				if c.has(b):
					return   # 等待 UI 调用 next()
		if c.has("choice"):
			var opts: Array = []
			_pending = []
			for o in c["choice"]:
				if not (o is Dictionary):
					continue
				var ok := Cond.check(o.get("if", {}))
				if not ok and not o.get("show_locked", false):
					continue
				_pending.append(o)
				opts.append({"text": _subst(str(o.get("text", ""))), "index": _pending.size() - 1, "enabled": ok})
			if opts.is_empty():
				continue
			choices.emit(opts)
			return
		if c.has("text"):
			_emit_line(c)
			return
		if c.has("goto"):
			_jump(str(c["goto"]))
			continue


## 人物首次登场：未认识的角色在本段对话里第一次 show（回放、设置关闭时不播）
func _wants_intro(c: Dictionary) -> bool:
	if not c.has("show"):
		return false
	var id := str(c["show"])
	if not DataDB.characters.has(id):
		return false
	if c.has("intro"):
		return bool(c["intro"])
	if replay or not Settings.char_intro:
		return false
	return not Characters.is_met(id) and not _intro_seen.has(id)


func _emit_line(c: Dictionary) -> void:
	var who := str(c.get("who", ""))
	var nm := str(c.get("name", ""))
	var col := Color("f4f1f8")
	if nm == "" and who != "":
		nm = DataDB.char_name(who)
	if who == "player":
		col = Color("7ac8ff")
	elif DataDB.characters.has(who):
		col = Characters.color(who)
	var d := {
		"who": who, "name": nm, "text": _subst(str(c.get("text", ""))),
		"expr": str(c.get("expr", "")), "voice": str(c.get("voice", "")), "color": col,
	}
	_add_history(nm, d["text"], col)
	line.emit(d)


func _add_history(nm: String, text: String, col: Color) -> void:
	history.append({"name": nm, "text": text, "color": col})
	if history.size() > MAX_HISTORY:
		history.pop_front()


func _subst(s: String) -> String:
	s = s.replace("{player}", GameState.player_name)
	if s.contains("{name:"):
		for id in DataDB.characters:
			s = s.replace("{name:%s}" % id, DataDB.char_name(id))
	return s


func _finish() -> void:
	if not active:
		return
	active = false
	_pending = []
	var id := dialogue_id
	var c := ctx
	finished.emit(id, c)
