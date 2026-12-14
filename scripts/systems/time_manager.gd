extends Node
## 时间系统：年/月/日/星期、六个时段、天气。
## 时间以「当天经过的分钟数」表示，可超过 24:00（深夜），睡觉后进入下一天。

signal time_changed
signal slot_changed(slot: String)
signal day_started(day_index: int)
signal exhausted

const SLOTS := ["morning", "forenoon", "afternoon", "dusk", "evening", "late_night"]
const SLOT_NAMES := {
	"morning": "早晨", "forenoon": "上午", "afternoon": "下午",
	"dusk": "傍晚", "evening": "晚上", "late_night": "深夜",
}
const WEEKDAY_NAMES := ["", "周一", "周二", "周三", "周四", "周五", "周六", "周日"]
const WEATHER_NAMES := {"sunny": "晴", "cloudy": "多云", "rain": "雨", "snow": "雪"}
const DAY_START := 7 * 60
const HARD_LIMIT := 27 * 60   ## 凌晨 3 点，超过则强制睡眠

var year := 2026
var month := 4
var day := 1
var minutes := DAY_START
var day_index := 1
var weather := "sunny"
var rng := RandomNumberGenerator.new()


func new_game() -> void:
	var s: Dictionary = DataDB.config.get("start", {})
	year = int(s.get("year", 2026))
	month = int(s.get("month", 4))
	day = int(s.get("day", 1))
	minutes = DAY_START
	day_index = 1
	rng.randomize()
	weather = str(s.get("weather", "sunny"))
	time_changed.emit()


# ---------------------------------------------------------------- 查询

static func slot_for_minutes(m: int) -> String:
	var h := m / 60
	if h >= 23 or h < 6:
		return "late_night"
	if h < 9:
		return "morning"
	if h < 12:
		return "forenoon"
	if h < 17:
		return "afternoon"
	if h < 19:
		return "dusk"
	return "evening"


func get_slot() -> String:
	return slot_for_minutes(minutes)


func slot_name(slot: String = "") -> String:
	return SLOT_NAMES.get(slot if slot != "" else get_slot(), "")


func hour() -> int:
	return (minutes / 60) % 24


func weekday() -> int:
	return weekday_of(year, month, day)


## 1 = 周一 … 7 = 周日
static func weekday_of(y: int, m: int, d: int) -> int:
	var t := [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]
	var yy := y
	if m < 3:
		yy -= 1
	var w := (yy + yy / 4 - yy / 100 + yy / 400 + int(t[m - 1]) + d) % 7
	return 7 if w == 0 else w


static func is_leap(y: int) -> bool:
	return (y % 4 == 0 and y % 100 != 0) or y % 400 == 0


static func days_in_month(y: int, m: int) -> int:
	match m:
		2:
			return 29 if is_leap(y) else 28
		4, 6, 9, 11:
			return 30
	return 31


static func make_key(y: int, m: int, d: int) -> String:
	return "%04d-%02d-%02d" % [y, m, d]


func date_key() -> String:
	return make_key(year, month, day)


## 返回 n 天后的日期 {year, month, day}
func date_after(n: int) -> Dictionary:
	var y := year
	var m := month
	var d := day
	for i in n:
		d += 1
		if d > days_in_month(y, m):
			d = 1
			m += 1
			if m > 12:
				m = 1
				y += 1
	return {"year": y, "month": m, "day": d}


func season() -> String:
	if month >= 3 and month <= 5:
		return "spring"
	if month >= 6 and month <= 8:
		return "summer"
	if month >= 9 and month <= 11:
		return "autumn"
	return "winter"


func date_text(with_year := false) -> String:
	var s := "%d月%d日 %s" % [month, day, WEEKDAY_NAMES[weekday()]]
	return ("%d年" % year + s) if with_year else s


func time_text() -> String:
	return "%02d:%02d" % [hour(), minutes % 60]


func weather_name() -> String:
	return WEATHER_NAMES.get(weather, weather)


func remaining_minutes() -> int:
	return HARD_LIMIT - minutes


func can_spend(mins: int) -> bool:
	return minutes + mins <= HARD_LIMIT


# ---------------------------------------------------------------- 推进

func advance(mins: int) -> void:
	if mins <= 0:
		return
	var old := get_slot()
	minutes += mins
	time_changed.emit()
	var ns := get_slot()
	if ns != old:
		slot_changed.emit(ns)
	if minutes >= HARD_LIMIT:
		exhausted.emit()


func next_day() -> void:
	day += 1
	if day > days_in_month(year, month):
		day = 1
		month += 1
		if month > 12:
			month = 1
			year += 1
	day_index += 1
	minutes = DAY_START
	roll_weather()
	time_changed.emit()
	day_started.emit(day_index)


func roll_weather() -> void:
	var table: Dictionary = DataDB.config.get("weather", {}).get(season(), {"sunny": 5, "cloudy": 3, "rain": 2})
	var total := 0
	for k in table:
		total += int(table[k])
	if total <= 0:
		weather = "sunny"
		return
	var r := rng.randi_range(1, total)
	for k in table:
		r -= int(table[k])
		if r <= 0:
			weather = str(k)
			return


func to_dict() -> Dictionary:
	return {
		"year": year, "month": month, "day": day, "minutes": minutes,
		"day_index": day_index, "weather": weather,
		"rng_seed": str(rng.seed), "rng_state": str(rng.state),
	}


func from_dict(d: Dictionary) -> void:
	year = int(d.get("year", 2026))
	month = int(d.get("month", 4))
	day = int(d.get("day", 1))
	minutes = int(d.get("minutes", DAY_START))
	day_index = int(d.get("day_index", 1))
	weather = str(d.get("weather", "sunny"))
	if d.has("rng_seed"):
		rng.seed = int(str(d["rng_seed"]))
	if d.has("rng_state"):
		rng.state = int(str(d["rng_state"]))
	time_changed.emit()


# ---------------------------------------------------------------- 随机工具

func pick(arr: Variant) -> Variant:
	if arr is Array and arr.size() > 0:
		return arr[rng.randi_range(0, arr.size() - 1)]
	if arr is String:
		return arr
	return ""
