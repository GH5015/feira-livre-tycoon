class_name Ledger
extends RefCounted
## Contabilidade em partidas dobradas (TDD §14).
## Todo lançamento precisa fechar débito = crédito. Saldos e relatórios são
## derivados dos lançamentos — nunca mantidos em duplicidade.

const ACCOUNTS := {
	"caixa": {"name": "Caixa", "type": "asset"},
	"estoque": {"name": "Estoque", "type": "asset"},
	"equipamentos": {"name": "Equipamentos", "type": "asset"},
	"emprestimos": {"name": "Empréstimos", "type": "liability"},
	"capital": {"name": "Capital social", "type": "equity"},
	"receita_vendas": {"name": "Receita de vendas", "type": "revenue"},
	"cmv": {"name": "CMV", "type": "expense"},
	"salarios": {"name": "Salários", "type": "expense"},
	"fretes": {"name": "Fretes", "type": "expense"},
	"taxas": {"name": "Taxas da feira", "type": "expense"},
	"perdas": {"name": "Perdas e quebras", "type": "expense"},
}
const EXPENSE_ACCOUNTS := ["salarios", "fretes", "taxas", "perdas"]

var entries: Array = []          ## [{id, at, memo, tag, lines:[{account, debit, credit}]}]
var _balances: Dictionary = {}   ## account -> débito - crédito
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
	entries.append({"id": _next_id, "at": at, "memo": memo, "tag": tag, "lines": clean})
	_next_id += 1
	return true


## Saldo na natureza da conta (ativo/despesa positivos a débito; demais a crédito).
func balance(account: String) -> int:
	var raw := int(_balances.get(account, 0))
	return raw if is_debit_nature(account) else -raw


## Movimentação por conta num período [from_at, to_at), na natureza da conta.
func period_totals(from_at: int, to_at: int) -> Dictionary:
	var out: Dictionary = {}
	for e in entries:
		var at: int = e["at"]
		if at < from_at or at >= to_at:
			continue
		for line in e["lines"]:
			var acc: String = line["account"]
			var delta: int = int(line["debit"]) - int(line["credit"])
			out[acc] = int(out.get(acc, 0)) + (delta if is_debit_nature(acc) else -delta)
	return out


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
	return {
		"faturamento": revenue,
		"cmv": cmv,
		"lucro_bruto": gross,
		"despesas": expenses,
		"despesas_total": total_exp,
		"resultado": gross - total_exp,
		"margem_bruta": (float(gross) / float(revenue)) if revenue > 0 else 0.0,
	}


func balance_sheet() -> Dictionary:
	var assets := balance("caixa") + balance("estoque") + balance("equipamentos")
	var liabilities := balance("emprestimos")
	return {
		"caixa": balance("caixa"),
		"estoque": balance("estoque"),
		"equipamentos": balance("equipamentos"),
		"ativo_total": assets,
		"emprestimos": liabilities,
		"patrimonio_liquido": assets - liabilities,
	}


## Verificação de integridade: soma de todos os saldos brutos deve ser zero.
func is_balanced() -> bool:
	var s := 0
	for k in _balances:
		s += int(_balances[k])
	return s == 0


func recent(n: int) -> Array:
	var start: int = maxi(0, entries.size() - n)
	return entries.slice(start)


func to_dict() -> Dictionary:
	return {"entries": entries.duplicate(true), "next_id": _next_id}


static func from_dict(d: Dictionary) -> Ledger:
	var l := Ledger.new()
	for e in d.get("entries", []):
		var lines: Array = []
		for line in e["lines"]:
			lines.append({"account": str(line["account"]), "debit": int(line["debit"]), "credit": int(line["credit"])})
		var entry := {"id": int(e["id"]), "at": int(e["at"]), "memo": str(e["memo"]), "tag": str(e.get("tag", "")), "lines": lines}
		l.entries.append(entry)
		for line in lines:
			l._balances[line["account"]] = int(l._balances.get(line["account"], 0)) + int(line["debit"]) - int(line["credit"])
	l._next_id = int(d.get("next_id", l.entries.size() + 1))
	return l
