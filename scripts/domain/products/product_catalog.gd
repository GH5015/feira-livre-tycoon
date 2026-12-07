class_name ProductCatalog
extends RefCounted
## Catálogo de produtos carregado de dados externos.

const CATEGORY_NAMES := {
	"frutas": "Frutas",
	"verduras": "Verduras",
	"legumes": "Legumes",
	"graos": "Temperos e Grãos",
	"laticinios": "Laticínios e Ovos",
}

var products: Dictionary = {}   ## id -> ProductDef
var order: Array[String] = []


static func from_array(arr: Array) -> ProductCatalog:
	var c := ProductCatalog.new()
	for d in arr:
		var p := ProductDef.from_dict(d)
		c.products[p.id] = p
		c.order.append(p.id)
	return c


static func load_default() -> ProductCatalog:
	var data: Variant = DataLoader.load_json("res://data/products/products.json")
	return from_array(data if data is Array else [])


func get_product(id: String) -> ProductDef:
	return products.get(id) as ProductDef


func has(id: String) -> bool:
	return products.has(id)


func all() -> Array:
	var out: Array = []
	for id in order:
		out.append(products[id])
	return out


func by_category(category: String) -> Array:
	return all().filter(func(p: ProductDef) -> bool: return p.category == category)


static func category_name(category: String) -> String:
	return str(CATEGORY_NAMES.get(category, category))
