extends Node
## Barramento de eventos desacoplado (TDD §5.4).
## Eventos de domínio chegam por `game_event(type, data)`. Tipos usados:
## SALE_COMPLETED, PURCHASE_COMPLETED, STOCK_UPDATED, PRODUCT_EXPIRED,
## EMPLOYEE_HIRED, EMPLOYEE_DISMISSED, BUSINESS_CREATED, BUSINESS_CLOSED,
## MARKET_SHARE_UPDATED, ECONOMIC_EVENT_STARTED, DAY_STARTED, DAY_ENDED,
## DELIVERY_ARRIVED, MONEY_CHANGED, QUEST_UPDATED, STORY, GAME_OVER,
## COMPETITOR_UPGRADE, COMPETITOR_PRICE_WAR.
## Eventos comunicam fatos: não substituem as operações transacionais.

signal game_event(type: String, data: Dictionary)
signal notification(text: String, kind: String)
signal time_tick(now: int)
signal campaign_loaded()
signal haggle_requested(request: Dictionary)
signal open_panel(panel_name: String, context: Dictionary)
signal dialogue_requested(dialogue: Dictionary)


func notify(text: String, kind: String = "info") -> void:
	notification.emit(text, kind)
