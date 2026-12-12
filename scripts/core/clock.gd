class_name Clock
extends RefCounted
## Utilitários de calendário. A unidade interna é o minuto simulado absoluto (TDD §6.2).

const MINUTES_PER_DAY := 1440
const REAL_SECONDS_PER_MINUTE := 0.6   ## a 1x, 1 minuto do jogo = 0,6 s reais
const WEEKDAYS := ["Domingo", "Segunda", "Terça", "Quarta", "Quinta", "Sexta", "Sábado"]
const MONTHS := ["", "jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]
const MONTH_DAYS := [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]


static func day_of(now: int) -> int:
	return now / MINUTES_PER_DAY + 1


static func minute_of_day(now: int) -> int:
	return now % MINUTES_PER_DAY


static func day_start(day: int) -> int:
	return (day - 1) * MINUTES_PER_DAY


static func hhmm(minute_of_day_value: int) -> String:
	var m: int = minute_of_day_value % MINUTES_PER_DAY
	return "%02d:%02d" % [m / 60, m % 60]


## Data no calendário a partir do mês/ano iniciais (campanha começa na terça-feira, 1º de dezembro de 2026).
static func calendar(day: int, start_month: int, start_year: int) -> Dictionary:
	var d := day
	var month := start_month
	var year := start_year
	while d > MONTH_DAYS[month]:
		d -= MONTH_DAYS[month]
		month += 1
		if month > 12:
			month = 1
			year += 1
	return {"day": d, "month": month, "year": year, "weekday": WEEKDAYS[(day + 1) % 7]}


static func date_label(day: int, start_month: int, start_year: int) -> String:
	var c := calendar(day, start_month, start_year)
	return "%s, %d/%s" % [c["weekday"], c["day"], MONTHS[c["month"]]]


static func duration(minutes: int) -> String:
	if minutes < 0:
		return "vencido"
	if minutes >= MINUTES_PER_DAY:
		return "%dd %dh" % [minutes / MINUTES_PER_DAY, (minutes % MINUTES_PER_DAY) / 60]
	return "%dh%02d" % [minutes / 60, minutes % 60]
