class_name Clock
extends RefCounted
## 도시 시간. 한국 시간 현실 시계 하나(16번 3번). 하루 경계 오전 5시, 월요일 정산·금요일 월급(data/numbers/time.json).
## 날짜는 기기 시계만 믿지 않는다: 공개 상태 generatedAt과 많이 다르면 그쪽에 맞춘다.
## dev_offset은 개발판 시험 단추(빨리 감기)로 앞당긴 초. 출시판에서는 늘 0.

static var server_offset: float = 0.0   # 공개 상태 시각 - 기기 시각(초)
static var dev_offset: float = 0.0      # 시험 단추로 앞당긴 초


static func cfg() -> Dictionary:
	return Data.dict("numbers/time")


static func real_now() -> float:
	return Time.get_unix_time_from_system() + server_offset


static func now() -> float:
	return real_now() + dev_offset


## 공개 상태 generatedAt(UTC, 예: 2026-12-15T04:39:29.204Z)으로 시계를 맞춘다.
static func sync_to(iso: String) -> void:
	var unix := iso_to_unix(iso)
	if unix <= 0.0:
		return
	var diff := unix - Time.get_unix_time_from_system()
	server_offset = diff if absf(diff) > float(cfg().get("trust_device_within_sec", 300)) else 0.0


static func iso_to_unix(iso: String) -> float:
	if iso.length() < 19:
		return 0.0
	return float(Time.get_unix_time_from_datetime_string(iso.substr(0, 19)))


## 한국 시각으로 옮긴 초(날짜 계산용).
static func local(unix: float) -> float:
	return unix + float(cfg().get("tz_offset_hours", 9)) * 3600.0


static func day_key(unix: float) -> int:
	var shifted := local(unix) - float(cfg().get("day_boundary_hour", 5)) * 3600.0
	return int(floor(shifted / 86400.0))


static func today() -> int:
	return day_key(now())


## 시험 단추로 넘긴 날 수(녹화 날씨를 고를 때).
static func dev_days() -> int:
	return today() - day_key(real_now())


## 그 날(day_key)이 시작하는 시각(유닉스 초, 한국 시각 오전 5시).
static func day_start(key: int) -> float:
	return key * 86400.0 + float(cfg().get("day_boundary_hour", 5)) * 3600.0 - float(cfg().get("tz_offset_hours", 9)) * 3600.0


## 그 날의 요일(0 일요일 ~ 6 토요일). 날은 오전 5시에 시작하므로 그 시각의 달력 요일.
static func weekday(key: int) -> int:
	return int(date_of(day_start(key)).get("weekday", 0))


## now 뒤에 오는 첫 "그 요일 오전 5시" 시각. wd가 -1이면 다음 날 오전 5시.
static func next_boundary(from: float, wd: int = -1) -> float:
	var k := day_key(from) + 1
	if wd >= 0:
		while weekday(k) != wd:
			k += 1
	return day_start(k)


static func date_of(unix: float) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(int(local(unix)))


static func season(unix: float) -> String:
	var months: Array = cfg().get("season_by_month", [])
	var m := int(date_of(unix).get("month", 1))
	return str(months[m - 1]) if months.size() >= 12 else ""


static func hhmm(unix: float) -> String:
	var d := date_of(unix)
	return "%02d:%02d" % [int(d.get("hour", 0)), int(d.get("minute", 0))]


static func wd_name(unix: float) -> String:
	var names: Array = Data.dict("text/ui_ko").get("weekday", [])
	var wd := int(date_of(unix).get("weekday", 0))
	return str(names[wd]) if wd < names.size() else ""


## "12/15 월" 모양.
static func short_date(unix: float) -> String:
	var d := date_of(unix)
	return Data.text("top.date", {"m": int(d.get("month", 1)), "d": int(d.get("day", 1)), "wd": wd_name(unix)})


## 남은 초 -> "3시간 12분", "45분".
static func span(sec: float) -> String:
	var m := int(ceil(maxf(0.0, sec) / 60.0))
	@warning_ignore("integer_division")
	var h := m / 60
	if h > 0:
		return Data.text("time.h_only", {"h": h}) if m % 60 == 0 else Data.text("time.hm", {"h": h, "m": m % 60})   # "1시간 0분" -> "1시간"
	return Data.text("time.m_only", {"m": m})


## "12월 15일 오후 2시 14분" 모양(시장 숫자 기준 시각). 빈 글이면 "".
static func stamp(iso: String) -> String:
	var unix := iso_to_unix(iso)
	return "" if unix <= 0.0 else when_text(unix, false)


## "내일 오전 7시 10분"(relative) 또는 "12월 15일 오후 2시 14분".
static func when_text(unix: float, relative: bool = true) -> String:
	var d := date_of(unix)
	var head := Data.text("time.date", {"m": int(d.get("month", 1)), "d": int(d.get("day", 1))})
	if relative:
		var ahead := int(floor(local(unix) / 86400.0)) - int(floor(local(now()) / 86400.0))
		if ahead == 0:
			head = Data.text("time.today")
		elif ahead == 1:
			head = Data.text("time.tomorrow")
		elif ahead > 1:
			head = Data.text("time.later")
		# 지난날(ahead < 0)은 날짜 그대로("12월 15일"), 2026-12-16 QA B3
	var h := int(d.get("hour", 0))
	var h12 := 12 if h % 12 == 0 else h % 12
	var s := "%s %s %s" % [head, Data.text("time.am") if h < 12 else Data.text("time.pm"), Data.text("time.hour", {"h": h12})]
	if int(d.get("minute", 0)) > 0:
		s += " " + Data.text("time.minute", {"m": int(d.get("minute", 0))})
	return s


## 지난 알림용 상대 시각: "지금", "5분 전", "3시간 전"(오늘), "어제", "12월 14일"(2026-12-16 휴대폰 1안 5-6).
static func ago_text(unix: float) -> String:
	var dt := now() - unix
	if dt < 60.0:
		return Data.text("time.now")
	if dt < 3600.0:
		return Data.text("time.min_ago", {"m": int(dt / 60.0)})
	var days := int(floor(local(now()) / 86400.0)) - int(floor(local(unix) / 86400.0))
	if days <= 0:
		return Data.text("time.hour_ago", {"h": int(dt / 3600.0)})
	if days == 1:
		return Data.text("time.yesterday")
	var d := date_of(unix)
	return Data.text("time.date", {"m": int(d.get("month", 1)), "d": int(d.get("day", 1))})
