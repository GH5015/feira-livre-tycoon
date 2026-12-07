class_name Money
extends RefCounted
## Valores monetários são sempre inteiros em centavos (precisão controlada, TDD §28).


static func fmt(cents: int) -> String:
	var neg := cents < 0
	var c: int = absi(cents)
	var reais: int = c / 100
	var cent: int = c % 100
	var s := str(reais)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if neg else "") + "R$ " + out + "," + ("%02d" % cent)


static func round_to(cents: int, step: int = 10) -> int:
	return int(round(float(cents) / float(step))) * step


static func pct(v: float, decimals: int = 1) -> String:
	var fmt_str := "%." + str(decimals) + "f%%"
	return fmt_str % (v * 100.0)
