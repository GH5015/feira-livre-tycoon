class_name StallQueue
extends RefCounted
## Fila e atendimento de uma barraca, minuto a minuto (QA-01). Usada pela barraca visível
## (StallView) e pela simulação sem tela (FeiraSim): as duas atendem com as mesmas regras.
##
## Os fregueses podem ser qualquer objeto com:
##   is_haggling() -> bool          (pechinchando: o atendimento fica parado)
##   on_service_started() -> void
##   on_served(by: String, emp_id: String) -> void  (by: "player", "employee" ou "owner")

const MAX_QUEUE := 6
const PATIENCE_ATTENDED := 14      ## minutos na fila com alguém atendendo
const PATIENCE_UNATTENDED := 5     ## minutos na fila com a banca sem ninguém

var business_id := ""
var queue: Array = []              ## fregueses esperando
var serving: Array = []            ## [{agent, remaining, by, emp}]


func _init(bid: String = "") -> void:
	business_id = bid


func can_enqueue() -> bool:
	return queue.size() < MAX_QUEUE


func enqueue(agent: Object) -> void:
	queue.append(agent)


func remove(agent: Object) -> void:
	queue.erase(agent)
	for s in serving.duplicate():
		if s["agent"] == agent:
			serving.erase(s)


func length() -> int:
	return queue.size() + serving.size()


func clear() -> void:
	queue.clear()
	serving.clear()


static func patience(unattended: bool) -> int:
	return PATIENCE_UNATTENDED if unattended else PATIENCE_ATTENDED


## Avança um minuto: conclui atendimentos e chama os próximos da fila.
## `player_attending`: o jogador está perto da própria banca.
func tick(c: Campaign, player_attending: bool) -> void:
	for s in serving.duplicate():
		var a: Object = s["agent"]
		if not is_instance_valid(a):
			serving.erase(s)
			continue
		if a.is_haggling():
			continue
		s["remaining"] = float(s["remaining"]) - 1.0
		if float(s["remaining"]) <= 0.0:
			serving.erase(s)
			a.on_served(str(s["by"]), str(s.get("emp", "")))
	var b := c.get_business(business_id)
	if b == null:
		return
	var cap := attendants(c, b, player_attending)
	while serving.size() < cap and not queue.is_empty():
		var a: Object = queue.pop_front()
		if not is_instance_valid(a):
			continue
		var by := "owner"
		if b.is_player():
			var player_busy := false
			for s in serving:
				if s["by"] == "player":
					player_busy = true
			by = "player" if (player_attending and not player_busy) else "employee"
		var emp: Employee = null
		if by == "employee":
			var busy: Array = []
			for s in serving:
				busy.append(str(s.get("emp", "")))
			emp = free_employee(c, b, busy)
		serving.append({"agent": a, "remaining": service_minutes(c, b, by, emp), "by": by, "emp": emp.id if emp else ""})
		a.on_service_started()
		if by == "player":
			c.player["energy"] = maxf(0.0, float(c.player.get("energy", 100.0)) - 0.4)


# ------------------------------------------------------------ regras de atendimento

static func present_employees(c: Campaign, b: Business) -> Array[Employee]:
	var out: Array[Employee] = []
	if b == null or c == null:
		return out
	for e in c.hired_by(b.id):
		if e.present_today and e.assignment == "":
			out.append(e)
	return out


## Quantos atendem agora: jogador (se perto) + ajudantes presentes; IA: 1, ou 2 com balança.
static func attendants(c: Campaign, b: Business, player_attending: bool) -> int:
	if b == null or not b.active or not b.is_open or not c.is_feira_open():
		return 0
	if b.is_player():
		return (1 if player_attending else 0) + present_employees(c, b).size()
	return 2 if b.has_upgrade("balanca") else 1


## Minutos de atendimento. Para "employee", usa a velocidade de quem atende (`emp`);
## sem `emp`, a do ajudante presente mais rápido.
static func service_minutes(c: Campaign, b: Business, by: String, emp: Employee = null) -> float:
	var m := float(c.cfg("service_minutes", 2.5))
	if b and b.has_upgrade("balanca"):
		m *= 0.65
	if by == "employee":
		if emp == null:
			emp = free_employee(c, b, [])
		if emp:
			m *= emp.service_factor()
	return m


## Ajudante presente mais rápido que não está atendendo ninguém (ou o mais rápido de todos).
static func free_employee(c: Campaign, b: Business, busy_ids: Array) -> Employee:
	var best: Employee = null
	var best_any: Employee = null
	for e in present_employees(c, b):
		if best_any == null or e.service_factor() < best_any.service_factor():
			best_any = e
		if busy_ids.has(e.id):
			continue
		if best == null or e.service_factor() < best.service_factor():
			best = e
	return best if best else best_any
