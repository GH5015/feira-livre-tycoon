class_name ProductDef
extends RefCounted
## Definição estática de produto (TDD §9). Separada dos lotes em estoque.

var id: String
var name: String
var category: String
var unit: String
var base_price: int          ## preço de referência no varejo, em centavos
var base_quality: float
var shelf_life_minutes: int
var perishability: float
var weight: float            ## kg por unidade de venda
var temperature: String
var cold_benefit: bool       ## se beneficia de caixa térmica
var peak_months: Array[int] = []
var demand: float            ## popularidade relativa
var elasticity: float        ## sensibilidade da quantidade ao preço
var substitution_group: String
var origin: String
var pack: int                ## unidades por caixa no atacado
var color: Color


static func from_dict(d: Dictionary) -> ProductDef:
	var p := ProductDef.new()
	p.id = str(d["id"])
	p.name = str(d["name"])
	p.category = str(d["category"])
	p.unit = str(d["unit"])
	p.base_price = int(d["base_price"])
	p.base_quality = float(d.get("base_quality", 0.7))
	p.shelf_life_minutes = int(float(d.get("shelf_life_days", 5)) * 1440.0)
	p.perishability = float(d.get("perishability", 0.5))
	p.weight = float(d.get("weight", 1.0))
	p.temperature = str(d.get("temperature", "ambiente"))
	p.cold_benefit = bool(d.get("cold_benefit", false))
	for m in d.get("peak_months", []):
		p.peak_months.append(int(m))
	p.demand = float(d.get("demand", 1.0))
	p.elasticity = float(d.get("elasticity", 1.0))
	p.substitution_group = str(d.get("substitution_group", p.id))
	p.origin = str(d.get("origin", ""))
	p.pack = int(d.get("pack", 10))
	p.color = Color.html(str(d.get("color", "#cccccc")))
	return p


func is_peak(month: int) -> bool:
	return peak_months.has(month)


## Fator sazonal sobre preço de atacado (safra barateia, entressafra encarece).
func season_price_factor(month: int) -> float:
	if peak_months.size() >= 12:
		return 1.0
	return 0.85 if is_peak(month) else 1.15


func season_supply_factor(month: int) -> float:
	if peak_months.size() >= 12:
		return 1.0
	return 1.3 if is_peak(month) else 0.85
