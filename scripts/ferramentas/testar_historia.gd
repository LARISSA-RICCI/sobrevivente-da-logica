extends SceneTree
# ---------------------------------------------------------------------------
# FERRAMENTA: teste automático da CENA DE HISTÓRIA.
# Confere que os quadros avançam com Enter, que o jogo pausa, que "Pular"
# encerra, que a história fica gravada e não se repete, e que o cartão de
# revisão aparece. Usa um arquivo de teste (user://teste_historia.cfg).
#   godot --headless --path . --script res://scripts/ferramentas/testar_historia.gd
# ---------------------------------------------------------------------------

const CenaHistoria := preload("res://scripts/ui/cena_historia.gd")
const ARQUIVO_TESTE := "user://teste_historia.cfg"

var _falhas: Array[String] = []


func _initialize() -> void:
	CenaHistoria.caminho_config = ARQUIVO_TESTE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_TESTE))
	_conferir(CenaHistoria.deve_mostrar("teste"), "primeira vez: a história deve aparecer")

	change_scene_to_file("res://cenas/ui/cena_historia.tscn")
	await _quadros(4)
	var cena: CanvasLayer = current_scene
	# Dois quadros: um com legenda e um com resumo.
	var quadros := [
		{
			"imagem": "res://assets/historia/lago_loop/01_vila_placa_lago_loop.jpg",
			"legenda": "Primeiro quadro de teste.",
		},
		{
			"imagem": "res://assets/historia/lago_loop/07_noite_pausar_refletir.jpg",
			"legenda": "",
			"resumo_titulo": "Resumo de teste",
			"resumo": "• Variáveis\n• Operadores\n• IF/ELSE",
		},
	]
	# mostrar() é assíncrono: roda em paralelo enquanto avançamos os quadros.
	cena.mostrar_se_preciso("teste", quadros)
	await _quadros(8)
	await create_timer(0.2).timeout
	_conferir(cena.rodando, "a história começou")
	_conferir(cena.visible, "a cena está visível")
	_conferir(paused, "o jogo ficou pausado durante a história")
	_conferir(cena.get_node("Raiz/PainelLegenda").visible, "a caixa de legenda aparece no 1º quadro")
	_conferir(not cena.get_node("Raiz/PainelResumo").visible, "o cartão de resumo ainda não aparece")

	# Enter avança para o quadro do resumo (depois do fade + espera mínima).
	await create_timer(1.1).timeout
	_apertar(KEY_ENTER)
	await _quadros(4)
	await create_timer(1.1).timeout
	_conferir(cena.rodando, "ainda está rodando no 2º quadro")
	_conferir(cena.get_node("Raiz/PainelResumo").visible, "o cartão de resumo aparece no 2º quadro")
	_conferir(not cena.get_node("Raiz/PainelLegenda").visible, "a caixa de legenda some no quadro de resumo")

	# Enter fecha a história.
	_apertar(KEY_ENTER)
	await _quadros(6)
	await create_timer(1.1).timeout
	_conferir(not cena.rodando, "a história terminou no último quadro")
	_conferir(not cena.visible, "a cena escondeu")
	_conferir(not paused, "o jogo despausou no fim")
	_conferir(CenaHistoria.ja_vista("teste"), "gravou que a história foi vista")
	_conferir(not CenaHistoria.deve_mostrar("teste"), "depois de vista, não aparece de novo")

	# mostrar_se_preciso não deve abrir de novo.
	cena.mostrar_se_preciso("teste", quadros)
	await _quadros(4)
	await create_timer(0.2).timeout
	_conferir(not cena.rodando, "mostrar_se_preciso não reabre uma história já vista")

	# Teste do PULAR: apaga o arquivo, abre de novo e aperta Esc.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO_TESTE))
	_conferir(CenaHistoria.deve_mostrar("teste_pular"), "depois de apagar o arquivo, deve aparecer")
	cena.mostrar_se_preciso("teste_pular", quadros)
	await _quadros(6)
	await create_timer(0.2).timeout
	_conferir(cena.rodando, "a história do pular começou")
	_apertar(KEY_ESCAPE)
	await _quadros(6)
	await create_timer(0.5).timeout
	_conferir(not cena.rodando, "Esc pulou a história")
	_conferir(CenaHistoria.ja_vista("teste_pular"), "pular também grava 'vista'")
	_conferir(not paused, "o jogo despausou depois de pular")

	if _falhas.is_empty():
		print("TESTE HISTORIA: ok")
		quit(0)
	else:
		print("TESTE HISTORIA: FALHOU")
		for f in _falhas:
			print("  - ", f)
		quit(1)


func _conferir(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("  ok: ", mensagem)
	else:
		print("  FALHOU: ", mensagem)
		_falhas.append(mensagem)


func _apertar(tecla: int) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = tecla
	ev.physical_keycode = tecla
	root.push_input(ev)


func _quadros(n: int) -> void:
	for i in n:
		await process_frame
