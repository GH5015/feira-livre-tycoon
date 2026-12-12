class_name FeiraLayout
extends RefCounted
## Geografia da feira da Vila Esperança, compartilhada pelo mundo visível e pela simulação
## sem tela (QA-01): pontos das barracas, corredor, entradas e velocidade de caminhada.

## Pontos de barraca na Rua das Palmeiras. Fileira de cima (freguês embaixo) e de baixo.
const SPOTS := {
	"top_1": Vector2(1450, 850), "top_2": Vector2(1750, 850), "top_3": Vector2(2050, 850),
	"top_4": Vector2(2350, 850), "top_5": Vector2(2650, 850), "top_6": Vector2(2950, 850),
	"bot_1": Vector2(1600, 1190), "bot_2": Vector2(1900, 1190), "bot_3": Vector2(2200, 1190),
	"bot_4": Vector2(2500, 1190), "bot_5": Vector2(2800, 1190),
}
const BUSINESS_SPOTS := {"seu_jorge": "top_2", "banca_cida": "top_3", "emporio_fatima": "top_4", "vertice": "bot_3"}
const STALL_DEPTH := 126.0
const LANE_Y := 1000.0
const ENTRANCES := [1250.0, 3260.0]    ## x das duas pontas da rua
const ENTRY_STEP := 140.0              ## quanto o freguês anda para dentro antes de escolher
const WALK_SPEED := 95.0               ## px por segundo real em 1x (fregueses)
const PLAYER_ATTEND_RADIUS := 175.0


static func spot_of(business_id: String) -> String:
	return str(BUSINESS_SPOTS.get(business_id, ""))


static func faces_down(spot: String) -> bool:
	return spot.begins_with("top")


## Onde o freguês para em frente à barraca.
static func front_pos(spot: String) -> Vector2:
	var dir := 1.0 if faces_down(spot) else -1.0
	return (SPOTS[spot] as Vector2) + Vector2(0, dir * (STALL_DEPTH / 2.0 + 30.0))


## Pixels que um freguês percorre por minuto de jogo (independe da velocidade escolhida).
static func walk_px_per_minute() -> float:
	return WALK_SPEED * Clock.REAL_SECONDS_PER_MINUTE


static func walk_minutes(from: Vector2, to: Vector2) -> float:
	return from.distance_to(to) / walk_px_per_minute()
