# Feira Livre Tycoon — protótipo 0.1

> Da primeira barraca ao maior conglomerado de feiras do Brasil.

Simulador empresarial 2D top-down feito em **Godot 4.7** (GDScript), construído a partir do
[GDD](docs/GDD.md) e do [TDD](docs/TDD.md). Esta versão entrega o escopo do Protótipo 0.1:
um ciclo comercial completo e jogável numa feira, com economia rastreável de verdade.

## Como jogar

1. Abra o Godot 4.7, importe a pasta do projeto e aperte **F5** — ou rode direto:
   ```powershell
   godot --path .
   ```
2. **Nova campanha** → fale com a Dona Cida → vá à CEASA (oeste) → compre → volte à banca → venda.

### Controles

| Tecla | Ação |
|---|---|
| WASD / setas | Andar |
| E | Interagir (banca, Seu Tonhão, orelhão, pessoas) |
| G | Pregão (perto da sua banca — atrai fregueses, gasta energia) |
| Y / C / N | Pechincha: aceitar · meio a meio (contraproposta) · recusar |
| F · I · H · P · M · B · J | Finanças · Estoque · Funcionários · Fornecedores · Concorrência · Melhorias · Missões |
| Espaço · 1–4 | Pausar · velocidade 1x/2x/4x/8x |
| Roda do mouse | Zoom |
| F5 / F9 · Esc · F1 | Salvar / carregar · menu · ajuda |

> Mudanças em relação ao GDD: **S** era "fornecedores" mas conflita com WASD (virou **P**);
> **E** virou "interagir" (funcionários foi para **H**).

## História — Capítulo 1: "A feira resiste"

São Bento do Cerrado (cidade fictícia do interior), dezembro de 2026. A **Banca da Cida** funcionou
40 anos na Feira Livre da Vila Esperança. Uma enchente destruiu tudo; Dona Cida reconstruiu com um
empréstimo de **R$ 2.000** da Cooperativa de Crédito e, com o joelho cansado, passa a banca para você.

- **Augusto Valença** (Grupo Vértice, do TDD) quer os pontos da feira para um atacarejo. No dia 3 ele
  oferece R$ 3.000 pela banca — aceitar encerra a campanha.
- Recusou? No dia 5 o Vértice abre a **Hortifruti Vértice Express** na feira: capital alto, mercadoria
  da cooperativa, preços agressivos.
- **Vitória**: quitar a dívida até o fim do dia 20 **e** fechar um dia com 30% das vendas da feira.
- **Derrota**: dívida em aberto no dia 20 → a Cooperativa vende a dívida ao Vértice.
- **Epílogo** (após a vitória): comprar 4 melhorias, chegar a R$ 3.000 de patrimônio líquido e
  expulsar o Vértice (vender mais que ele e ter 35% da feira por 3 dias seguidos — o Grupo desiste da
  banca). Concluído o epílogo, a campanha segue em jogo livre.

## Liberdades de design (adições ao GDD)

- **Tutorial "Caderno da Cida"** — começa junto com a campanha e guia em 18 passos por todas as
  mecânicas: andar e interagir, relógio e velocidade, compra na CEASA (carregar × frete), montar a banca
  e os preços, atender, pregão, pechincha, estoque, concorrência, finanças, xepa, encerrar o dia,
  ajudante, pedidos pelo orelhão e melhorias. Cada passo conclui sozinho quando você faz a ação, a seta
  amarela aponta o lugar certo e dá para pular o passo, desligar ou refazer o tutorial (menu de pausa).

- **Pregão** — gritar ofertas aumenta a atração da banca por 30 min (megafone dobra).
- **Pechincha** — clientes pedem desconto; você tem 9 s (ajustável em Opções) para aceitar, recusar ou propor **meio a meio**. Depois de 25 pechinchas dá para combinar uma regra automática na banca (aceitar até 5/10/15%, meio a meio acima)
- **Lições da Cida** — depois do tutorial, cada sistema novo (juros, circuito, fiado, Kombi...) é explicado uma vez, quando fica importante; dá para reler no F1
- **Metas da região** — depois do Capítulo 1, sete metas sem prazo no painel J
  (C). A contraproposta pode fechar a venda por um preço melhor — ou o freguês larga o produto.
  Funcionários decidem sozinhos.
- **Leitura da freguesia** — balões mostram o que cada cliente procura e como reagiu (gostou, achou caro,
  mercadoria passada); na fila, uma barrinha mostra a paciência restante.
- **Seta de objetivo** — aponta para o próximo passo da missão (Dona Cida, CEASA, sua banca), com distância.
- **Xepa** — depois do meio-dia, liga-se 40% de desconto para desovar perecível; caçadores de xepa aparecem.
- **Atendimento físico** — cliente só compra se houver alguém na banca (você ou ajudante). Ir à CEASA
  durante a feira tem custo real: freguês perdido.
- **Carregar vs. frete** — na CEASA você leva no carrinho (limite de peso) ou paga frete; outros
  fornecedores só por telefone (orelhão / P).
- **Negociação** com o atacadista (1 tentativa/dia), desconto por relacionamento e habilidade crescente.
- **Clima** diário e **quebra de safra** que reduz oferta e encarece o atacado.
- **Melhorias** da banca (toldo, balança, caixa térmica, expositor, carrinho, megafone) lançadas como ativo.
- **Som procedural** — moedas, pregão, sino da feira, avisos e o burburinho que acompanha o movimento,
  todos sintetizados em código (sem arquivos de áudio). Em **Opções**: volumes, tela cheia, tamanho das janelas, tempo para pechinchar, dicas da Cida, pausa fora da janela, VSync e um registro local de playtest (desligado por padrão; nada é enviado).
- **Concorrentes com IA** (Seu Jorge, Dona Fátima, Vértice) que compram dos mesmos fornecedores, pagam
  frete, precificam pelo custo, reagem a preços públicos, aprendem com sobra/falta (esgotou → compram
  mais), entram em **guerra de preços** quando perdem freguesia, **investem em melhorias** quando sobra
  caixa e podem falir.
- **Reputação com retornos decrescentes** — subir de 80 para 90 é bem mais difícil que de 50 para 60.
- **Histórico financeiro** — aba no painel F com gráfico diário de faturamento, resultado e participação.

## Identidade visual — "feira de chita"

Todo o visual é **pixel art gerada em código** (nenhum arquivo de imagem externo), em `scripts/presentation/art/`:

- **Fonte própria "Feirante"** (`pixel_font.gd`) — bitmap 5×7 com acentos compostos do português
  (á, ã, ç, ê, õ…) e símbolos do jogo (R$, ★, ⚠, →); a versão **negrito** é gerada por dilatação. Substitui
  a fonte padrão do Godot em todo o jogo e é desenhada sempre em escala inteira para ficar nítida.
- **SpriteBook** (`sprite_book.gd`) — 20 produtos (12×12), ~35 ícones de interface, personagens 14×21 com
  3 direções e passos (pele, cabelo, chapéu de palha/boné/lenço, avental, saia), mangueiras, ipês amarelos
  e roxos, palmeiras, Kombi, orelhão, pisos (paralelepípedo, calçada portuguesa, asfalto, madeira, telha,
  chita) e as peças da UI (papel, lousa, papelão, botões, sanefa do toldo).
- **Art** (autoload, `art.gd`) — cacheia tudo como textura e oferece desenho de texto, sprites, balões e 9-patch.
- **Paleta quente** com contorno marrom-escuro `#2b1b17` e luz de cima à esquerda; 1 pixel de arte = 3 px.
- Barracas com toldo listrado e sanefa, feirante atrás da mesa, caixotes com a mercadoria real empilhada
  conforme o estoque (desbotada quando passada) e **plaquinhas de papelão** com o preço; bandeirinhas
  balançando sobre a rua; HUD de viga de madeira com lousas, menu de chita e diálogos com retrato.

Para regenerar as folhas de referência em `docs/art/`:

```powershell
godot --headless --path . -s res://tests/art_preview.gd
```

## Arquitetura (TDD §3)

```
scripts/
  core/            Game (autoload: relógio híbrido, eventos), EventBus, Sfx (áudio e preferências),
                   Campaign (estado), Clock, Money
  domain/          Produtos, Estoque por lote (FEFO + custo médio), Razão de partidas dobradas,
                   Empresas, Fornecedores, Funcionários, Clientes, DemandModel, CompetitorAI
  application/     PurchaseService, SaleService, ShoppingService, BusinessService, DayService,
                   QuestService, CampaignFactory
  infrastructure/  SaveRepository (JSON versionado, gravação atômica, backup, migração, verificação)
  presentation/    art/ (fonte, sprites e ícones gerados em código), mundo, jogador, bancas, clientes, UI
data/              Conteúdo configurável: 20 produtos, 3 fornecedores, 10 perfis, 5 funcionários, balanceamento
tests/             Testes unitários/integração, teste de fumaça da partida, simulação de balanceamento
```

Princípios garantidos por teste: o domínio não depende da interface; jogador e IA usam os mesmos serviços;
toda venda baixa estoque e gera receita + CMV; o estoque físico sempre fecha com o contábil; o salvamento
é verificado (razão balanceado, estoque não negativo) antes de ser aceito.

Persistência: JSON versionado em `user://saves/` com backup automático. O TDD prevê SQLite; a interface
`SaveRepository` isola o formato para essa troca futura (exige plugin externo).

## Testes

```powershell
godot --headless --path . -s res://tests/run_tests.gd
```
```powershell
godot --headless --fixed-fps 60 --path . -s res://tests/smoke_test.gd
```
```powershell
godot --headless --fixed-fps 60 --path . -s res://tests/regression_test.gd
```
```powershell
godot --headless --fixed-fps 60 --path . -s res://tests/fidelity_test.gd
```
```powershell
godot --headless --path . -s res://tests/balance_sim.gd
```
```powershell
godot --headless --path . -s res://tests/roi_test.gd
```

- `hover_probe.gd` (com janela) — confere que menu, HUD, painéis e pausa recebem o clique do mouse.
- `run_tests.gd` — 292 verificações (inclui o roteiro do tutorial) de regras econômicas, estoque, contabilidade (com compactação do razão), IA, save/load, 600 saves danificados (fuzz), formato antigo de save, desfechos do capítulo, uma semana simulada, o epílogo, as reações da IA, freguês sem orçamento, validação dos arquivos de dados, juros, fiado, microcrédito, circuito, expansão, dificuldades, tentativas de arbitragem financeira, compra da IA em duas etapas, o resultado da segunda banca e os itens da Fase 4 (regra de pechincha, metas da região, relatório por produto, reposição, lições, registro de playtest).
- `smoke_test.gd` — roda a partida real (cena, clientes visíveis, UI) por 5 dias, incluindo Augusto, Vértice e recarga.
- `regression_test.gd` — com a cena completa: jogador parado na pausa, deslocamento com o mesmo custo em minutos de jogo em 1x e 4x, painéis que atualizam sem perder a rolagem, prazo da pechincha congelado na pausa, freguês sem dinheiro sem loop, espaços de save e autosave rotativo, save danificado pulado no Continuar, confirmações, campanha encerrada que não salva.
- `fidelity_test.gd` — o mesmo dia 1 (mesma seed, mesmo bot) na cena real e na simulação sem tela: o faturamento deve divergir menos de 10%, e 10 dias simulados com a mesma seed devem dar razões idênticos. Aceita uma seed: `-- 4242`.
- Os testes usam slots de save próprios (`teste_*`) e não tocam na campanha do jogador.
- `balance_sim.gd` — simulação fiel (`FeiraSim`: os mesmos fregueses, filas e regras do jogo visível) com seis bots (`FeiraBot`: cauteloso, agressivo, ausente, investidor, imprudente, explorador) em 3 seeds; aceita dias e dificuldade (`-- 40 dificil`) e grava `user://balanceamento_<dificuldade>.csv`.
- `price_curve_test.gd` — varredura de preço: o lucro não pode dar saltos maiores que 25% entre degraus de 10%.
- `sink_test.gd` — 120 dias do bot investidor: o caixa parado fica abaixo de 30% do patrimônio.
- `roi_test.gd` — retorno de cada investimento feito no dia 25 (melhorias, Kombi, segunda banca, rádio, contrato) contra o cauteloso puro, e 120 dias de investidor, imprudente e explorador. Leva alguns minutos.
- **Integração contínua:** `.github/workflows/testes.yml` roda a suíte rápida a cada push e os testes de balanceamento toda noite (ou à mão, na aba Actions).

## Próximos passos sugeridos (roadmap fase 2–5)

Segunda banca / outras feiras, veículo próprio, contratos recorrentes com fornecedores, impostos
simplificados, mapa regional e o Grupo Vértice expandindo para outras cidades.
