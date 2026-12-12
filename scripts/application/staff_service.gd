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
