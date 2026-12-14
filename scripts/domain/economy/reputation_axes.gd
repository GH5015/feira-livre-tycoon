class_name ReputationAxes
extends RefCounted
## REF-01: de onde vem a reputação. A satisfação de cada venda é uma soma de termos; aqui eles
## são separados em eixos (preço justo, frescor, atendimento) e guardados como média do dia e
## média móvel dos dias anteriores. A conta da reputação não muda: `terms` devolve o mesmo
## total que a venda sempre usou, na mesma ordem de operações.
## Estado na banca do jogador: day_stats["rep_axes"] (soma do dia) e stats["rep_axes"] (média móvel).

const AXES := ["preco", "frescor", "atendimento"]
const NAMES := {"preco": "Preço justo", "frescor": "Frescor", "atendimento": "Atendimento", "banca": "Banca"}
const LOST_TERM := -0.3   ## freguês que desistiu da fila ou da banca vazia conta como atendimento ruim
const EMA := 0.35


## Termos da satisfação de uma venda. `total` é exatamente a satisfação antes do corte em 0..1.
static func terms(ev: Dictionary, price: int, quality: float, qd: float, haggled: bool, wait_minutes: float, service_bonus: float, credit: int) -> Dictionary:
	var ref: int = int(ev.get("ref", price))
	var wtp: float = float(ev.get("wtp", price))
	var preco := (wtp - float(price)) / float(maxi(ref, 1)) * 0.6
	var frescor := (quality - qd) * 0.4
	var hag := 0.08 if haggled else 0.0
	var fiado := 0.1 if credit > 0 else 0.0
	var total := 0.55 + preco
	total += frescor
	total += hag
	total -= wait_minutes * 0.015
	total += service_bonus
	total += fiado
	return {"base": 0.55, "preco": preco, "frescor": frescor,
		"atendimento": hag - wait_minutes * 0.015 + service_bonus + fiado, "total": total}


static func record_sale(b: Business, t: Dictionary) -> void:
	if b == null or not b.is_player():
		return
	var d: Dictionary = b.day_stats.get("rep_axes", {})
	for k in AXES:
		d[k] = float(d.get(k, 0.0)) + float(t[k])
		d["n_" + k] = int(d.get("n_" + k, 0)) + 1
	b.day_stats["rep_axes"] = d


static func record_lost(b: Business) -> void:
	if b == null or not b.is_player():
		return
	var d: Dictionary = b.day_stats.get("rep_axes", {})
	d["atendimento"] = float(d.get("atendimento", 0.0)) + LOST_TERM
	d["n_atendimento"] = int(d.get("n_atendimento", 0)) + 1
	d["perdidos"] = int(d.get("perdidos", 0)) + 1
	b.day_stats["rep_axes"] = d


## Médias do dia por eixo ({} se ninguém comprou nem desistiu).
static func day_means(b: Business) -> Dictionary:
	var d: Dictionary = b.day_stats.get("rep_axes", {})
	var out := {}
	for k in AXES:
		var n := int(d.get("n_" + k, 0))
		if n > 0:
			out[k] = float(d[k]) / n
	return out


## Fechamento do dia: junta o dia à média móvel e guarda a frase do que mais pesou.
static func fold(b: Business) -> void:
	if b == null or not b.is_player():
		return
	var m := day_means(b)
	if m.is_empty():
		return
	var ema: Dictionary = b.stats.get("rep_axes", {})
	for k in m:
		ema[k] = float(m[k]) if not ema.has(k) else lerpf(float(ema[k]), float(m[k]), EMA)
	b.stats["rep_axes"] = ema
	b.stats["rep_pesou"] = heaviest_text(m, int((b.day_stats.get("rep_axes", {}) as Dictionary).get("perdidos", 0)))


## Nota 0–100 de cada eixo (50 = neutro), da média móvel, mais "banca" (melhorias, informativo).
static func scores(c: Campaign, b: Business) -> Dictionary:
	var ema: Dictionary = b.stats.get("rep_axes", {})
	var out := {}
	for k in AXES:
		out[k] = clampf(50.0 + float(ema.get(k, 0.0)) * 200.0, 0.0, 100.0)
	var ups: Array = c.cfg("upgrades", [])
	var have := 0
	for u in ups:
		if b.has_upgrade(str(u["id"])):
			have += 1
	out["banca"] = 100.0 * have / maxf(1.0, ups.size())
	return out


## "O que mais pesou hoje": o eixo mais negativo; se nenhum foi ruim, o que mais agradou.
static func heaviest_text(means: Dictionary, lost: int = 0) -> String:
	if means.is_empty():
		return ""
	var worst := ""
	var best := ""
	for k in AXES:
		if not means.has(k):
			continue
		if worst == "" or float(means[k]) < float(means[worst]):
			worst = k
		if best == "" or float(means[k]) > float(means[best]):
			best = k
	if float(means[worst]) < -0.02:
		match worst:
			"preco":
				return "Hoje o que mais pesou foi o preço: muita gente achou caro."
			"frescor":
				return "Hoje o que mais pesou foi o frescor: mercadoria abaixo do que o freguês queria."
			_:
				return "Hoje o que mais pesou foi o atendimento: %s." % ("%d desistiram da fila ou da banca vazia" % lost if lost > 0 else "espera demais na fila")
	match best:
		"preco":
			return "Hoje o preço justo foi o que mais agradou."
		"frescor":
			return "Hoje o frescor foi o que mais agradou."
	return "Hoje o atendimento foi o que mais agradou."
