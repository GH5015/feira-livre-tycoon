class_name ChaptersPanel
extends GameWindow
## REF-23: ligação para a Dona Cida pelo orelhão. Lista os capítulos do caderno; o jogador
## escolhe qual aprender agora, refaz um já feito ou continua o que deixou para depois.


func refresh() -> void:
	title_label.text = "Orelhão — ligando para a Dona Cida"
	clear_content()
	content.add_child(UIKit.wrap_label("\"Alô, meu bem! Quer aprender o quê hoje? É rapidinho, e eu vou te guiando pelo caderno.\"", 17, UIKit.INK, 760))
	content.add_child(UIKit.separator())
	var cur := Tutorial.chapter_id(c())
	var g := UIKit.grid(4, 14, 8)
	for ch in Tutorial.CHAPTERS:
		var id := str(ch["id"])
		g.add_child(UIKit.icon(str(ch["icon"]), 2))
		var box := UIKit.vbox(0)
		box.add_child(UIKit.label(str(ch["title"]), 17, UIKit.WOOD_DARK, true))
		var goals := PackedStringArray()
		for goal in ch["goals"]:
			goals.append(str(goal["title"]))
		box.add_child(UIKit.wrap_label(" · ".join(goals), 14, UIKit.MUTED, 460))
		g.add_child(box)
		var done := Tutorial.chapter_done(c(), id)
		var st := "em andamento" if id == cur else ("✔ feito" if done else "novo")
		g.add_child(UIKit.label(st, 15, UIKit.BLUE if id == cur else (UIKit.GREEN if done else UIKit.INK), true))
		var label := "Continuar" if id == cur else ("Refazer" if done else "Aprender agora")
		var b := UIKit.button(label, func() -> void: _start(id))
		b.set_meta("tut_target", "chapter_" + id)
		g.add_child(b)
	content.add_child(g)
	content.add_child(UIKit.separator())
	content.add_child(UIKit.wrap_label("Cada capítulo tem de 1 a 3 objetivos no caderno (canto superior esquerdo). O primeiro de cada um vale 1 ponto de reputação. \"Depois\", no caderno, guarda o capítulo para outra ligação.", 14, UIKit.MUTED, 760))


func _start(id: String) -> void:
	if Tutorial.chapter_id(c()) != id:
		Tutorial.start_chapter(c(), id)
		Game.flush()
	EventBus.notify("Capítulo \"%s\": siga o caderno da Cida." % str(Tutorial.get_chapter(id)["title"]), "ok")
	close()
