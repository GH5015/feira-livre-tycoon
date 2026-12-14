# Estudo de referência: Big Ambitions e Capitalism 2 → Feira Livre Tycoon

13/12/2026 · análise estática com REA, sem executar nenhum dos dois jogos. Segunda rodada no mesmo dia: textos, tutoriais e interface dos dois jogos, comparados com o Feira rodando (seção 4.1, REF-18 a REF-26).

## Como ler

- **[OBSERVADO]**: está no arquivo do jogo (código .NET, tabelas de dados) ou no manual oficial.
- **[INFERIDO]**: conclusão minha a partir do observado.
- **[PROPOSTA]**: o que eu faria no Feira Livre.

As propostas usam IDs `REF-xx` e apontam para a fase e para os IDs da [AUDITORIA](AUDITORIA.md). Nada foi implementado: cada item precisa de autorização, como as fases.

O objetivo não é copiar os dois jogos. É tirar deles o que resolve problemas que o Feira Livre já tem: jogador que não entende por que vendeu pouco, sistemas novos pouco visíveis, longo prazo sem tensão, concorrência previsível, ajudantes sem história.

---

## 1. Resumo: as 6 ideias que mais valem

| # | Ideia | Vem de | Por que serve ao Feira |
|---|---|---|---|
| 1 | **Reputação em 4 eixos visíveis** (preço justo, atendimento, frescor, banca) | Big Ambitions | Hoje a reputação é um número só. Com os 4 eixos, o jogador vê o que o derrubou |
| 2 | **Barra "por que compraram"** por produto (preço × qualidade × freguesia), comparando as bancas | Capitalism 2 | É a melhor ferramenta de ensino de economia dos dois jogos, e o modelo do Feira já calcula esses termos |
| 3 | **Vendas por faixa de preço** + diagnóstico do gargalo do dia | Big Ambitions + Capitalism 2 | O sugerido deixa dinheiro na mesa (lucro máximo em 1,4×). O jogador descobre isso vendo onde parou de vender |
| 4 | **Caderno de pendências** e alertas no caixote ("alface acaba em ~40 min") | Big Ambitions | É como o jogo escala para 2 bancas e 3 feiras sem virar microgestão |
| 5 | **Eventos causados pelo próprio jogo** (ninguém vende X → procura; compra grande na CEASA → falta amanhã) | Big Ambitions | Dá ao CON-01 (12–15 eventos) eventos que nascem das decisões, não do sorteio |
| 6 | **Vértice com defesas reativas** (corta preço nos seus 3 mais vendidos, tenta levar seu ajudante, abre banca onde você cresceu) | Big Ambitions + Capitalism 2 | Dá rosto e intenção ao rival (GD-12) e acaba com o "volta com a próxima tática da lista" |

As ideias 1 a 4 são de apresentação: **não mexem no balanço** e cabem no que falta da Fase 4. As ideias 5 e 6 são conteúdo da Fase 5.

A segunda rodada (seção 4.1) achou problemas mais básicos, vistos com o jogo rodando: os painéis só abrem pelo teclado (REF-18), as caixas do tutorial e das missões cobrem um quarto da tela (REF-20), as falas dos fregueses não dizem a causa (REF-22) e o primeiro dia tem 18 passos de tutorial (REF-23). Os três primeiros são pequenos e vêm antes de tudo.

---

## 2. O que cada jogo faz

### 2.1 Big Ambitions (Unity/Mono, `BigAmbitions.dll`)

Simulador de negócios em Nova York: o jogador abre lojas, contrata, compra no atacado, importa e enfrenta rivais. A lógica está em C# compilado para .NET, por isso o REA leu nomes de tipos, campos, constantes e o IL dos métodos (4.226 tipos, 24.067 métodos).

**Demanda e preço** [OBSERVADO]
- Cada produto tem uma **demanda por bairro** (0 a 100) e um **número de vendedores** por bairro. Mais vendedores dividem a mesma demanda.
- **Preço máximo aceitável** = preço de referência do mercado (o menor entre o preço padrão e o menor preço praticado no bairro) × um fator da **classe social** do freguês. Se o jogador é o único vendedor do item no bairro (monopólio), o fator sobe 0,30.
- **Preço ótimo do bairro** = preço padrão × índice médio de preço do bairro (+0,30 com monopólio).
- Para a loja, a nota de **preço** é a porcentagem dos itens vendidos no dia anterior que estavam dentro do aceitável.

**Satisfação da loja** [OBSERVADO]
- Quatro eixos: **atendimento** (habilidade média de quem atendeu), **preço** (acima), **limpeza**, **instalação** (quantas "exigências" do freguês a loja cumpre: assento, banheiro, música, uniforme, decoração). A geral é a média dos quatro.
- A geral muda o fluxo de clientes: multiplicador = 1 + (geral − 50) / 100. Satisfação 100 traz 50% a mais de gente; satisfação 0, 50% a menos.
- Fluxo final = base × dia da semana × hora × propaganda × satisfação.

**Eventos de mercado** [OBSERVADO]
- Tipos: *Hype*, *Falta de produto*, *Produto em atraso*, *Compra grande do jogador*, *Vendedores demais*, *Negócio aberto*, *Negócio fechado*.
- Gatilhos configurados: produto sem ninguém vendendo no bairro por N dias gera *hype* (demanda sobe); depois do *hype* vem a falta; quando o jogador compra uma fatia grande do importador, nasce falta ou atraso; vendedores demais num produto derrubam a demanda dele.
- Aberturas e fechamentos viram notícia.

**Rivais** [OBSERVADO]
- Cada rival tem uma **linha do tempo** com entradas disparadas pelo número de negócios do jogador e pela fatia da renda semanal.
- Cada entrada ativa uma **defesa**: *corte de preço* nos produtos mais vendidos do jogador (teto de 90% e 12 dias), *baixa demanda* (abre até 10 negócios concorrentes) ou *contratar os melhores funcionários* (até 40 pessoas, salário até 33% maior).
- A agressividade tem níveis. O rival desiste quando a renda semanal do jogador passa de um limite.
- A concorrência genérica fecha negócios depois de 14 dias de renda baixa (com vida mínima de 21 a 40 dias) e abre negócios para um dos 3 itens mais procurados que ainda faltam.

**Gestão sem microgestão** [OBSERVADO]
- **Lista de tarefas** com 21 tipos (estoque baixo, estoque vazio, chão sujo, imposto a pagar, funcionário ocioso, funcionário insatisfeito, móvel quebrado, sem escala, falta funcionário…), cada uma com prioridade e prazo. Ícones de alerta aparecem em cima da prateleira (estoque baixo, muito baixo).
- **Gerentes**: o de preços sugere uma faixa mínima e máxima por item a partir do menor preço rival, com precisão que depende da habilidade dele, e avisa itens mal precificados. O de logística faz as entregas do depósito. O de RH substitui faltosos e treina.
- **Estimativa de renda semanal** antes de alugar um ponto: horas abertas × clientes por semana × lucro por produto − salários, descontando dias em que o item faltou por evento.

**Relatórios** [OBSERVADO]
- Por dia e por loja: clientes por hora, vendas por item e **quantas unidades saíram em cada preço**. Histórico de 16 dias.
- Demonstrativo por loja: vendas, mercadoria, salários, aluguel, marketing, **furto**, licenças, lucro. Resumo do dia em painel próprio.

**Funcionários** [OBSERVADO]
- Treino aumenta 10 pontos de habilidade e paga 70% do salário durante o curso.
- Mais de 14 h de trabalho por dia traz risco de doença; 20 h, doença certa.
- A habilidade só sobe com satisfação ≥ 80; abaixo de 20 o funcionário reclama.
- Saem por insatisfação, aposentadoria ou por serem levados por outro patrão. Negociação de salário com rodadas.

**Negociação** [OBSERVADO]
- Rodadas. O piso do negociador desce em degraus: 67% do intervalo, depois 33%, depois o mínimo. Há um **humor** que cai a cada oferta ruim, com um pouco de sorte, e frases de retorno por faixa ("impossível", "ruim", "aceitável").

**Metas** [OBSERVADO]
- Metas pessoais em **níveis**, ligadas às conquistas da Steam (renda semanal, clientes por dia, funcionário no nível máximo, impostos pagos…).

### 2.2 Capitalism 2 (C++ nativo, `Cap2.exe`, dados em `gameset/1STD.SET`)

O executável não traz textos nem fórmulas acessíveis sem descompilador, e o Ghidra não está instalado. O que importa estava em dois lugares: as **22 tabelas dBase** dentro de `1STD.SET` (lidas byte a byte; o REA mediu entropia 3,8, então é texto puro, sem compressão) e o **manual oficial** que vem na pasta.

**Por que o freguês escolhe** [OBSERVADO, manual p. 111]
- Nota geral = Qualidade × PesoQualidade / 60 + Marca × PesoMarca / 60 + (PreçoPadrão − PreçoVenda) / PreçoPadrão × PesoPreço.
- Cada produto tem seus pesos de **preço / qualidade / marca**, somando 100 [tabela `ITEM`]:

| Produto | Preço | Qualidade | Marca |
|---|---|---|---|
| Ovos, carnes congeladas | 45 | 45 | 10 |
| Pão, leite | 35 | 35 | 30 |
| Refrigerante | 30 | 20 | 50 |
| Cosméticos | 20 | 30 | 50 |
| Cigarro | 25 | 15 | 60 |
| Joias | 45 | 45 | 10 |

- Sempre existe um grupo **sensível a preço**: produto ruim e barato também vende. Dá para ganhar sendo o mais barato ou o melhor.
- A tela da loja mostra a nota como **barra colorida** (amarelo = preço, as outras cores = qualidade e marca) ao lado da média da cidade e da fatia de mercado. Isso ensina sozinho por que alguém vende mais.

**Marca = conhecimento + fidelidade** [OBSERVADO, manual pp. 113–119]
- O **conhecimento** sobe com propaganda, tempo de mercado, distribuição e base de clientes.
- A **fidelidade** só nasce de compra e uso: sobe com qualidade boa e **constante**; uma experiência ruim derruba e pode deixá-la negativa.
- O manual descreve 4 cenários. Propaganda pesada com produto ruim dá pico de vendas e depois queda. Produto bom sem propaganda começa devagar e cresce.

**Concorrentes locais** [OBSERVADO]
- Lojas que não aparecem no mapa, mas têm fatia de mercado, preço, qualidade e marca próprios. A competência delas é ajustável na configuração da partida.

**Economia da cidade** [OBSERVADO]
- **Nível de gasto** (disposição a comprar), **nível salarial** (custo de mão de obra) e **clima econômico**: Boom, Próspero, Normal, Recessão, Pânico.
- Produtos de alta **necessidade** (pasta de dente) sofrem pouco com o nível de gasto; os de baixa (carro) sofrem muito. Cada produto tem índice de necessidade e de luxo (0 a 9).
- Abrir negócios aquece a cidade; fechar demais a leva à recessão.

**Delegar a um gerente (COO)** [OBSERVADO, manual Cap. 8]
- **Política de preço**: *normal* (nota igual à da concorrência), *agressiva* (~10 pontos acima), *muito agressiva* (~20 acima, guerra de preços). Com demanda maior que oferta, o gerente sobe o preço em qualquer política.
- O gerente tem **caráter** (conservador, moderado, agressivo, muito agressivo), **atitude** com o jogador (piora se você recusa aumento ou demite), pede aumento conforme a personalidade e pode pedir as contas.
- **Experiência** do gerente numa área sobe o nível das unidades que ele administra.

**IA e configuração da partida** [OBSERVADO, tabelas `PERSON` e `TUT`]
- 64 personas com caráter, 13 preferências, salário e experiência por área (varejo, agricultura, indústria, P&D, propaganda, treino).
- A partida personalizada escolhe: número de rivais, capital deles, agressividade, experiência, ver segredos deles, competência dos concorrentes locais, frequência de eventos aleatórios, ano inicial, importações e **metas configuráveis** (prazo em anos, valores financeiros, domínio de produtos).

**Safra e unidades** [OBSERVADO]
- Cada cultura tem mês de plantio e de colheita, temperatura e chuva [tabela `FARMCROP`].
- Unidades da loja têm nível 1 a 9, que sobe com experiência e treino (produtividade de 100% a 500%). O manual traz uma tabela de **diagnóstico de gargalo**: capacidade no pico, oferta insuficiente ou demanda baixa.

---

## 3. O que o Feira Livre já tem (para não repetir)

| Sistema | Big Ambitions / Capitalism 2 | Feira Livre hoje |
|---|---|---|
| Escolha da banca | Nota com pesos / preço aceitável por classe | **Já é mais fino**: logit com disposição a pagar, qualidade, reputação, fidelidade, fila e ruído (`demand_model.gd`, `customer_mind.gd`) |
| Classe social por bairro | Classe e índice de preço por bairro | **Equivalente**: 3 feiras com mistura de perfis de freguês (`markets.json`) |
| Demanda não atendida | Não tem por item | **Já tem e é melhor**: faltou, achou caro, recusou pela qualidade (UX-06) |
| Preço dos rivais | Gerente de preço / relatório | Painel M mostra as plaquinhas de todos e a participação |
| Sazonalidade | Plantio e colheita | `peak_months` mexe no preço e na oferta do atacado, mas **não aparece para o jogador** |
| Eventos | Mercado causado pelo jogador | Só clima e quebra de safra sorteada (18%, 2 dias) |
| Rival principal | Linha do tempo + defesas | Vértice volta com a próxima tática da lista e desiste após 3 dias perdendo |
| Delegação | Gerentes de preço, logística, RH; COO | Regra de pechincha; segunda banca com preço fixo |
| Funcionários | Treino, cansaço, satisfação com causa, assédio | Atributos e satisfação, que só muda com o pagamento; sem evolução |
| Relatórios | Vendas por preço, clientes por hora, demonstrativo por loja | DRE, balanço, 14 dias de histórico, relatório por produto no fechamento |
| Metas | Em níveis, ligadas à Steam | 7 metas da região, sem níveis |

---

## 4. Propostas

Esforço: **P** até 2 dias, **M** 3 a 7 dias, **G** mais que isso. "Balanço" diz se precisa refazer as simulações (`balance_sim`, `sink_test`, `roi_test`).

### Bloco A: apresentação e ensino (Fase 4, sem mexer no balanço)

**REF-01 · Reputação em 4 eixos** — de Big Ambitions · M · balanço: não
- **Feito em 13/12/2026** (seção I da auditoria). O eixo "Banca" segue informativo até o REF-16.
- **Hoje:** a satisfação de cada venda (`ShoppingService`, linhas 33 a 38) já é uma soma de termos: preço (disposição a pagar − preço), qualidade contra a exigência do freguês, pechincha, espera na fila, atendimento do ajudante e fiado. Só o total vira reputação e fidelidade; os termos se perdem.
- **Proposta:** guardar esses termos agrupados em 3 eixos, como média móvel dos últimos dias, e mostrar um quarto só como informação:
  - **Preço justo**: o termo de preço.
  - **Atendimento**: espera, ajudante, pechincha e fiado, mais as desistências.
  - **Frescor**: o termo de qualidade.
  - **Banca** (informativo no início): melhorias e organização. Só passa a contar se o REF-16 entrar.
  A conta da reputação não muda: os eixos só mostram de onde veio cada ponto. Na banca, as barrinhas e a frase "o que mais pesou hoje".
- **Pronto quando:** a soma dos eixos reproduz a satisfação de cada venda (teste unitário), a `fidelity_test` continua com divergência 0%, e o painel da banca mostra os eixos e a causa do dia.

**REF-02 · Barra "por que compraram"** — de Capitalism 2 · M · balanço: não
- **Feito em 13/12/2026** (seção I da auditoria).
- **Hoje:** o painel M mostra preços e participação, mas não o motivo.
- **Proposta:** para cada produto e banca, decompor a utilidade que `DemandModel.evaluate` calcula, para um freguês típico de cada perfil, em três cores:
  - **Preço**: a disposição a pagar "neutra" menos o preço.
  - **Qualidade**: quanto a qualidade do lote muda a disposição a pagar.
  - **Freguesia**: a parte da reputação e da fidelidade na disposição a pagar, mais os termos que já são somados (fidelidade, pregão, toldo, rádio, fila).
  Qualidade e reputação entram multiplicando a disposição a pagar (`willingness_to_pay`), por isso a parcela de cada uma é a diferença para o fator neutro. Uma barra por banca, a sua em destaque. A Cida explica numa lição: "a Dona Fátima vende rúcula mais cara porque a dela é melhor; a sua ganha no preço".
- **Por que vale:** o modelo do Feira já é mais rico que o do Capitalism 2. Só falta mostrar.
- **Pronto quando:** a barra é calculada com o mesmo código da decisão (não uma cópia) e um teste confere que as três parcelas somam a utilidade sem o ruído do freguês.

**REF-03 · Vendas por faixa de preço e gargalo do dia** — de Big Ambitions (vendas por preço) e Capitalism 2 (diagnóstico) · P · balanço: não
- **Proposta:**
  1. Registrar por produto quantas unidades saíram em cada preço e em que preço os fregueses recusaram. No relatório do fechamento: "tomate: 30 a R$ 4,50 · 12 a R$ 5,00 · 9 recusaram a R$ 5,50".
  2. Classificar o maior problema do dia: **faltou mercadoria** (esgotou antes da xepa), **faltou gente** (fila e desistência), **preço** (muitos "achou caro"), **pouco movimento** (chuva, feira vazia). Usa dados que já existem.
- **Por que vale:** a auditoria mostra que o lucro máximo está em 1,4× o sugerido. Ver vendas por preço é como o jogador descobre isso sem ninguém contar.
- **Pronto quando:** o relatório mostra a faixa de preço e o gargalo, que vão no save e cabem em 7 dias de histórico.

**REF-04 · Caderno de pendências e alertas no caixote** — de Big Ambitions · M · balanço: não
- **Feito em 13/12/2026** (seção I da auditoria).
- **Proposta:** uma lista fixa no HUD, com prioridade e prazo:
  - Estoque acabando, com previsão pela velocidade de venda: "alface acaba em ~40 min".
  - Lote vencendo amanhã.
  - Parcela ou conta vencendo em 2 dias.
  - Ajudante faltou ou está insatisfeito.
  - Segunda banca sem mercadoria para amanhã.
  - Contrato acabando.
  - Na banca, um ícone sobre o caixote quando está baixo ou muito baixo.
- **Por que vale:** é como o jogo cresce para 2 bancas e 3 feiras sem virar uma caça a painéis. Também ajuda o GD-10 a ensinar no momento certo.
- **Pronto quando:** cada tipo de pendência tem teste que a cria e a resolve, e nenhuma pendência fica aberta depois de resolvida.

### Bloco B: conteúdo e sistemas (Fase 5)

**REF-05 · Eventos de mercado causados pelo jogo** — de Big Ambitions · M · balanço: sim
- **Feito em 13/12/2026** (seção I da auditoria).
- **Proposta** (entra no CON-01, "12–15 eventos com decisão"):
  - **Procura reprimida:** produto que nenhuma banca vende numa feira por 3 dias de feira ganha procura extra por alguns dias. Liga com o "não acharam" do UX-06.
  - **Compra grande na CEASA:** levar mais de ~40% do estoque de um fornecedor deixa o produto mais caro e escasso no dia seguinte. É consequência da própria jogada e freia o açambarcamento.
  - **Saturação:** quando as 4 bancas vendem o mesmo produto, a procura por banca cai e sai a notícia "guerra do tomate".
  - **Notícias:** aberturas, fechamentos e retornos do Vértice viram uma "rádio da feira" curta.
- **Pronto quando:** cada evento tem gatilho testado, decisão do jogador e efeito medido no `balance_sim`. Nenhum bot ganha só provocando eventos.

**REF-06 · Vértice com defesas reativas** — de Big Ambitions (linha do tempo e defesas) e Capitalism 2 (caráter da IA) · M · balanço: sim
- **Feito em 13/12/2026** (seção I da auditoria).
- **Hoje:** `_vertice_return` aplica a próxima tática da lista; `_vertice_pressure` decide a desistência.
- **Proposta:** uma linha do tempo de gatilhos ligados ao que **você** faz, cada um com fala do Augusto:
  - **Corte de preço:** se você domina um produto, o Vértice baixa o preço nos seus 3 mais vendidos por N dias.
  - **Assédio:** se você contrata um ajudante bom, o Vértice oferece mais dinheiro a ele. Você cobre ou deixa ir.
  - **Expansão:** quando você abre a segunda banca ou chega à terceira feira, ele abre banca lá.
  - **Desistência:** por faixa de vitória, não só "3 dias seguidos".
  A intensidade (teto de desconto e duração) depende da dificuldade.
- **Pronto quando:** cada defesa dispara no `balance_sim` em pelo menos uma seed; o bot cauteloso ainda vence no Normal; cada retorno e cada defesa tem diálogo próprio (critério do GD-12).

**REF-07 · Caráter dos concorrentes e Modo Livre configurável** — de Capitalism 2 · M · balanço: sim
- **Proposta:**
  - Dar a Seu Jorge, Dona Fátima e Vértice um **caráter** explícito (conservador, moderado, agressivo) que decide quando investem, quando entram em guerra de preços e quanto caixa guardam. Mostrar no painel M: "Seu Jorge, conservador: só investe com caixa folgado".
  - O Modo Livre (GD-07) ganha as abas que o Capitalism 2 tem: número de rivais, capital deles, agressividade, concorrência de fora da feira (ver REF-14), frequência de eventos, dinheiro inicial e metas (prazo, patrimônio, participação).
- **Pronto quando:** duas partidas com configurações diferentes geram resultados distintos no `balance_sim`, e o caráter muda o comportamento de forma mensurável.

**REF-08 · Política de preço delegada e "olho de feirante"** — de Capitalism 2 (política do COO) e Big Ambitions (precisão do gerente) · M · balanço: sim
- **Hoje:** a segunda banca copia o preço da plaquinha da principal e, sem ele, usa o sugerido (`ExpansionService.branch_price`). Não reage à procura nem aos vizinhos dela. `player.xp` sobe com pechinchas (`customer_mind.gd:283, 293`) e não serve para nada (GD-08).
- **Proposta:**
  - Para a segunda banca, e para a principal quando você sai: política **acompanhar a feira**, **abaixo dos outros** (volume) ou **caprichado** (preço alto, qualidade alta). Com mais procura que mercadoria, o ajudante sobe o preço sozinho.
  - A precisão depende do ajudante: um ajudante bom acerta o preço, um novato erra para os dois lados.
  - O XP do jogador vira "olho de feirante": melhora a precisão do preço sugerido. Isso resolve o GD-08.
- **Pronto quando:** a segunda banca com política certa lucra mais que com preço fixo no `roi_test`, e o XP tem efeito visível e testado.

**REF-09 · Ajudantes que crescem** — de Big Ambitions e Capitalism 2 · M · balanço: sim
- **Proposta:**
  - Experiência por dia trabalhado, que só cresce com satisfação boa.
  - Treino pago: um dia com salário reduzido e o ajudante fora da banca.
  - Cansaço: jornada longa (feira + segunda banca + entrega) aumenta a chance de falta.
  - Pedido de aumento conforme a personalidade: aceitar, recusar ou negociar. Recusar piora a atitude.
  - O Vértice pode tentar levá-lo (REF-06).
  - Satisfação com causa visível: "salário abaixo do combinado", "trabalhou 6 dias seguidos".
- **Pronto quando:** um ajudante bem cuidado vale mais em 30 dias que um novo (medido), e nenhum ajudante vira dominante.

**REF-10 · Calendário econômico e produtos básicos × supérfluos** — de Capitalism 2 · P–M · balanço: sim
- **Proposta:**
  - Orçamento do freguês maior na semana do pagamento (5º dia útil) e menor no fim do mês; 13º em dezembro; datas comemorativas (Festa Junina, Natal, Semana Santa) com produtos em alta. Liga com o GD-06.
  - Cada produto ganha um índice de **necessidade**: batata, feijão e arroz quase não caem no fim do mês; morango, rúcula e queijo caem mais.
  - Mostrar a safra no fornecedor ("em safra", "entressafra"), já que `peak_months` existe e não aparece para o jogador.
- **Pronto quando:** o calendário aparece no HUD e no fornecedor, e o `balance_sim` mostra a oscilação sem quebrar as metas de dificuldade.

**REF-11 · Conhecida × querida (a "marca" da banca)** — de Capitalism 2 · M · balanço: sim
- **Proposta:** separar **quanta gente conhece a banca** de **quanta gente volta**:
  - Pregão, rádio, panfleto, tempo de feira e número de feiras no circuito trazem gente nova.
  - Só a qualidade constante faz voltar; mercadoria passada derruba a volta, e pode deixar o freguês "de mal" com a banca.
  - Propaganda com mercadoria ruim dá pico e depois queda.
- **Por que vale:** dá à rádio o "momento certo" que a auditoria pede (seção H: a rádio não se paga quando repetida). Ela traz gente nova, mas só compensa com a banca boa.
- **Pronto quando:** o `roi_test` mostra rádio com retorno positivo para banca de boa reputação e negativo para banca ruim.

**REF-12 · Simular antes de investir** — de Big Ambitions (estimativa de renda) · M · balanço: não
- **Proposta:** no painel de melhorias e de expansão, um botão "Simular a semana" que roda a `FeiraSim` sem tela (ela já é determinística e fiel ao jogo) com e sem o investimento, e mostra a diferença estimada em 7 dias. Kombi, segunda banca, feira nova, contrato, cada melhoria.
- **Por que vale:** é um diferencial raro no gênero e mostra que investir compensa (a percepção que o ECO-07 tentava corrigir).
- **Pronto quando:** a estimativa roda em menos de 1 s, não muda o estado da campanha (teste com hash do save) e erra menos de 25% em relação ao resultado real em 3 seeds.

**REF-13 · Metas em níveis, que viram conquistas** — de Big Ambitions · P · balanço: não
- **Proposta:** cada meta da região ganha bronze, prata e ouro (ex.: segunda banca lucrando 7, 21 e 60 dias). Os níveis viram as 10 a 20 conquistas do PUB-08.
- **Pronto quando:** as metas aparecem com nível no painel J e cada uma tem teste.

### Bloco C: avaliar depois do playtest

**REF-14 · Concorrência de fora da feira** — de Capitalism 2 (concorrentes locais) · M · balanço: sim, alto
- O supermercado e o sacolão do bairro como uma **opção externa** na escolha do freguês: se a feira inteira está cara, uma parte compra fora. Abre um evento natural ("promoção de hortifrúti no supermercado") e é um botão no Modo Livre. O risco é mexer em todo o balanço, por isso vem depois.

**REF-15 · Negociação na CEASA com humor e rodadas** — de Big Ambitions · P–M
- Seu Tonhão mostra o humor (rosto) e responde por faixa ("isso aí nem pagando o frete"). Duas ou três rodadas, piso que desce em degraus, relacionamento que sobe com acordos justos. Hoje é uma tentativa por dia.

**REF-16 · Perdas na banca** — de Big Ambitions (furto, limpeza) · M
- Freguês apalpando a fruta baixa a qualidade nas horas cheias (o expositor protege); "mão leve" no pico; banca bagunçada pesa no eixo "Banca" do REF-01. Só vale se o playtest mostrar que isso parece justo e não só punição.

**REF-17 · Recuperação na derrota do Capítulo 1** — decisão de design
- Hoje a dívida em aberto no dia 20 encerra a campanha. Uma alternativa no Tranquilo e no Normal: a cooperativa renegocia com juros piores e a história segue com o Vértice dono da dívida. O criador de Two Point Hospital defende que o jogador possa se recuperar de um erro ([registro no GameGene](https://gamegene.app/library/records/claims/5c540bda-5c38-406d-a791-ed1f0fe91e25)). Isso muda a narrativa, então a decisão é sua.

---

## 4.1 Segunda rodada: interface, texto e arte

**O que foi visto**
- **Feira:** o `tests/screenshot_tour.gd` rodou com janela e gerou 14 telas (menu, feira, banca, finanças, concorrência, CEASA, pausa, opções, vitória). O tour grava no espaço `teste_tour`. O hash de `campanha.json` e do `.bak` foi conferido antes e depois e não mudou.
- **Big Ambitions:** os textos em inglês (`StreamingAssets/locale/en.json`, 6.054 chaves), o catálogo de pacotes do Unity e os pacotes das missões do tutorial, abertos por um leitor próprio de UnityFS, só para leitura. As telas oficiais da página da Steam são de divulgação, sem interface; a arte 3D realista não serve de referência para o pixel art do Feira.
- **Capitalism 2:** os roteiros dos 8 tutoriais (`tutorial/tut0X.des` e `.res`), os 61 arquivos de cenário prontos (`scenario/`) e as imagens do manual, pequenas demais para avaliar arte.

**O que os dois fazem com texto e ensino** [OBSERVADO]
- **Mentor com voz própria e tutorial longo.** O Big Ambitions tem uma cadeia de cerca de 50 missões, do primeiro apartamento até importação e fábrica. Cada missão abre com um recado curto e bem-humorado do tio mentor, com piadas que voltam ao longo do jogo, e traz uma lista de objetivos marcáveis. Em cinco pontos o jogo para e o mentor diz algo como "me liga quando estiver pronto": quem decide quando aprender a próxima parte é o jogador.
- **O tutorial protege o primeiro sucesso.** As missões têm campos de reforço de procura (`minDemandBoostTarget`, `maxDemandBoostTarget`) e um para pular checagens quando o jogador já está adiantado (`skipChecksIfPlayerIsAhead`). [INFERIDO: o reforço serve para o primeiro negócio não fracassar; vi os campos, não os valores.]
- **A seta aponta para a interface.** Cada etapa pode apontar um botão exato da tela (o caminho do botão fica gravado na missão), com regras para sumir. O Capitalism 2 faz o mesmo com um retângulo de destaque por etapa e tem mensagens de erro específicas para a ação errada ("você já vende esse produto").
- **O freguês diz a causa.** O Big Ambitions tem uma fala para cada motivo de insatisfação: preço alto do item X, item em falta, fila cheia, sem caixa, sem cesta, sem balança (na loja de hortifrúti), loja suja, sem banheiro, sem música. Uma das dicas da tela de carregamento é justamente "observe o que os fregueses dizem".
- **Os rivais têm um arco.** Cada rival tem falas de chegada (boas-vindas com um aviso), ativação (você passou do limite), uma por tática (corte de preço, compra do seu estoque, loja igual à sua ao lado, assédio dos seus funcionários, cada uma com variantes), trégua (se você recuar) e rendição. Um ícone no HUD mostra a tática ativa e os dias que faltam.
- **O funcionário dá ultimato com prazo.** "O rival me ofereceu emprego; se não me treinar/der aumento até amanhã, eu vou." Aceitar, recusar e deixar expirar têm resposta própria.
- **Eventos dizem a duração.** "Falta de X no fornecedor, deve durar N dias."
- **Acesso por mouse a tudo.** No Big Ambitions os relatórios ficam em aplicativos de um celular; no Capitalism 2, numa barra de ícones no rodapé. Os atalhos de teclado são só um caminho a mais.

**O que as telas do Feira mostram** [OBSERVADO]
- A linha de atalhos no rodapé é um texto (`ui_root.gd:198`), não botões. Finanças, estoque, concorrência, fornecedores, melhorias e missões só abrem pelo teclado (`_unhandled_input`, `ui_root.gd:1394`). Quem joga só com mouse, ou no Steam Deck, não acha esses painéis.
- As caixas do Caderno da Cida (esquerda) e das Missões (direita) ficam abertas o tempo todo e cobrem quase um quarto da tela; a de Missões esconde a placa de uma rua. A barra do topo passa da borda em 1600 px (UX-03, já conhecido).
- O painel da banca tem 4 botões de preço por produto (−50, −10, +10, +50): 32 botões laranja com 8 produtos. Ele mostra referência, sugerido e margem, mas não o menor preço da feira, que só aparece no painel M.
- O tutorial tem 18 passos no primeiro dia, do andar até melhorias e orelhão. A seta aponta só para lugares do mundo, não para botões da interface. Os passos já fazem algo parecido com o "pular se adiantado": eles checam o estado do jogo (`tutorial.gd`, `is_done`).
- As lições da Cida (GD-10) têm a voz certa ("Meu bem…") e terminam com "Para fazer agora", mas essa ação não vira objetivo marcável.
- Os fregueses já falam e pensam (balão, ícone do produto, barra de paciência na fila). As falas de recusa são genéricas ("Tá caro, hein!"). Não há fala quando o produto falta nem quando o freguês desiste da fila.
- As plaquinhas de preço desenhadas na própria banca são um ponto forte: a informação está no mundo, como o Big Ambitions faz com os ícones sobre as prateleiras.

### Bloco D: interface e ensino (Fase 4, sem mexer no balanço)

**REF-18 · Painéis abertos pelo mouse** — Big Ambitions (celular) e Capitalism 2 (barra de ícones) · P
- **Feito em 13/12/2026** (seção I da auditoria).
- **Proposta:** trocar a linha de atalhos por uma fileira de ícones clicáveis com a letra do atalho embaixo (Finanças F, Estoque I, Ajudantes H, Fornecedores P, Concorrência M, Melhorias B, Missões J, Ajuda F1). O mesmo `_toggle` do teclado.
- **Pronto quando:** todos os painéis abrem e fecham só com o mouse, e o `smoke_test` clica em cada ícone. É a base do UX-05 (controle) e do Steam Deck.

**REF-19 · Preço mais fácil de mexer na banca** — Big Ambitions (faixa sugerida a partir do menor preço rival) · P–M
- **Feito em 13/12/2026** (seção I da auditoria).
- **Proposta:** um controle de preço por linha: clicar no valor para digitar, roda do mouse para ±10 centavos e Shift para ±50. Os 4 botões saem. Entra uma coluna "menor na feira" com o nome de quem cobra, e a margem fica verde/amarela/vermelha.
- **Pronto quando:** dá para ajustar os 8 preços sem sair do painel e sem abrir o M, e o teste de interface cobre digitar, rolar e teclas.

**REF-20 · Caixas do HUD recolhíveis** — Big Ambitions (lista de objetivos compacta) · P
- **Feito em 13/12/2026**, exceto a barra do topo (resto do UX-03).
- **Proposta:** o Caderno e as Missões viram uma faixa de uma linha ("Passo 2/18: Fale com a Dona Cida ▸") que abre ao passar o mouse ou com uma tecla, e se recolhem sozinhas quando um painel abre. Junto com o UX-03.
- **Pronto quando:** em 1280, 1600 e 1920 px nenhuma placa de rua, banca ou botão fica coberto (verificado pelo `screenshot_tour`).

**REF-21 · Seta que aponta botões** — Big Ambitions e Capitalism 2 · P–M
- **Feito em 13/12/2026** (seção I da auditoria).
- **Proposta:** o campo `target` do tutorial passa a aceitar um botão de painel (por exemplo "Usar preços sugeridos", "Descarregar carrinho", "Encerrar dia"), com um contorno pulsante. Cada passo ganha uma frase para o erro mais comum ("esse produto já está na banca").
- **Pronto quando:** todos os passos que pedem um clique na interface apontam o botão, e o tour mostra o destaque.

**REF-22 · Freguês que diz a causa** — Big Ambitions · P
- **Feito em 13/12/2026**, sem a fala de fidelidade ("Volto amanhã!"), que depende do REF-11.
- **Proposta:** falas que nomeiam produto, preço e comparação, usando o que o `DemandModel` já sabe: "Tomate a R$ 10,90? No Seu Jorge tá 7,80." / "Não tem alface hoje?" / "Essa fila não anda…" (ao desistir) / "Volto amanhã!" (fidelidade subiu). O balão some rápido e não fala por cima da pechincha. Ensina o REF-02 e o REF-03 pelo mundo, sem painel.
- **Pronto quando:** cada motivo de perda do relatório (faltou, caro, qualidade, fila) tem fala própria, e um teste confere que o preço citado é o da banca vizinha.

**REF-23 · Ensino em capítulos com o orelhão** — Big Ambitions (pontos de "me liga") e Capitalism 2 (tutoriais separados) · M
- **Feito em 13/12/2026** (seção I da auditoria). Falta medir em playtest o critério do GD-10.
- **Proposta:**
  - O primeiro dia ensina o essencial: andar, Cida, CEASA, comprar, montar, atender, pechinchar, encerrar (8 passos).
  - Ajudante, pedidos por telefone, melhorias, xepa e concorrência viram "capítulos" que o jogador puxa quando quiser, ligando para a Cida no orelhão que já existe no mapa. A Cida também liga quando o sistema fica importante, como as lições fazem hoje.
  - Cada lição ganha 1 a 3 objetivos marcáveis e uma pequena recompensa (reputação ou um conselho).
- **Pronto quando:** um jogador novo termina o primeiro dia com no máximo 8 passos, nenhum sistema fica sem lição, e o critério de playtest do GD-10 (≥ 70% usam 3 sistemas antes do dia 30) continua sendo a meta.

### Bloco E: conteúdo (Fase 5)

**REF-24 · Arco de falas dos rivais e do ajudante** — Big Ambitions · M · complementa o REF-06
- **Feito em 13/12/2026** para as táticas que existem hoje (guerra de preços, posturas, volta e saída do Vértice) e o assédio ao ajudante. As defesas novas do REF-06 ainda não existem; quando entrarem, ganham falas aqui.
- **Proposta:**
  - Augusto Valença, Seu Jorge e Dona Fátima ganham falas de chegada, aviso, uma por tática (com 2 ou 3 variantes), trégua e rendição.
  - No HUD, um ícone da tática ativa com os dias que faltam ("Vértice: tomate a preço de custo, 4 dias").
  - O ajudante avisa quando recebe proposta: "o Vértice me ofereceu R$ X; cobre?". Aceitar, recusar e deixar passar têm resposta.
- **Pronto quando:** toda tática do REF-06 tem ao menos 2 falas, e o ícone aparece e some no dia certo (teste).

**REF-25 · Feira enfeitada pelo calendário** — Big Ambitions (decoração de Natal e Halloween) · M (arte)
- **Proposta:** a campanha começa em 1º de dezembro, então Natal é a primeira data que o jogador vê. Enfeites de Natal na feira em dezembro, bandeirinhas e fogueira em junho, e produtos em alta na mesma data (liga com o REF-10 e o GD-06). É arte barata em pixel art e deixa o calendário visível sem painel.
- **Pronto quando:** cada data tem enfeite, produtos em alta e uma linha da Cida; o `screenshot_tour` mostra a feira enfeitada.

**REF-26 · Desafios curtos** — Capitalism 2 (cenários com meta) · M
- **Proposta:** 5 a 8 partidas curtas com objetivo e prazo, reaproveitando a configuração da campanha: "Domine o tomate em 7 dias", "Pague a dívida sem fiado", "Três feiras em duas semanas", "Sobreviva à quebra de safra". Servem de modo extra, de demo de festival e de material de playtest. Andam junto com o Modo Livre (REF-07).
- **Pronto quando:** cada desafio tem vitória e derrota testadas e um bot que o vence no Normal.

**Nota para a página da Steam:** as telas de divulgação do Big Ambitions sempre mostram o lugar cheio de gente. As do Feira ficariam melhores no pico da manhã, com fila nas bancas e balões de fala, do que na abertura vazia que o tour captura hoje.

---

## 5. O que não trazer

| Sistema | Onde está | Por que não |
|---|---|---|
| Vida pessoal (sono, fome, academia, saúde) | Big Ambitions | Foge da fantasia de feirante e multiplica a interface. A energia do Feira já cumpre esse papel |
| Decoração de interiores e plantas de loja | Big Ambitions | O diferencial do Feira é a banca na rua e a leitura da freguesia, não o editor |
| Imóveis, bolsa, fusões e aquisições | Os dois | Já estão como "futuro opcional" na auditoria. Pesados demais para o escopo |
| Cadeia de produção completa (fazenda → fábrica → loja) | Capitalism 2 | Fica no futuro. Uma versão leve (horta própria ou contrato com produtor) cabe num Capítulo 3 |
| Impostos detalhados e cassino | Big Ambitions | Muito sistema para pouco jogo. A taxa da feira e as contas já fazem esse papel |
| Layout de unidades 3×3 | Capitalism 2 | Bom para corporação, abstrato demais para banca |

---

## 6. Ordem sugerida

1. **Agora (resto da Fase 4), os pequenos:** REF-18 (painéis pelo mouse), REF-20 (HUD recolhível, junto com o UX-03), REF-22 (falas com causa) e REF-03. São pequenos e são o que um jogador novo sente primeiro.
2. **Fase 4, em seguida:** REF-19, REF-21, REF-01, REF-02, REF-04 e REF-23. Todos ajudam o playtest externo e nenhum pede novo balanço.
3. **Fase 5, primeiro:** REF-05 e REF-06 com o REF-24 (eventos, Vértice e as falas deles, o coração do CON-01 e do GD-12), depois REF-10 com o REF-25, e o REF-11.
4. **Fase 5, depois:** REF-08 e REF-09 (pessoas e delegação), REF-12, REF-07 e REF-26 com o Modo Livre, REF-13 com o PUB-08.
5. **Depois do playtest:** REF-14 a REF-17.

---

## Anexo: evidência e limites

**Arquivos analisados**

| Arquivo | SHA-256 | Como |
|---|---|---|
| `Big Ambitions_Data/Managed/BigAmbitions.dll` (Unity Mono, .NET) | `9427561b81aaab2ada09c22a3c98dd9a4017a65225b389513885bf336852e911` | REA: `inspect_managed_artifact`, `inventory_managed_features` (enums e constantes passadas nas chamadas), `inspect_managed_members` em lotes de tipos selecionados (o assembly inteiro passa do limite de 64 MiB), leitura das âncoras de IL dos métodos de satisfação, preço, mercado, rivais, gerentes e funcionários |
| `Capitalism 2/Cap2.exe` (PE32 nativo) | `35aabdbde513681553cfdc8e3a913ec9dcd3de22532bb03c1b372103649759d8` | REA: `inspect_pe_resources` (só ícones, sem textos) |
| `Capitalism 2/gameset/1STD.SET` | `8d272e59480276ee1eee7e02155e73c7ace152f6b559aa02d890a9f0e0f31d8c` | REA: `inspect_byte_entropy` (3,78) + leitura das 22 tabelas dBase (`ITEM`, `PERSON`, `FARMCROP`, `TUT`…) por script próprio, somente leitura |
| `Capitalism 2 Manual.pdf` | `48ba5987c43ea71484a25ec32eab0df2d4a9ddb4569fd3cee2f879c4ea908cac` | texto extraído com `pdftotext`; imagens JPEG embutidas extraídas por script próprio |
| `Big Ambitions_Data/StreamingAssets/locale/en.json` | `310445972573647a0ce8964dc4596666ff781c6f16843b2a116ee75783f72bf6` | leitura do JSON (6.054 chaves), agrupado por área: tutorial, falas, rivais, alertas, eventos |
| `Big Ambitions_Data/StreamingAssets/aa/catalog.json` | `a1b7cd0e923ab03ebb093549efa3ff82e86380adc6d3ef6b34aaaeffd2b2ecfc` | lista dos pacotes e caminhos dos recursos (missões, metas, rivais, loja de hortifrúti) |
| pacote `questestablishfirstbusiness` | `f6db0c98f880ca687d09daa3386a191d4e45acd4b9e1c756c94ecaf6d7299bfd` | descompressão UnityFS (LZ4) por leitor próprio; nomes de campos e caminhos de botões das missões |
| `Big Ambitions_Data/Managed/HGPlugins.dll` | `7c0d57b839d03cd385efd1ff675fff64999050e27a5866e8882be4977400fb96` | textos da DLL, para achar onde ficam as traduções (`locale/*.json`) |
| `Capitalism 2/tutorial/tut01.res` (e os outros 7) | `009f5965daca850fe83469f6bb7f2da77ba8a75621f9e4dc7b5e8c5e6e65864c` | roteiro do tutorial em texto: mensagem, ação esperada, área destacada e erro por etapa |
| Telas do Feira (`tests/screenshot_tour.gd`) | — | 14 PNG na pasta temporária da sessão; save da campanha conferido por hash antes e depois |

**Registros de evidência do REA (Big Ambitions)**

| Operação | ID |
|---|---|
| `inspect_managed_artifact` | `ev_39ade5554850bbee1275aa569c776e6044deafabfba6fdd34447e4cd2802b258` |
| `inventory_managed_features` | `ev_3fb475c2486164d4a54fd1d25a8b306d3da8a94fe191d97efa2f8eaaf09c6edb` |
| `inspect_managed_members` (lote 1) | `ev_2caff29f2f1c31b01ca347a5cf02af656ed7a991cee1dea30fa37fe2dbdee15d` |
| `inspect_managed_members` (lote 2) | `ev_9758ec20bb897c521e9d91f5fac0d6b57cb5e6a5603b3ede858118c97c0a7bf7` |
| `inspect_managed_members` (lote 3) | `ev_8299f8060337abe643b0b8840ef7eec978e8176cdedb6998be477f38d8f10fe9` |
| `inspect_managed_members` (lote 4) | `ev_eb6e83d959390ba670002ff4add274e8d8b709afe48bcbd3935545d112228cff` |

Os pacotes exportados ficaram na pasta temporária da sessão (`rea_ba_1.json` a `rea_ba_3.json`), fora do projeto. Uma limpeza do sistema pode apagá-los.

**Limites**
- **Nenhum dos dois jogos foi executado.** O Big Ambitions analisado é uma cópia não oficial (SteamGG); rodar um executável de origem não confiável fica fora do que eu faço, mesmo com autorização. O Capitalism 2 é a versão da GOG e poderia ser rodado, mas não foi preciso: o manual, os roteiros dos tutoriais e as tabelas cobrem os sistemas, e a arte de 2001 não é referência para o pixel art do Feira. O único jogo executado foi o próprio Feira.
- Tudo o que vem dos dois jogos foi lido nos arquivos. As constantes vêm de declarações no código ou de valores carregados no IL. Valores que o Big Ambitions lê de arquivos de dados do Unity (pesos de bairro, preços padrão) não foram lidos.
- O `Cap2.exe` não foi descompilado (o Ghidra não está instalado). As fórmulas do Capitalism 2 vêm do manual oficial e das tabelas de dados, não do código.
- Os efeitos no Feira são estimativas até passarem pelas simulações do projeto (`balance_sim`, `sink_test`, `roi_test`).
- Nenhum código, texto ou arte dos dois jogos foi copiado para o projeto. O estudo usa só a estrutura dos sistemas.
