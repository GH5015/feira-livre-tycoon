class_name Ledger
extends RefCounted
## Contabilidade em partidas dobradas (TDD §14).
## Todo lançamento precisa fechar débito = crédito.
##
## Fechamento diário: além dos saldos, o razão guarda o total por conta de cada dia.
## Os lançamentos detalhados ficam só para os últimos dias (`compact`); relatórios de dias
## inteiros saem dos totais diários. Assim o save não cresce com cada venda da campanha.

const ACCOUNTS := {
	"caixa": {"name": "Caixa", "type": "asset"},
	"estoque": {"name": "Estoque", "type": "asset"},
	"equipamentos": {"name": "Equipamentos", "type": "asset"},
	"fiado": {"name": "Fiado a receber", "type": "asset"},
	"aplicacao": {"name": "Aplicação na cooperativa", "type": "asset"},
	"emprestimos": {"name": "Empréstimos", "type": "liability"},
	"contas_pagar": {"name": "Contas a pagar", "type": "liability"},
	"microcredito": {"name": "Microcrédito", "type": "liability"},
	"capital": {"name": "Capital social", "type": "equity"},
	"receita_vendas": {"name": "Receita de vendas", "type": "revenue"},
	"rendimentos": {"name": "Rendimentos da aplicação", "type": "revenue"},
	"cmv": {"name": "CMV", "type": "expense"},
	"salarios": {"name": "Salários", "type": "expense"},
	"fretes": {"name": "Fretes", "type": "expense"},
	"taxas": {"name": "Taxas da feira", "type": "expense"},
	"perdas": {"name": "Perdas e quebras", "type": "expense"},
	"juros": {"name": "Juros e multas", "type": "expense"},
	"depreciacao": {"name": "Depreciação", "type": "expense"},
	"baixas": {"name": "Perda na venda de equipamentos", "type": "expense"},
	"calote": {"name": "Fiado não pago (calote)", "type": "expense"},
	"marketing": {"name": "Propaganda", "type": "expense"},
}
const EXPENSE_ACCOUNTS := ["salarios", "fretes", "taxas", "perdas", "juros", "depreciacao", "baixas", "calote", "marketing"]

var entries: Array = []          ## lançamentos recentes: [{id, at, memo, tag, lines:[{account, debit, credit}]}]
var _balances: Dictionary = {}   ## account -> débito - crédito (todo o histórico)
var _days: Dictionary = {}       ## dia -> {account -> débito - crédito do dia}
var _next_id := 1


static func is_debit_nature(account: String) -> bool:
	var t: String = ACCOUNTS[account]["type"]
	return t == "asset" or t == "expense"


## Lança uma partida. Retorna false (sem alterar nada) se for inválida.
func post(at: int, memo: String, lines: Array, tag: String = "") -> bool:
	var deb := 0
	var cred := 0
	for line in lines:
		if not ACCOUNTS.has(line.get("account", "")):
			push_error("Conta inexistente: %s" % str(line))
			return false
		var d := int(line.get("debit", 0))
		var c := int(line.get("credit", 0))
		if d < 0 or c < 0:
			return false
		deb += d
		cred += c
	if deb != cred or deb == 0:
		push_error("Lançamento desbalanceado: %s (D %d / C %d)" % [memo, deb, cred])
		return false
	var clean: Array = []
	for line in lines:
		var acc: String = line["account"]
		var d := int(line.get("debit", 0))
		var c := int(line.get("credit", 0))
		clean.append({"account": acc, "debit": d, "credit": c})
		_balances[acc] = int(_balances.get(acc, 0)) + d - c
	_add_to_day(at, clean)
	entries.append({"id": _next_id, "at": at, "memo": memo, "tag": tag, "lines": clean})
	_next_id += 1
	return true


## Saldo na natureza da conta (ativo/despesa positivos a débito; demais a crédito).
func balance(account: String) -> int:
	var raw := int(_balances.get(account, 0))
	return raw if is_debit_nature(account) else -raw


func _add_to_day(at: int, lines: Array) -> void:
	var day := Clock.day_of(at)
	var t: Dictionary = _days.get(day, {})
	for line in lines:
		var acc: String = line["account"]
		t[acc] = int(t.get(acc, 0)) + int(line["debit"]) - int(line["credit"])
	_days[day] = t


## Movimentação por conta num período [from_at, to_at), na natureza da conta.
## Dias inteiros vêm dos totais diários; pedaços de dia, dos lançamentos recentes.
func period_totals(from_at: int, to_at: int) -> Dictionary:
	var raw: Dictionary = {}
	if to_at <= from_at:
		return raw
	var first := Clock.day_of(maxi(from_at, 0))
	var last := Clock.day_of(to_at - 1)
	var partial_from := -1
	var partial_to := -1
	for d in _days:
		var day: int = d
		if day < first or day > last:
			continue
		var ds := Clock.day_start(day)
		if from_at <= ds and ds + Clock.MINUTES_PER_DAY <= to_at:
			var t: Dictionary = _days[day]
			for acc in t:
				raw[acc] = int(raw.get(acc, 0)) + int(t[acc])
	# pedaços de dia no começo e no fim do período
	for e in entries:
		var at: int = e["at"]
		if at < from_at or at >= to_at:
			continue
		var ds := Clock.day_start(Clock.day_of(at))
		if from_at <= ds and ds + Clock.MINUTES_PER_DAY <= to_at:
			continue   # dia inteiro: já somado
		for line in e["lines"]:
			var acc: String = line["account"]
			raw[acc] = int(raw.get(acc, 0)) + int(line["debit"]) - int(line["credit"])
	var out: Dictionary = {}
	for acc in raw:
		out[acc] = int(raw[acc]) if is_debit_nature(acc) else -int(raw[acc])
	return out


## Descarta os lançamentos detalhados anteriores a `before_at` (os saldos e totais diários ficam).
func compact(before_at: int) -> int:
	var keep: Array = []
	for e in entries:
		if int(e["at"]) >= before_at:
			keep.append(e)
	var removed := entries.size() - keep.size()
	entries = keep
	return removed


## DRE simplificada do período.
func income_statement(from_at: int, to_at: int) -> Dictionary:
	var t := period_totals(from_at, to_at)
	var revenue := int(t.get("receita_vendas", 0))
	var cmv := int(t.get("cmv", 0))
	var expenses: Dictionary = {}
	var total_exp := 0
	for acc in EXPENSE_ACCOUNTS:
		var v := int(t.get(acc, 0))
		expenses[acc] = v
		total_exp += v
	var gross := revenue - cmv
	var other := int(t.get("rendimentos", 0))
	return {
		"outras_receitas": other,
		"faturamento": revenue,
		"cmv": cmv,
		"lucro_bruto": gross,
		"despesas": expenses,
		"despesas_total": total_exp,
		"resultado": gross - total_exp + other,
		"margem_bruta": (float(gross) / float(revenue)) if revenue > 0 else 0.0,
	}


func balance_sheet() -> Dictionary:
	var assets := balance("caixa") + balance("estoque") + balance("equipamentos") + balance("fiado") + balance("aplicacao")
	var liabilities := balance("emprestimos") + balance("contas_pagar") + balance("microcredito")
	return {
		"caixa": balance("caixa"),
		"estoque": balance("estoque"),
		"equipamentos": balance("equipamentos"),
		"fiado": balance("fiado"),
		"aplicacao": balance("aplicacao"),
		"ativo_total": assets,
		"emprestimos": balance("emprestimos"),
		"contas_pagar": balance("contas_pagar"),
		"microcredito": balance("microcredito"),
		"passivo_total": liabilities,
		"patrimonio_liquido": assets - liabilities,
	}


## Verificação de integridade: soma dos saldos brutos é zero e os totais diários
## somam exatamente os saldos de cada conta.
func is_balanced() -> bool:
	var s := 0
	for k in _balances:
		s += int(_balances[k])
	if s != 0:
		return false
	var from_days := {}
	for d in _days:
		var t: Dictionary = _days[d]
		for acc in t:
			from_days[acc] = int(from_days.get(acc, 0)) + int(t[acc])
	for acc in ACCOUNTS:
		if int(from_days.get(acc, 0)) != int(_balances.get(acc, 0)):
			return false
	return true


func recent(n: int) -> Array:
	var start: int = maxi(0, entries.size() - n)
	return entries.slice(start)


func to_dict() -> Dictionary:
	var days := {}
	for d in _days:
		days[str(d)] = (_days[d] as Dictionary).duplicate()
	return {"entries": entries.duplicate(true), "next_id": _next_id, "balances": _balances.duplicate(), "days": days}


static func from_dict(d: Dictionary) -> Ledger:
	var l := Ledger.new()
	for e in d.get("entries", []):
		var lines: Array = []
		for line in e["lines"]:
			lines.append({"account": str(line["account"]), "debit": int(line["debit"]), "credit": int(line["credit"])})
		var entry := {"id": int(e["id"]), "at": int(e["at"]), "memo": str(e["memo"]), "tag": str(e.get("tag", "")), "lines": lines}
		l.entries.append(entry)
	if d.has("balances"):
		for acc in d["balances"]:
			l._balances[str(acc)] = int(d["balances"][acc])
		var days: Dictionary = d.get("days", {})
		for k in days:
			var t := {}
			for acc in days[k]:
				t[str(acc)] = int(days[k][acc])
			l._days[int(k)] = t
	else:
		# saves até a versão 2: todo o histórico está nos lançamentos
		for e in l.entries:
			for line in e["lines"]:
				l._balances[line["account"]] = int(l._balances.get(line["account"], 0)) + int(line["debit"]) - int(line["credit"])
			l._add_to_day(int(e["at"]), e["lines"])
	l._next_id = int(d.get("next_id", l.entries.size() + 1))
	return l
