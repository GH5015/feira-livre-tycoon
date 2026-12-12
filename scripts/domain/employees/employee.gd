class_name Employee
extends RefCounted
## Funcionário (TDD §16).

var id: String
var name: String
var role: String
var age: int
var bio: String
var atendimento: float
var velocidade: float
var confiabilidade: float
var salary: int                ## centavos por dia trabalhado
var employer_id: String = ""
var present_today: bool = true
var satisfaction: float = 0.7
var days_worked: int = 0
var hired_day: int = -1
var assignment := ""           ## "" = banca principal; "banca2" = segunda banca (GD-01b)
var generated := false         ## candidato sorteado pelo jogo (GD-02): vai inteiro no save


static func from_dict(d: Dictionary) -> Employee:
	var e := Employee.new()
	e.id = str(d["id"])
	e.name = str(d["name"])
	e.role = str(d.get("role", "vendedor"))
	e.age = int(d.get("age", 30))
	e.bio = str(d.get("bio", ""))
	e.atendimento = float(d.get("atendimento", 0.5))
	e.velocidade = float(d.get("velocidade", 0.5))
	e.confiabilidade = float(d.get("confiabilidade", 0.8))
	e.salary = int(d.get("salary", 5000))
	e.employer_id = str(d.get("employer_id", ""))
	e.present_today = bool(d.get("present_today", true))
	e.satisfaction = float(d.get("satisfaction", 0.7))
	e.days_worked = int(d.get("days_worked", 0))
	e.hired_day = int(d.get("hired_day", -1))
	e.generated = bool(d.get("generated", false))
	e.assignment = str(d.get("assignment", ""))
	return e


## Só o que muda durante a campanha; nome, atributos e salário vêm de res://data (TEC-08).
func to_state() -> Dictionary:
	return {"employer_id": employer_id, "present_today": present_today, "satisfaction": satisfaction,
		"days_worked": days_worked, "hired_day": hired_day, "assignment": assignment}


func apply_state(st: Dictionary) -> void:
	employer_id = str(st.get("employer_id", employer_id))
	present_today = bool(st.get("present_today", present_today))
	satisfaction = float(st.get("satisfaction", satisfaction))
	days_worked = int(st.get("days_worked", days_worked))
	hired_day = int(st.get("hired_day", hired_day))
	assignment = str(st.get("assignment", assignment))


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "role": role, "age": age, "bio": bio,
		"atendimento": atendimento, "velocidade": velocidade, "confiabilidade": confiabilidade,
		"salary": salary, "employer_id": employer_id, "present_today": present_today,
		"satisfaction": satisfaction, "days_worked": days_worked, "hired_day": hired_day,
		"generated": generated, "assignment": assignment,
	}


func is_hired() -> bool:
	return employer_id != ""


## Fator multiplicador do tempo de atendimento (mais veloz = menor).
func service_factor() -> float:
	return lerpf(1.35, 0.7, velocidade)


## Chance de faltar num dia (absenteísmo), piora com insatisfação.
func absence_chance() -> float:
	return clampf((1.0 - confiabilidade) * 0.35 + (0.5 - satisfaction) * 0.1, 0.0, 0.5)
