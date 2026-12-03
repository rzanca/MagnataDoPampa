extends RefCounted

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

const MODE_SUMMARIES: Dictionary[String, String] = {
	"dynamic": "Estações do Pampa, draft inicial e Missões Secretas.\nPartida estratégica e ágil (~25–40 min) com metas opcionais.",
	"express": "Draft de 3 lotes, leilão ao recusar e ritmo acelerado.\nPartida relâmpago (~15–20 min) para decisões rápidas.",
	"classic": "Regras puras sem estações, draft ou limite de rodadas.\nVence o último estanceiro solvente na mesa."
}

static var _cached_board_cfg: Dictionary = {}

static func _get_board_cfg() -> Dictionary:
	if not _cached_board_cfg.is_empty():
		return _cached_board_cfg
	if FileAccess.file_exists("res://data/board_data.json"):
		var raw: String = FileAccess.get_file_as_string("res://data/board_data.json")
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			var cfg_v: Variant = (parsed as Dictionary).get("config", {})
			if cfg_v is Dictionary:
				_cached_board_cfg = (cfg_v as Dictionary).duplicate(true)
	if _cached_board_cfg.is_empty():
		_cached_board_cfg = {
			"starting_money": 2558,
			"pass_go_bonus": 200,
			"max_houses_bank": 32,
			"max_hotels_bank": 12,
			"bail_cost": 50,
			"unmortgage_interest_rate": 0.1
		}
	return _cached_board_cfg

static func get_mode_two_line_summary(mode_id: String) -> String:
	return str(MODE_SUMMARIES.get(mode_id, MODE_SUMMARIES["dynamic"]))

static func get_rule_help(key: String, context: Dictionary = {}) -> Dictionary:
	var cfg: Dictionary = _get_board_cfg()
	var base_cash: int = int(context.get("starting_cash", cfg.get("starting_money", 2558)))
	var pass_go: int = int(cfg.get("pass_go_bonus", 200))
	var max_houses: int = int(cfg.get("max_houses_bank", 32))
	var max_hotels: int = int(cfg.get("max_hotels_bank", 12))
	var bail_cost: int = int(cfg.get("bail_cost", 50))
	var unmortgage_pct: int = roundi(float(cfg.get("unmortgage_interest_rate", 0.1)) * 100.0)
	var round_lim: int = int(context.get("round_limit", 30))
	var mono_goal: int = int(context.get("monopoly_goal", 3))
	var worth_goal: int = int(context.get("net_worth_goal", 12000))
	var auc_interval: int = int(context.get("auction_interval_rounds", 3))

	match key:
		"mode_dynamic":
			return {
				"title": "Estância Dinâmica",
				"what_is": "O modo padrão moderno de Magnata do Pampa, equilibrando estratégia de monopólio com ritmo enxuto (25–40 minutos).",
				"how_it_works": "1) Cada jogador começa com lotes iniciais via draft configurável.\n2) A cada 3 rodadas a estação do Pampa muda (Primavera, Verão, Outono, Inverno).\n3) Missões Secretas dão bônus ao serem cumpridas e Passe de Porteira permite pular um aluguel.",
				"numbers": "Duração típica: 25–40 min • Caixa inicial: %s • Galpão Central: +%s • Metas padrão: 30 rodadas, 3 monopólios ou %s • Leilão periódico padrão: a cada 3 rodadas." % [UIStyleTokens.format_pila(base_cash), UIStyleTokens.format_pila(pass_go), UIStyleTokens.format_pila(worth_goal)],
				"tip": "Foque na sua Missão Secreta logo nas primeiras rodadas para garantir +%s antes de construir forte." % UIStyleTokens.format_pila(600)
			}
		"mode_express":
			return {
				"title": "Tropeiro Express",
				"what_is": "Formato relâmpago feito para partidas rápidas (~15–20 minutos) com alta disputa por terrenos.",
				"how_it_works": "1) Draft inicial mais generoso (3 lotes por participante).\n2) Recusar compra na casa livre abre leilão imediato automaticamente.\n3) Estações e Missões Secretas seguem ativos com metas reduzidas.",
				"numbers": "Duração típica: 15–20 min • Limite: 18 rodadas • Monopólios: 2 • Meta de patrimônio: %s • Leilão ao recusar: Sempre ativo • Leilão periódico padrão: a cada 3 rodadas." % UIStyleTokens.format_pila(9000),
				"tip": "Nunca gaste todo o caixa no turno 1: guarde reserva para arrematar lotes recusados pela metade do preço em leilões."
			}
		"mode_classic":
			return {
				"title": "Clássico Tradicional",
				"what_is": "Experiência tradicional fiel ao tabuleiro clássico: sem limite de rodadas, sem estações, sem draft e sem missões secretas.",
				"how_it_works": "1) Todos partem do Galpão Central com caixa igual e nenhuma escritura.\n2) A partida segue até restar apenas 1 jogador ou 1 equipe solvente.\n3) Estoque do banco rígido exige planejamento contra escassez de casas.",
				"numbers": "Duração típica: 45–90+ min • Caixa padrão: %s • Galpão Central: +%s • Estoque: %d casas e %d hotéis • Desipoteca: +%d%% • Leilão periódico padrão: Desligado." % [UIStyleTokens.format_pila(base_cash), UIStyleTokens.format_pila(pass_go), max_houses, max_hotels, unmortgage_pct],
				"tip": "Em jogos longos, segure 4 casas sem converter para hotel se o estoque de casas do banco estiver acabando."
			}
		"initial_draft":
			return {
				"title": "Draft Inicial de Escrituras",
				"what_is": "Distribui escrituras iniciais sorteadas no começo da partida para acelerar o desenvolvimento de monopólios.",
				"how_it_works": "1) Ao iniciar, cada jogador recebe lotes livres descontando um valor simbólico justo.\n2) Em Tropeiro Express são 3 lotes; em Estância Dinâmica são 2 lotes (quando ligado).\n3) Reduz as rodadas iniciais vazias.",
				"numbers": "Dinâmica: 2 lotes iniciais (quando ativo) • Express: 3 lotes iniciais • Clássico: 0 lotes.",
				"tip": "Veja imediatamente qual grupo de cor você começou liderando para negociar trocas no turno 1."
			}
		"seasons_enabled":
			return {
				"title": "Estações do Pampa",
				"what_is": "Ciclo climático sazonal que altera economia, obras e cartas Sorte ou Azar a cada 3 rodadas.",
				"how_it_works": "1) Primavera: +25% no Galpão Central e +20% em Companhias/lotes iniciais.\n2) Verão: +20% de aluguel em lotes já construídos.\n3) Outono: -20% no custo de casas e hotéis.\n4) Inverno: Impostos +25% e lotes sem obra rendem -10%.",
				"numbers": "Troca a cada 3 rodadas • Outono dá 20% de desconto em obras • Inverno reduz 10% do aluguel de terrenos vazios.",
				"tip": "Segure grandes construções para o Outono e proteja caixa antes do Inverno chegar."
			}
		"secret_missions":
			return {
				"title": "Missões Secretas (+P$ 600)",
				"what_is": "Cada estanceiro recebe um objetivo secreto individual (oculto dos adversários) que rende prêmio em Pilas ao ser cumprido.",
				"how_it_works": "1) Só você enxerga sua própria missão no HUD (rivais não veem).\n2) Assim que a condição for atingida (ex.: 4 obras, 1 monopólio, P$ 4.000 em caixa), o prêmio cai automaticamente.\n3) Cada missão é cumprida uma única vez por partida.",
				"numbers": "Recompensa fixa: +%s por missão cumprida." % UIStyleTokens.format_pila(600),
				"tip": "Observe o HUD para saber o quão perto está do objetivo antes de decidir entre construir ou guardar caixa."
			}
		"round_limit":
			return {
				"title": "Limite de Rodadas",
				"what_is": "Define um teto máximo de rodadas para encerrar a partida por maior patrimônio líquido caso ninguém tenha vencido antes.",
				"how_it_works": "1) Uma rodada avança quando todos os jogadores ativos completam sua vez.\n2) Ao encerrar a rodada limite, o jogador (ou equipe) com maior patrimônio total vence.\n3) Se definido como Sem Limite, a partida só acaba por outra condição ou falência.",
				"numbers": "Opções na Dinâmica: 20, 30, 40 rodadas ou Sem Limite (atual: %s)." % (("%d rodadas" % round_lim) if round_lim > 0 else "Sem Limite"),
				"tip": "Faltando 3 rodadas para o fim, invista caixa parado em construções ou evite hipotecas que reduzem sua liquidez."
			}
		"monopoly_goal":
			return {
				"title": "Vitória por Monopólios",
				"what_is": "Condição de vitória instantânea ao completar uma quantidade alvo de grupos de cor inteiros.",
				"how_it_works": "1) Possuir todos os terrenos de uma mesma cor forma 1 monopólio (no modo Times, a equipe soma as escrituras dos aliados).\n2) Terrenos hipotecados não impedem a contagem de posse do grupo, mas mantenha controle estratégico.\n3) Ao atingir a meta configurada, a vitória é declarada.",
				"numbers": "Opções na Dinâmica: 2, 3, 4 monopólios ou Desligada (atual: %s)." % (("%d monopólios" % mono_goal) if mono_goal > 0 else "Desligada"),
				"tip": "Em modos com meta de monopólios, bloqueie a 3ª escritura do grupo de um rival ou proponha trocas cruzadas."
			}
		"net_worth_goal":
			return {
				"title": "Meta de Patrimônio",
				"what_is": "Vence imediatamente quem (ou cuja equipe) atingir primeiro o patrimônio total estipulado.",
				"how_it_works": "1) Patrimônio total = Caixa vivo + Valor de venda dos terrenos + 50% do valor das construções (ou valor patrimonial do banco).\n2) Em Times, conta o patrimônio conjunto da equipe.\n3) Ao alcançar a meta no fechamento de ação/turno, a vitória é declarada.",
				"numbers": "Opções na Dinâmica: P$ 8.000, P$ 12.000, P$ 15.000 ou Desligada (atual: %s)." % (UIStyleTokens.format_pila(worth_goal) if worth_goal > 0 else "Desligada"),
				"tip": "Construir casas valoriza muito mais o aluguel arrecadado do que deixar Pilas parados no caixa."
			}
		"auction_on_decline":
			return {
				"title": "Leilão ao Recusar",
				"what_is": "Quando um jogador cai em um terreno ou companhia livre e decide não comprar, o lote vai a leilão na mesma hora.",
				"how_it_works": "1) O jogador atual passa a compra.\n2) Todos os jogadores solventes (incluindo quem recusou) disputam o lote com lances a partir de 50% do preço.\n3) O relógio anti-snipe reinicia para 5s a cada novo lance.",
				"numbers": "Lance inicial: 50% do preço de tabela • Incremento mínimo: +P$ 10 • Relógio: 5s.",
				"tip": "Se um rival caiu em um lote caro e está sem caixa, deixe ir a leilão para tentar levar com desconto."
			}
		"starting_cash":
			return {
				"title": "Caixa Inicial",
				"what_is": "Define com quantos Pilas cada estanceiro (ou equipe) começa a partida.",
				"how_it_works": "1) Valores menores tornam os leilões e hipotecas decisivos já no início.\n2) Valores maiores aceleram compras e obras nos primeiros turnos.\n3) No modo Times, o caixa inicial é creditado na carteira compartilhada da equipe.",
				"numbers": "Padrão oficial: %s • Opções rápidas: P$ 1.800, P$ 2.558, P$ 3.500 e P$ 5.000." % UIStyleTokens.format_pila(int(cfg.get("starting_money", 2558))),
				"tip": "Use P$ 1.800 para partidas mais tensas de negociação ou P$ 3.500+ para construir rápido."
			}
		"rent_in_jail":
			return {
				"title": "Aluguel no Xadrez",
				"what_is": "Controla se proprietários presos no Xadrez ainda podem cobrar aluguel quando rivais caem em seus lotes.",
				"how_it_works": "1) Ligado (padrão): estar no Xadrez não suspende cobrança de aluguel.\n2) Desligado: dono preso não recebe aluguel até pagar fiança (%s), usar carta livre ou tirar dupla." % UIStyleTokens.format_pila(bail_cost),
				"numbers": "Fiança oficial do Xadrez: %s • Máximo de 3 turnos tentando dupla." % UIStyleTokens.format_pila(bail_cost),
				"tip": "Com 'Sem Aluguel Preso' ativo, sair do Xadrez rapidamente vira prioridade sempre que você tiver monopólios."
			}
		"fim_de_safra":
			return {
				"title": "Fim de Safra (Rodada 25+)",
				"what_is": "Regra de pressão de fim de jogo que evita partidas infinitas a partir da rodada 25 (indisponível no Clássico).",
				"how_it_works": "1) A partir da Rodada 25, o bônus do Galpão Central é suspenso.\n2) Aluguéis pagos passam a sofrer imposto progressivo ao Banco (10% a 50%).\n3) Escrituras hipotecadas têm prazo máximo de 5 rodadas para serem quitadas ou vão a leilão.",
				"numbers": "Ativa na Rodada 25 • Imposto: +10% a cada 3 rodadas (máx. 50%) • Prazo de hipoteca: 5 rodadas.",
				"tip": "Desipoteque seus melhores terrenos antes da rodada 25 para não perder propriedades em execução forçada."
			}
		"periodic_auction":
			return {
				"title": "Leilão Periódico de Terrenos",
				"what_is": "Convoca periodicamente um leilão de um terreno ou companhia livre do Banco para aquecer a disputa pela mesa.",
				"how_it_works": "1) A cada N rodadas configuradas, se houver lotes livres e ≥2 lados solventes, um lote vago vai a leilão.\n2) Dá preferência a lotes de grupos de cor ainda sem dono para abrir novos monopólios.\n3) Nunca dispara na mesma rodada em que já ocorreu leilão do 20 de Setembro.",
				"numbers": "Opções: Desligado (padrão no Clássico), 3 (padrão Dinâmica/Express), 4 ou 5 rodadas (atual: %s) • Lance inicial: 50%% do preço." % (("a cada %d rodadas" % auc_interval) if auc_interval > 0 else "Desligado"),
				"tip": "Acompanhe no painel de status da mesa quantas rodadas faltam para o próximo leilão e reserve caixa."
			}
		"feriadao_20_setembro":
			return {
				"title": "Feriadão de 20 de Setembro",
				"what_is": "Evento especial na casa 20 (ativo em todos os modos) que movimenta a mesa sem inflacionar o dinheiro em excesso.",
				"how_it_works": "1) Se houver lote livre e nenhum leilão periódico tiver ocorrido/agendado nesta rodada, abre um Leilão Farroupilha.\n2) Caso contrário, faz Rateio de Chimarrão: cada rival solvente paga P$ 20 ao jogador (soma zero).\n3) Se ninguém puder contribuir, concede bônus simbólico de P$ 25.",
				"numbers": "Casa 20 • Máx. 1 leilão por rodada • Rateio: +P$ 20 por lado rival solvente • Bônus fallback: +P$ 25.",
				"tip": "Cair no 20 de Setembro em rodada sem leilão periódico é ótimo para forçar disputa por um terreno estratégico."
			}
		_:
			return {
				"title": "Regra da Partida",
				"what_is": "Configuração ajustável da partida no lobby.",
				"how_it_works": "Altera parâmetros econômicos ou de ritmo antes do início da partida.",
				"numbers": "Caixa padrão: %s • Banco: %d casas / %d hotéis." % [UIStyleTokens.format_pila(base_cash), max_houses, max_hotels],
				"tip": "Combine as opções de acordo com o tempo disponível da sua mesa."
			}
