class_name StaffService
extends RefCounted
## Mercado de trabalho da feira (GD-02): toda semana chegam candidatos novos, com atributos
## sorteados e diária que acompanha o que eles sabem fazer. Quem não foi contratado vai embora.

const FIRST := ["Neide", "Jair", "Simone", "Edson", "Patrícia", "Valdir", "Luana", "Marcos", "Cleide", "Wesley",
	"Rosângela", "Davi", "Josefa", "Ivan", "Tainá", "Gilberto", "Raquel", "Nilton", "Sueli", "Caio"]
const BIOS := {
	"atendimento": ["Sabe o nome de todo freguês depois da segunda compra.", "Conversa boa, convence até quem só veio olhar.", "Trabalhou em quitanda de bairro; trata cliente como visita."],
	"velocidade": ["Pesa, embala e dá o troco num piscar de olhos.", "Veio da carga e descarga da CEASA: não para quieto.", "Ligeiro na balança, ainda meio seco com o freguês."],
	"confiabilidade": ["Nunca faltou num emprego. Chega antes do caminhão.", "Mora a duas quadras da feira. Pontual como relógio.", "Calmo, cuidadoso, não perde um centavo do caixa."],
}
const PER_WEEK := 2


## Na abertura do dia 1 e a cada 7 dias: vão-se os candidatos gerados não contratados, chegam novos.
static func weekly(c: Campaign) -> void:
	if (c.day() - 1) % 7 != 0:
		return
	for id in c.employees.keys():
		var e: Employee = c.employees[id]
		if e.generated and not e.is_hired():
			c.employees.erase(id)
	var rng := c.stream("candidatos")
	for i in range(PER_WEEK):
		var e := generate(c, rng)
		c.employees[e.id] = e
	c.emit("CANDIDATES_ARRIVED", {"count": PER_WEEK})


static func generate(c: Campaign, rng: RandomNumberGenerator) -> Employee:
	var e := Employee.new()
	e.id = c.new_id("cand")
	e.generated = true
	e.name = FIRST[rng.randi() % FIRST.size()]
	e.age = rng.randi_range(17, 63)
	e.role = "vendedor" if e.age >= 21 else "ajudante"
	e.atendimento = snappedf(rng.randf_range(0.3, 0.95), 0.01)
	e.velocidade = snappedf(rng.randf_range(0.3, 0.95), 0.01)
	e.confiabilidade = snappedf(rng.randf_range(0.5, 0.97), 0.01)
	var best := "atendimento"
	for k in ["velocidade", "confiabilidade"]:
		if float(e.get(k)) > float(e.get(best)):
			best = k
	var bios: Array = BIOS[best]
	e.bio = bios[rng.randi() % bios.size()]
	e.salary = salary_for(e)
	return e


## Diária de mercado: cerca de R$ 30 para o iniciante, até ~R$ 90 para o craque.
static func salary_for(e: Employee) -> int:
	var skill := e.atendimento * 0.4 + e.velocidade * 0.35 + e.confiabilidade * 0.25
	return Money.round_to(int(3000 + maxf(0.0, skill - 0.3) * 9000), 100)


# ------------------------------------------------------------------ assédio do Vértice (REF-24)
## Com o Vértice na feira, de vez em quando ele oferece mais dinheiro a um ajudante seu que já
## trabalhou ao menos 5 dias. O ajudante avisa e espera a resposta até o fim do dia:
##   "cobrir"  → passa a ganhar a oferta (e não recebe outra) e fica mais satisfeito;
##   "recusar" → fica ou vai, conforme confiabilidade e satisfação;
##   sem resposta até o fim do dia → vai embora para o Vértice.
const POACH_MIN_DAYS := 5
const POACH_GAP := 10          ## dias entre uma proposta e outra
const POACH_CHANCE := 0.35
const POACH_RAISE := 1.3


static func poach_check(c: Campaign) -> void:
	var v := c.get_business("vertice")
	if v == null or not v.active or not v.is_open or not c.flags.get("poach", {}).is_empty():
		return
	if c.day() - int(c.flags.get("poach_last_day", -999)) < POACH_GAP:
		return
	# A oferta é 30% acima do valor de mercado do ajudante (não da diária atual): quem já ganha
	# isso não recebe proposta, e cobrir uma vez não vira aumento sem fim.
	var best: Employee = null
	for e in c.hired_by(c.player_business_id):
		# só quem trabalha na banca principal, ao lado do Vértice (não o da segunda banca)
		if e.assignment == "" and e.days_worked >= POACH_MIN_DAYS and e.salary < poach_offer(e) and (best == null or salary_for(e) > salary_for(best)):
			best = e
	if best == null:
		return
	var rng := c.stream("assedio")
	if rng.randf() >= POACH_CHANCE:
		return
	var offer := poach_offer(best)
	c.flags["poach"] = {"employee_id": best.id, "offer": offer, "day": c.day()}
	c.flags["poach_last_day"] = c.day()
	VerticeDefense.note(c, "assedio")
	c.emit("STAFF_POACH", {"employee_id": best.id, "name": best.name, "offer": offer, "salary": best.salary})


static func poach_offer(e: Employee) -> int:
	return Money.round_to(int(salary_for(e) * POACH_RAISE), 100)


## Resposta do jogador. Devolve {ok, stays, line}.
static func answer_poach(c: Campaign, choice: String) -> Dictionary:
	var p: Dictionary = c.flags.get("poach", {})
	if p.is_empty():
		return {"ok": false}
	var e: Employee = c.employees.get(str(p["employee_id"]))
	c.flags.erase("poach")
	if e == null or e.employer_id != c.player_business_id:
		return {"ok": false}
	var stays := true
	var line := ""
	match choice:
		"cobrir":
			e.salary = int(p["offer"])
			e.satisfaction = clampf(e.satisfaction + 0.15, 0.0, 1.0)
			line = "Fechado! Aqui eu fico. O Augusto que procure outro."
		"recusar":
			var keep := e.confiabilidade * 0.5 + e.satisfaction * 0.5
			stays = c.stream("assedio").randf() < keep
			if stays:
				e.satisfaction = clampf(e.satisfaction - 0.1, 0.0, 1.0)
				line = "Tá bom... dinheiro não é tudo. Fico, mas não esquece de mim, viu?"
			else:
				line = "Desculpa, mas não dá pra recusar. Amanhã começo no Vértice."
		_:
			stays = false
			line = "Esperei a resposta o dia todo... Aceitei a proposta do Vértice."
	if not stays:
		e.employer_id = ""
		e.assignment = ""
		c.emit("EMPLOYEE_DISMISSED", {"business_id": c.player_business_id, "employee_id": e.id, "name": e.name, "reason": "foi trabalhar no Vértice"})
	c.emit("STAFF_POACH_RESOLVED", {"employee_id": e.id, "name": e.name, "choice": choice, "stays": stays, "line": line})
	return {"ok": true, "stays": stays, "line": line}


## Fim do dia: proposta sem resposta vira saída.
static func poach_expire(c: Campaign) -> void:
	var p: Dictionary = c.flags.get("poach", {})
	if not p.is_empty() and c.day() >= int(p.get("day", 0)):
		answer_poach(c, "sem_resposta")
