# Feira Livre Tycoon — Auditoria e Plano Mestre de Finalização (revisão 2)

**Versão auditada:** commit `521360a` (branch `master`, sincronizado com `origin/master`) · `config/version = 0.1.0`
**Auditoria anterior:** commit `f67b02b` (revisão 1, 12/12/2026)
**Data desta revisão:** 12/12/2026
**O que mudou desde a revisão 1:** as Fases 1, 2 e 3 do plano foram implementadas e commitadas (`f23eac3`, `499617f`, `521360a`).
**Atualização (12/12/2026):** a Fase 3.5 foi implementada logo depois desta revisão; o resultado está na seção **H** e nas linhas "Situação" de cada item.
**Atualização (13/12/2026):** a primeira parte da Fase 4 (ensino, metas, pechincha automática, opções, relatórios, compra rápida, fonte e log de playtest) está na seção **I**.
**Regra seguida:** nenhum arquivo do jogo foi alterado nesta revisão. Antes dos testes, a pasta de saves do jogador foi copiada e os hashes SHA-256 foram conferidos depois de tudo rodar (inalterados).

---

## Como ler este documento

- **[COMPROVADO]**: reproduzido em execução (teste do projeto ou sonda).
- **[CÓDIGO]**: tirado da leitura do código, sem ambiguidade, mas não reproduzido em tela.
- **[HIPÓTESE]**: risco plausível que precisa de playtest ou medição.
- **[RESOLVIDO `commit`]**: item da revisão 1 que foi corrigido, com a evidência atual.
- Esforço: **Pequeno** ≈ até 3 dias de 1 dev · **Médio** ≈ 1 a 3 semanas · **Grande** ≈ mais de 3 semanas.
- IDs novos desta revisão estão marcados com **(novo)**.

### O que foi executado nesta revisão

| Execução | Resultado |
|---|---|
| `tests/run_tests.gd` (headless) | **238 verificações, 0 falhas** (7 s). Inclui fuzz de saves |
| `tests/regression_test.gd` (cena real) | **34 verificações, 0 falhas** (SAV-02, SAV-03, TEC-03, TEC-07) |
| `tests/smoke_test.gd` (cena e UI, 6 dias) | Passou. Dia 1: faturamento R$ 345,30, 25 atendidos, 18 perdidos, 25,8% da feira, 7 pechinchas. Recarregou no dia 6 sem erros |
| `tests/fidelity_test.gd` | Simulação fiel × jogo real: **0,0% de divergência** no faturamento do dia 1; mesma seed por 10 dias gera razões idênticos |
| `tests/price_curve_test.gd` | Curva contínua; lucro máximo em 1,4× o sugerido; **maior degrau 19%** (limite 25%) |
| `tests/sink_test.gd` (bot investidor, 120 dias) | Caixa parado médio **20% do PL** (limite 30%). **Mas o PL cai do dia 60 ao 120** (ver ECO-07) |
| `tests/balance_sim.gd` (4 bots × 3 seeds × 20 dias) em **Tranquilo, Normal e Difícil** | Ver ECO-08 |
| Hash da pasta de saves antes × depois | **Idêntico** (`campanha.json` e `.bak` intocados) |

**Não reexecutado nesta revisão:** `screenshot_tour.gd` e `hover_probe.gd` (as conclusões de UX/arte da revisão 1 continuam valendo, já que as Fases 1–3 quase não mexeram em layout e arte, mas não foram recapturadas); exportação de build (continua sem preset).

---

# A. Diagnóstico executivo

## Nível de desenvolvimento

O projeto saiu de **protótipo vertical sólido** para **alfa de sistemas**: o núcleo técnico está confiável e mensurável, e a economia agora tem as camadas que faltavam (custo de capital, depreciação, crédito, expansão, circuito de feiras, dificuldade). O que ainda separa o jogo de um produto é **apresentação, conteúdo narrativo, ensino dos sistemas novos e pacote de publicação**.

Desde a revisão 1 entraram ~4 mil linhas (simulação fiel, `CustomerMind`, `StallQueue`, `FeiraSim`, `FeiraBot`, `SaveValidator`, `FinanceService`, `CreditService`, `ExpansionService`, `StaffService`, `MarketCircuit`, `Difficulty`). Continua sem plugins e sem assets de terceiros.

## O que melhorou (comprovado)

1. **Todos os bugs Altos da revisão 1 foram corrigidos e têm teste:** loop de cliente, pausa+andar, fim de jogo salvável, rebuild de painéis, prazo da pechincha, testes gravando no save real.
2. **Salvamento de produto:** 3 espaços manuais, salvamento rápido, 3 autosaves rotativos, confirmações, pergunta ao fechar a janela, validador com recuperação por backup, fuzz com 600 saves danificados, save de 890 KB no dia 365 com gravar+carregar em ~96 ms.
3. **Simulação fiel e determinística:** a mesma lógica de freguês roda no jogo e na simulação sem tela, com divergência medida de 0,0%. Balanceamento agora é feito sobre o jogo real.
4. **Economia com decisões:** curva de compra contínua, preço sugerido que aprende, juros e parcela mínima, depreciação e revenda, contas a pagar com multa, fiado, microcrédito, propaganda, aplicação na cooperativa.
5. **Progressão regional:** circuito semanal de 3 feiras, Kombi, segunda banca tocada por ajudantes, contratos de fornecimento, candidatos novos toda semana, IA que revê a estratégia, Vértice recorrente.
6. **Dificuldade:** Tranquilo, Normal e Difícil com resultados distintos na simulação.

## Principais deficiências atuais

1. **Os sistemas novos não são ensinados nem contados.** O tutorial "Caderno da Cida" não menciona circuito, Kombi, segunda banca, fiado, microcrédito, contratos nem juros; o fim do epílogo ainda diz "todo o conteúdo do protótipo foi concluído". O jogo cresceu, mas a moldura narrativa e didática ficou na versão 0.1 (GD-10, GD-11, GD-12).
2. **O longo prazo agora estagna em vez de explodir.** O bot investidor chega ao pico de patrimônio por volta do dia 60 e depois perde valor (R$ 6,4 mil → R$ 5,0 mil no dia 120). O problema da revisão 1 ("dinheiro sem uso") virou o oposto: investir não compensa no longo prazo (ECO-07).
3. **Apresentação de protótipo:** sem música, opções mínimas, fonte com "í" ilegível, HUD com sobreposições, sem navegação por teclado (Fase 4 inteira em aberto).
4. **Pacote de publicação inexistente:** sem preset de exportação, ícone, créditos/licenças, pasta de usuário própria, localização (Fase 7 em aberto).
5. **Nenhuma estratégia comercial documentada:** sem plano de wishlists, demo, festival, preço ou análise de concorrência (BIZ-01).

## Riscos de publicação (atualizados)

| Risco | Situação |
|---|---|
| "Pouco conteúdo / acaba rápido" | Reduzido pelos sistemas da Fase 3, mas sem Capítulos 2–3 e sem meta pós-epílogo o jogador não percebe o conteúdo novo |
| Exploits triviais | Pausa e fim de jogo resolvidos. Novos sistemas de crédito ainda não foram testados por um bot explorador (QA-03) |
| Perda de progresso | **Resolvido** (SAV-02/03) |
| Engasgos em partidas longas | **Resolvido** no save (SAV-01); desempenho em hardware fraco segue não medido (TEC-10) |
| Licença do Godot ausente | Aberto (PUB-02, simples) |
| Declaração de IA na Steam | Aberto (PUB-05) |
| Só PT-BR | Aberto (PUB-03) |
| Lançar sem público (sem wishlists) | **Novo**, alto (BIZ-01) |

## Proximidade de uma versão comercial

**Estimativa qualitativa: cerca de 45–55% do caminho até um 1.0 comercial aceitável** (era 25–35%). As partes mais caras de corrigir depois (save, determinismo, simulação fiel, economia) estão feitas. O que falta é em grande parte produção (arte, áudio, texto, narrativa, loja) e validação com pessoas.

---

# B. Situação do plano da revisão 1

| ID | Título | Situação | Evidência atual |
|---|---|---|---|
| TEC-01 | Cliente sem orçamento em loop | **RESOLVIDO `f23eac3`** | Teste de regressão; falta de dinheiro do cliente não mexe na reputação |
| TEC-02 | Pausa congela o relógio, mas o jogador anda | **RESOLVIDO `f23eac3` + `499617f`** | Não anda pausado; deslocamento em minutos de jogo, igual em qualquer velocidade |
| TEC-03 | Fim de jogo salvável | **RESOLVIDO `f23eac3`** | `regression_test`: 5 verificações TEC-03 |
| TEC-04 | Painéis reconstruídos várias vezes por segundo | **RESOLVIDO `f23eac3`** | Atualização no lugar no estoque e na banca; rolagem preservada |
| TEC-05 | Simulação não determinística | **RESOLVIDO `499617f`** | `fidelity_test`: razões idênticos em 10 dias |
| TEC-06 | Prazo da pechincha em tempo real | **RESOLVIDO `f23eac3`** | Prazo só corre com o tempo do jogo |
| TEC-07 | Testes gravam no save real | **RESOLVIDO `f23eac3`** | Hash do save inalterado nesta revisão; `screenshot_tour` usa `teste_tour` |
| TEC-08 | Dados estáticos dentro do save | **RESOLVIDO `499617f`** | Save versão 4 guarda só estado; saves antigos abrem |
| TEC-09 | Falha silenciosa ao carregar dados | **RESOLVIDO `f23eac3`** | `DataValidator` bloqueia a campanha e avisa no menu |
| TEC-10 | Desempenho em hardware modesto | **Aberto** | Não medido |
| TEC-11 | MSAA, tecla M, velocidade do atendimento | **RESOLVIDO `f23eac3`** | — |
| SAV-01 | Razão e save sem limite | **RESOLVIDO `499617f`** | 890 KB no dia 365; ~96 ms gravar+carregar |
| SAV-02 | Slot único, ações sem confirmação | **RESOLVIDO `499617f`** | 3 manuais + 3 automáticos + rápido; confirmações testadas |
| SAV-03 | Recuperação de save | **RESOLVIDO `499617f`** | `SaveValidator`; fuzz com 600 saves; Continuar pula espaço danificado |
| ECO-01 | Sem sumidouros | **RESOLVIDO na letra, aberto no espírito** | Caixa parado 20% do PL; mas o PL cai depois do dia 60 (ver ECO-07) |
| ECO-02 | Capítulo 1 fácil demais | **Parcial** | Difícil já tem derrotas; Normal ainda é vencido por todo bot ativo (ver ECO-08) |
| ECO-03 | Precipício de preço | **RESOLVIDO `521360a`** | Maior degrau 19% |
| ECO-04 | Despesas somem sem caixa | **RESOLVIDO `521360a`** | Contas a pagar com multa |
| ECO-05 | Dívida sem juros, sem depreciação | **RESOLVIDO `521360a`** | Novas contas no razão, checagem no `verify` |
| ECO-06 | Fluxo de clientes exógeno | **Parcial** | Propaganda e feiras com movimento próprio; variedade e preço médio ainda não fazem a feira crescer |
| GD-01 | Progressão de longo prazo | **Parcial** | Sistemas existem (circuito, Kombi, 2ª banca, contratos); faltam Capítulos 2–3, modo Livre e meta pós-epílogo |
| GD-02 | Funcionários rasos | **RESOLVIDO `521360a`** | Atendimento afeta satisfação e pechincha; candidatos semanais |
| GD-03 | Crédito inexistente | **RESOLVIDO `521360a`** | Fiado e microcrédito |
| GD-04 | Regra de vitória inconsistente | **RESOLVIDO `499617f`** | Vitória completa, apertada e derrota, com contagem no painel J |
| GD-05 | IA sem ambição | **Parcial** | Revê estratégia a cada 6 dias; Vértice volta. Ainda compra às 05:00 antes do jogador (`day_service.gd` `start_day` → `CompetitorAI.morning`) e não contrata nem expande |
| GD-06 | Sazonalidade | **Aberto** | Fator binário de safra; nenhuma data comemorativa |
| GD-07 | Dificuldade e modos | **Parcial** | 3 dificuldades; sem modo Livre, sem nome/aparência do feirante |
| GD-08 | Estatísticas sem uso | **Aberto** | `player.xp` sobe e nunca é usado; `supplier.reliability` só é lido e gravado |
| CON-01 | Variedade de conteúdo | **Parcial** | +2 feiras, candidatos gerados; eventos ainda são só quebra de safra; 3 fornecedores |
| QA-01 | Simulação de balanceamento diferente do jogo | **RESOLVIDO `499617f`** | Divergência 0,0% |
| QA-02 | Regressões dos bugs | **RESOLVIDO** | `regression_test` + casos em `run_tests` |
| UX-01 a UX-06 | Opções, ergonomia, layout, acessibilidade, teclado, informação | **Aberto** (UX-02 parcial: botão "Usar preços sugeridos"; compra ainda só por +/−) | `ui_root.gd` `_show_options`: só volumes e modo de tela |
| ART-01 a ART-04 | Música, feedback visual, fonte, pipeline | **Aberto** | Sem música; chuva só escurece; "í" ainda é `ı` + acento (`pixel_font.gd:148`) |
| PUB-01 a PUB-06 | Build, licenças, localização, loja, Steam, suporte | **Aberto** | Sem `export_presets.cfg`, sem `config/icon`, nenhum `tr()`, sem créditos |
| DOC-01 | Markdown escapado no GDD/TDD | **Aberto** | `docs/GDD.md` começa com `\# FEIRA LIVRE TYCOON` |

Resumo: **21 itens resolvidos, 8 parciais (ECO-01 entre eles), 19 abertos** (contando UX, ART e PUB individualmente).

---

# C. Problemas e melhorias novos ou ainda abertos

Os itens abertos da revisão 1 (UX-01 a 06, ART-01 a 04, PUB-01 a 06, TEC-10, GD-06, GD-08, DOC-01) continuam válidos com a descrição, a solução e o critério da revisão 1, resumidos na seção E. Abaixo, só o que é **novo** ou mudou.

## C.1 Economia e balanceamento

**ECO-07 · Patrimônio estagna e cai no longo prazo (novo)** — Economia · **Alta** · Médio
- **Situação: RESOLVIDO na Fase 3.5.** Causa real: a segunda banca vendia R$ 25–100 por dia (cada freguês levava um único produto sorteado e produto sem preço encalhava) e o bot mandava mercadoria todo dia sem olhar o que sobrava. Agora o PL do investidor vai de R$ 10,6 mil (dia 60) a R$ 23,0 mil (dia 120). Ver seção H.
- **Evidência [COMPROVADO]:** `sink_test.gd`, bot investidor, seed 11, Normal:

| Dia | Caixa | Patrimônio líquido | Caixa/PL |
|---|---|---|---|
| 20 | R$ 948 | R$ 3.157 | 30% |
| 40 | R$ 1.135 | R$ 6.055 | 19% |
| 60 | R$ 929 | **R$ 6.426** (pico) | 14% |
| 80 | R$ 1.093 | R$ 6.001 | 18% |
| 100 | R$ 786 | R$ 5.464 | 14% |
| 120 | R$ 852 | R$ 5.019 | 17% |

  O teste passa porque mede só o caixa parado. Comparação: na revisão 1, o mesmo horizonte dava ~R$ 67 mil sem nada em que gastar.
- **Causa provável [HIPÓTESE]:** depreciação, juros, salários da segunda banca e custos da Kombi superam o retorno dos investimentos que o bot faz, ou o bot continua investindo depois que o retorno marginal ficou negativo.
- **Impacto:** a "sensação de crescimento", que o Anexo 3 da revisão 1 aponta como prioridade nº 1, some de outro jeito: o jogador que expande fica mais pobre. Em tycoon, isso costuma ser lido como "o jogo me pune por jogar".
- **Solução:** (1) medir o retorno de cada investimento isoladamente na simulação (Kombi, 2ª banca, propaganda, contrato, cada melhoria) e publicar uma tabela de retorno em 30/60 dias; (2) ajustar para que todo investimento tenha retorno positivo quando usado bem e negativo quando usado mal; (3) dar ao bot uma regra de parada (não investir se o retorno esperado for negativo); (4) acrescentar ao `sink_test` o critério "PL no dia 120 ≥ PL no dia 60".
- **Critério de resolvido:** o bot investidor tem PL crescente (mesmo que lento) do dia 20 ao dia 120 em 3 seeds, com caixa parado abaixo de 30%; um bot "investidor imprudente" termina pior que o cauteloso.

**ECO-08 · Curva de dificuldade: Normal ainda fácil, Tranquilo trivial (novo)** — Balanceamento · **Média** · Pequeno
- **Situação: RESOLVIDO na Fase 3.5** (dívida inicial do Normal R$ 2.850, do Tranquilo R$ 2.300). Ver seção H.
- **Evidência [COMPROVADO]:** `balance_sim.gd`, 20 dias, seeds 11/22/33:

| Dificuldade | Cauteloso | Agressivo | Ausente (não atende) | Investidor |
|---|---|---|---|---|
| Tranquilo | 3/3 vitórias, dívida paga dias 9–12 | 3/3, dia 11 | **3/3 vitórias**, dias 15–18 | 3/3, dias 9–12 |
| Normal | 3/3, dias 13–15 | 3/3, dias 14–16 | 0/3 (dívida de R$ 279–655) | 3/3, dias 13–15 |
| Difícil | 2/3, dias 16–17 | **0/3** (dívida de R$ 351–451) | 0/3 | 2/3 |

- **Leitura:** a separação entre as dificuldades é boa e o Difícil já tem a tensão que a revisão 1 pedia. Mas no Normal qualquer estratégia ativa vence com 4 a 7 dias de folga, e no Tranquilo vence até quem nunca atende na banca. O bot agressivo (mais vendas, menos margem) perde sempre no Difícil, o que é um bom sinal de que a margem importa.
- **Solução:** Tranquilo pode continuar fácil (é o modo "aconchegante"), mas o bot ausente não deveria vencer: o jogo precisa exigir presença. Normal: mirar a dívida paga entre os dias 16 e 19 para o bot cauteloso. Validar com playtest antes de mexer muito, porque bots jogam melhor que iniciantes em logística e pior em leitura de freguesia.
- **Critério:** no Normal, bot cauteloso paga entre os dias 16 e 19; no Tranquilo, bot ausente perde ou vence apertado.

**ECO-09 · Arbitragem entre os sistemas de crédito não testada (novo)** — Economia / exploit · **Média** · Pequeno
- **Situação: RESOLVIDO na Fase 3.5.** Nenhuma arbitragem encontrada; testes unitários e o bot explorador garantem isso. Ver seção H.
- **Evidência [CÓDIGO]:** microcrédito (`credit_service.gd`), aplicação na cooperativa (ECO-01), fiado e juros do empréstimo convivem, mas nenhum bot tenta combiná-los. Combinações a verificar: pegar microcrédito e aplicar na cooperativa; deixar a parcela mínima atrasar se a multa for menor que o rendimento; vender fiado a quem nunca dá calote; revender melhorias logo após comprar.
- **Solução:** bot "explorador" (já previsto no Anexo 1 da revisão 1) que tenta cada combinação e reporta lucro sem trabalho.
- **Critério:** nenhuma combinação dá lucro positivo sem vender mercadoria.

## C.2 Game design, narrativa e onboarding

**GD-10 · Tutorial não ensina os sistemas da Fase 3 (novo)** — Onboarding · **Alta** · Médio
- **Evidência [CÓDIGO]:** `tutorial.gd` e `tutorial_panel.gd` não mencionam Kombi, circuito, segunda banca, fiado, microcrédito, contratos nem juros (busca sem resultados).
- **Impacto:** os sistemas que mais aumentam a duração do jogo são justamente os que o jogador não vai descobrir. Juros e parcela mínima, se não forem explicados, vão parecer dinheiro sumindo.
- **Solução:** não alongar o tutorial inicial. Criar "lições da Cida" curtas que aparecem quando o sistema fica disponível ou relevante pela primeira vez (primeira cobrança de juros, primeiro freguês pedindo fiado, primeiro dia de feira em outro bairro, primeiro dia com caixa para a Kombi), cada uma com uma ação concreta.
- **Critério:** em playtest, ≥ 70% dos jogadores usam pelo menos 3 dos sistemas da Fase 3 antes do dia 30, sem ajuda externa.

**GD-11 · Fim do epílogo e meta pós-capítulo desatualizados (novo)** — Progressão · **Média** · Pequeno
- **Evidência [CÓDIGO]:** `info_panels.gd:22` ("Todo o conteúdo do protótipo foi concluído. Siga jogando livremente!") e `ui_root.gd:714` ("Você completou todo o conteúdo do protótipo 0.1").
- **Impacto:** o jogo diz ao jogador que acabou exatamente quando os sistemas de expansão começam a importar.
- **Solução imediata:** trocar por um painel de metas abertas que use o que já existe (montar banca nas 3 feiras, ter a 2ª banca lucrando 7 dias seguidos, fechar um contrato, derrotar o Vértice Gourmet, quitar tudo sem fiado em atraso). Isso faz a ponte até os Capítulos 2–3.
- **Critério:** nenhuma mensagem fala em "protótipo"; depois do epílogo há sempre ao menos 3 metas visíveis no painel J.

**GD-12 · Narrativa não acompanha os sistemas novos (novo)** — Narrativa · **Média** · Médio
- **Evidência [CÓDIGO]:** o Vértice volta como Popular e depois como Gourmet (`day_service.gd` `_vertice_return`), mas só por notificação; as feiras do circuito não têm personagens; a segunda banca não tem gerente com nome e história.
- **Solução:** ligar cada sistema a um rosto: um gerente da 2ª banca, um fornecedor de contrato com personalidade, uma fala do Augusto a cada retorno do Vértice. É também o caminho natural para os Capítulos 2 e 3.
- **Critério:** cada retorno do Vértice e cada feira nova tem ao menos um diálogo próprio.

**GD-13 · Volume de pechinchas pode virar tarefa repetitiva (novo)** — Ritmo · **Média** · Pequeno
- **Evidência [COMPROVADO no bot; HIPÓTESE no jogador]:** o bot cauteloso responde ~350–400 pechinchas em 20 dias (cerca de 18–20 por dia); no teste de fumaça, o dia 1 teve 7. Cada uma exige Y/C/N do jogador quando ele está na banca.
- **Impacto:** uma mecânica com sabor cultural pode virar um pop-up repetitivo no meio do jogo, quando o jogador quer cuidar da expansão.
- **Solução:** regra automática configurável ("aceitar até X% de desconto, contrapropor até Y%") desbloqueada depois de um número de pechinchas, ou delegada ao ajudante com atendimento alto; manter a pechincha manual para fregueses especiais (Chef Renata, fregueses da casa).
- **Critério:** em playtest, pechincha aparece entre as mecânicas favoritas e não entre as irritantes.

**GD-05 (atualizado) · IA ainda compra antes do jogador** — IA · **Média** · Pequeno
- **Situação: RESOLVIDO na Fase 3.5** (compra em duas etapas, ver seção H). Contratar e expandir continua para a Fase 5.
- **Evidência [CÓDIGO]:** `DayService.start_day` chama `CompetitorAI.morning` às 05:00 para todas as bancas, antes de o jogador conseguir chegar à CEASA. Em dias de quebra de safra, a IA sempre leva o estoque escasso primeiro.
- **Solução:** IA compra ao longo da manhã (horários por perfil) ou tem uma cota por fornecedor, para que madrugar valha a pena para o jogador.

## C.3 Testes e QA

**QA-03 · Bots com estratégias pouco distintas e sem explorador (novo)** — QA · **Média** · Pequeno
- **Situação: RESOLVIDO na Fase 3.5** (bots imprudente e explorador, investidor seletivo; ver seção H).
- **Evidência [COMPROVADO]:** no Difícil, seed 11, os bots cauteloso e investidor terminam com resultados idênticos até o centavo (faturamento R$ 5.555,30, lucro R$ 2.703,35); o investidor só se separa depois de quitar a dívida. Não existe bot que tente exploits (ver ECO-09).
- **Solução:** bots "explorador", "investidor imprudente" (para ECO-07) e "só perecível"/"só não perecível" (previstos no Anexo 1 da revisão 1); varredura por produto.
- **Critério:** cada bot tem resultado distinto em pelo menos 2 de 3 seeds.

**QA-04 · Sem integração contínua (novo)** — QA / processo · **Média** · Pequeno
- **Situação: RESOLVIDO na Fase 3.5** (`.github/workflows/testes.yml`; ainda não rodou no GitHub porque nada foi enviado).
- **Evidência [CÓDIGO]:** não existe `.github/workflows`; os 238 + 34 testes só rodam quando alguém lembra. O repositório já está no GitHub.
- **Solução:** workflow com Godot 4.7.2 headless rodando `run_tests`, `regression_test`, `fidelity_test` e `price_curve_test` a cada push; `balance_sim` e `sink_test` em execução noturna com o CSV como artefato.
- **Critério:** todo push mostra o resultado da suíte no GitHub.

**QA-05 · Vazamentos de objetos ao fim dos testes (novo)** — Qualidade técnica · **Baixa** · Pequeno
- **Evidência [COMPROVADO]:** todas as execuções terminam com avisos como "4711 ObjectDB instances were leaked" (`price_curve_test`) e "14 resources still in use". Em testes isso costuma ser só falta de limpeza, mas esconde vazamentos reais que importariam numa sessão de 8 horas.
- **Solução:** liberar campanhas e nós no fim de cada teste; tratar o aviso como falha num teste dedicado de sessão longa.
- **Critério:** sessão simulada de 300 dias sem crescimento de `Performance.OBJECT_COUNT`.

**QA-06 · Sem dados de playtest (novo)** — QA / design · **Média** · Pequeno
- **Evidência [CÓDIGO]:** não há registro de partida legível por humanos. As metas de playtest do plano (≥ 80% concluem o tutorial, 30–50% sentem risco no capítulo) não têm como ser medidas.
- **Solução:** log local opcional (desligado por padrão, sem rede) com eventos-chave por dia (dívida, share, sistemas usados, passo do tutorial, desistências), exportável por um botão "Enviar relatório de teste" que só abre a pasta. Mantém a promessa de "não coletamos dados".
- **Critério:** cada sessão de playtest gera um arquivo que responde às metas do plano.

## C.4 Publicação e negócio

**BIZ-01 · Nenhuma estratégia comercial documentada (novo)** — Negócio · **Alta** · Médio (distribuído ao longo das fases)
- **Evidência:** o plano cobre build e loja, mas não cobre como o jogo vai ser encontrado. Na Steam, a visibilidade no lançamento depende sobretudo de wishlists acumuladas antes.
- **Solução:**
  1. Página "Coming Soon" **o quanto antes** (assim que houver capsule e 5 screenshots bons, ou seja, logo depois da Fase 4), não só 2 semanas antes do lançamento.
  2. **Demo** com o Capítulo 1 (já é praticamente um recorte fechado) e participação num Steam Next Fest.
  3. Pesquisa de jogos parecidos (tycoons de loja/feira, simuladores de mercado de pequeno porte) para preço e posicionamento, medindo avaliações e preço deles.
  4. Público brasileiro como base (comunidades, criadores de conteúdo de PT-BR), inglês como expansão.
  5. Meta de wishlists antes de marcar a data de lançamento.
- **Critério:** documento de go-to-market com preço-alvo, data da página, data da demo e meta de wishlists.

**PUB-07 · Visibilidade do repositório e licença do código (novo)** — Legal · **Média** · Pequeno
- **Evidência:** o código está em `github.com/GH5015/feira-livre-tycoon`; não existe arquivo `LICENSE`. Se o repositório for público, todo o código e a arte (gerada em código) do jogo comercial ficam visíveis, e sem licença o direito de reuso fica ambíguo para terceiros.
- **Solução:** decidir entre privado (o mais comum para jogo comercial) ou público com licença explícita; registrar a decisão.
- **Critério:** visibilidade e licença decididas e documentadas.

**PUB-08 · Integração técnica com a Steam não decidida (novo)** — Técnico / plataforma · **Média** · Médio
- **Evidência:** conquistas e Steam Cloud estão no plano, mas não há escolha de como integrar (extensão GodotSteam, biblioteca própria, ou Steam Cloud automático sem código). Isso afeta o build (PUB-01), a licença (PUB-02, se entrar uma biblioteca de terceiros) e os testes.
- **Solução:** decidir na Fase 7, mas antes de definir o preset de build: Steam Auto-Cloud resolve os saves sem código (os saves já são pequenos); conquistas exigem a integração.
- **Critério:** decisão registrada e build de teste com a integração rodando fora do editor.

## C.5 Pequenas correções encontradas nesta revisão

- `screenshot_tour.gd` agora usa o slot `teste_tour` [CÓDIGO], então a anotação da revisão 1 sobre esse teste deixou de valer.
- `player.xp` continua sendo incrementado na pechincha (`customer_mind.gd:248, 256`) e validado no save, mas nunca usado (GD-08).
- `supplier.reliability` é carregado e gravado, mas não afeta entregas (GD-08); com os contratos da Fase 3, ele tem um uso natural (atrasos e faltas nas entregas contratadas).
- O botão de foco continua vazio e `focus_mode = FOCUS_NONE` nos botões (`ui_kit.gd:54, 163`): UX-05 inteiro em aberto.
- As opções continuam guardadas por `audio.gd` (`user://settings.cfg`); quando UX-01 entrar, vale separar um `Settings` próprio.

---

# D. O que falta para finalizar o jogo (atualizado)

## Obrigatório para lançamento

**Economia e design**
- ECO-07 crescimento de longo prazo positivo; ECO-08 ajuste fino do Normal; ECO-09 sem arbitragem.
- GD-10 lições dos sistemas novos; GD-11 metas pós-epílogo; GD-01 restante: Capítulos 2 e 3 + modo Livre.
- GD-05 restante: IA não compra antes do jogador.
- CON-01 restante: catálogo de eventos (12–15), melhorias com trade-off, +2 fornecedores.

**Polimento e plataforma**
- UX-01 opções; UX-02 ergonomia de compra; UX-03 layout sem sobreposições; ART-03 fonte e escala inteira.
- ART-01 música e áudio com licença.
- PUB-01 build, ícone, versão, pasta de usuário; PUB-02 créditos e licenças; PUB-04 assets da loja; PUB-05 Content Survey; PUB-07 licença/visibilidade do repositório.
- QA-03 bots explorador e imprudente; QA-04 CI; QA-06 log de playtest; playtest externo; TEC-10 desempenho.
- BIZ-01 página da loja cedo, demo, plano de wishlists.

## Fortemente recomendado
- PUB-03 inglês; UX-04 acessibilidade; UX-05 teclado/controle; UX-06 relatório por produto e demanda não atendida.
- GD-12 narrativa ligada aos sistemas; GD-13 pechincha automatizável.
- ART-02 clima e feedback de venda; ART-04 sprites por arquivo.
- GD-06 calendário com datas; GD-07 restante (modo Livre, nome e aparência).
- Conquistas e Steam Cloud (PUB-08).
- QA-05 limpeza de vazamentos.

## Opcional para versões futuras
Sem mudança em relação à revisão 1: economia nacional, logística interestadual, produção própria, imóveis, marcas, bolsa, multiplayer, modding oficial, outros idiomas.

---

# E. Plano de execução (atualizado)

As Fases 1, 2 e 3 estão concluídas. A Fase 3 deixou dois ajustes de economia que convém fechar antes da Fase 4, porque mexem em números que a arte e o tutorial vão mostrar.

## Fase 3.5 — Consolidação da economia (nova, curta)
**Prioridade:** alta · **Esforço:** ~1–2 semanas
| Tarefa | Critério de conclusão |
|---|---|
| ECO-07 tabela de retorno por investimento e ajuste | PL crescente do dia 20 ao 120 no bot investidor (3 seeds) |
| QA-03 bots explorador e imprudente | Resultados distintos; imprudente termina pior que o cauteloso |
| ECO-09 arbitragem de crédito | Nenhum lucro sem vender mercadoria |
| ECO-08 ajuste do Normal e do Tranquilo | Metas da seção C.1 |
| GD-05 compra da IA ao longo da manhã | Madrugar na CEASA dá vantagem mensurável na simulação |
| QA-04 CI no GitHub | Suíte rodando a cada push |
**Saída:** economia estável o bastante para receber tutorial, textos e números na interface.
**Situação:** concluída em 12/12/2026 (ver seção H).

## Fase 4 — UX/UI, identidade visual, audiovisual e ensino
**Prioridade:** alta · **Esforço:** ~5–7 semanas (música em paralelo, terceirizada)
| Tarefa | Dependências | Critério de conclusão |
|---|---|---|
| UX-01 opções completas | — | Persistem e aplicam sem reiniciar |
| ART-03 fonte e escala inteira | — | Acentos legíveis em 720p e 1440p |
| UX-03 layout responsivo | ART-03 | Sem sobreposição em 5 resoluções |
| UX-02 ergonomia de compra e preço | — | Montar a banca em ≤ 30 s |
| **GD-10 lições da Cida para os sistemas da Fase 3** | Fase 3.5 | Meta de playtest da seção C.2 |
| **GD-11 metas pós-epílogo** | — | Nenhum texto fala em "protótipo" |
| **GD-13 pechincha automatizável** | — | Configurável e testada |
| UX-06 relatórios por produto e demanda não atendida | — | Playtesters explicam perdas |
| UX-04 acessibilidade básica | UX-01 | Checklist básico atendido |
| ART-01 música e sons com licença | — | Trilhas por momento do dia |
| ART-02 clima visível, feedback de venda | — | Sinal audiovisual por evento |
| ART-04 pipeline de sprites por arquivo | — | Sprite novo sem GDScript |
| **QA-06 log local de playtest** | — | Arquivo por sessão |
**Saída:** jogo com aparência, som e ensino de produto; pronto para os primeiros playtests externos e para a página da loja.
**Situação (13/12/2026):** GD-10, GD-11, GD-13, UX-01, UX-06 e QA-06 feitos; UX-02, UX-04 e ART-03 em parte; UX-03, ART-01, ART-02 (só o feedback; o clima já aparece no topo e no relatório) e ART-04 em aberto. Detalhes na seção I.

## Fase 5 — Conteúdo, narrativa e rejogabilidade
**Prioridade:** média-alta · **Esforço:** ~6–8 semanas
| Tarefa | Critério de conclusão |
|---|---|
| Capítulos 2 e 3, com GD-12 (rostos para a 2ª banca, contratos e retornos do Vértice) | Narrativa de ponta a ponta jogável |
| Modo Livre com metas configuráveis; nome e aparência do feirante (GD-07) | Partidas com objetivos distintos |
| 12–15 eventos com escolha (GD-06 + CON-01) | Cada evento com decisão do jogador |
| Melhorias com trade-off (15–20) | Nenhuma dominante na simulação |
| +2 fornecedores; `reliability` afetando contratos (GD-08) | Bots usam as novas rotas |
| Uso ou remoção de `player.xp` (GD-08) | Nenhuma estatística sem efeito |
| Conquistas (depende de PUB-08) | 10–20 testadas |
**Saída:** 15–20 h de objetivos; duas partidas seguidas são diferentes.

## Fase 6 — Testes completos e otimização
Sem mudança em relação à revisão 1, mais: QA-05 (sessão de 300 dias sem crescimento de objetos), uso dos logs de QA-06 nos playtests, PUB-03 inglês.

## Fase 7 — Publicação
Sem mudança em relação à revisão 1, mais: PUB-07 (licença e visibilidade do repositório), PUB-08 (integração Steam) e BIZ-01. **Mudança de ordem:** a página "Coming Soon" e a demo devem sair ao fim da Fase 4, e não só na Fase 7, para acumular wishlists durante as Fases 5 e 6.

**Ordem de grandeza restante (estimativa, a revisar depois da Fase 4):** de 5 a 8 meses para um 1.0 comercial aceitável com o escopo regional, para 1 desenvolvedor em tempo integral, com música e arte de loja terceirizadas. A maior incerteza saiu da economia (agora mensurável) e foi para conteúdo narrativo e playtest.

---

# F. Checklist de lançamento (com o que já tem evidência)

**Estabilidade e dados**
- [x] Nenhum bug aberto de gravidade Crítica ou Alta conhecido no código atual (ECO-07 e GD-10 são de design, não bugs).
- [x] Suíte automatizada verde, incluindo regressões da revisão 1 (238 + 34 verificações).
- [ ] Sessão de 8 h reais sem travamento; uso de memória estável.
- [x] Save do dia 365 < 2 MB; gravar+carregar < 100 ms (890 KB, ~96 ms; medido na Fase 2).
- [x] Saves corrompidos testados sem erro de script (fuzz com 600).
- [x] Nenhuma ação destrutiva sem confirmação.
- [x] Fechar a janela pelo "X" pergunta.
- [ ] Saves de versões beta carregam na versão final (migração v1→v4 existe; falta a política para versões públicas).

**Gameplay e economia**
- [ ] Simulação fiel de 120 dias com PL crescente, sem exploit, caixa parado < 30% (caixa ok; PL e exploits em aberto).
- [x] Varredura de preço sem precipícios (19%).
- [x] Capítulo 1 com regras de vitória/derrota claras e testadas.
- [ ] Playtest: ≥ 80% concluem o tutorial; 30–50% sentem risco no Capítulo 1.
- [ ] 15–20 h de objetivos.
- [ ] Todos os sistemas ensinados dentro do jogo.

**UX, arte e áudio**
- [ ] Sem sobreposição em 5 resoluções.
- [ ] Todos os acentos legíveis.
- [ ] Opções completas.
- [ ] Música e sons com licença documentada.
- [ ] Todo atributo exibido tem efeito real (atendimento resolvido; `xp` e `reliability` em aberto).

**Build, plataforma e negócio**
- [ ] Build por script, templates na versão exata do editor.
- [ ] Ícone, nome do executável, versão no menu e nos logs.
- [ ] Pasta de usuário própria.
- [ ] Teste em 3 PCs e Windows 10/11.
- [ ] Créditos, licença MIT do Godot e `GODOT_COPYRIGHT.txt`.
- [x] Nenhum asset de terceiros (inventário trivial hoje).
- [ ] Licença e visibilidade do repositório decididas.
- [ ] CI rodando a suíte a cada push.
- [ ] Página "Coming Soon" no ar cedo; demo publicada; meta de wishlists definida.
- [ ] Assets da loja, trailer, descrição PT-BR/EN, Content Survey com IA, checklists da Steam.

---

# G. Avaliação final (atualizada)

**1. O jogo já pode ser publicado?**
Ainda não, mas por motivos diferentes da revisão 1. Os bloqueadores técnicos sumiram; os que restam são de produto: sistemas novos sem ensino nem narrativa, crescimento de longo prazo que recua, apresentação de protótipo (som, opções, fonte, layout) e nenhum pacote de loja. Como **demo gratuita do Capítulo 1**, depois da Fase 4, ele já poderia ir ao ar.

**2. Os cinco maiores obstáculos agora**
1. Ensino e moldura narrativa dos sistemas da Fase 3 (GD-10, GD-11, GD-12).
2. Crescimento de longo prazo que estagna (ECO-07) e exploits de crédito não testados (ECO-09).
3. Apresentação: música, opções, fonte, layout (ART-01, UX-01, ART-03, UX-03).
4. Conteúdo narrativo: Capítulos 2–3 e modo Livre (GD-01).
5. Pacote de publicação e estratégia comercial (PUB-01/02/04/05, BIZ-01).

**3. Maior salto de qualidade com menor esforço**
- **Trocar o texto de fim e criar metas pós-epílogo (GD-11):** dias de trabalho, e o jogador passa a ver o conteúdo que já existe.
- **Lições da Cida por sistema (GD-10):** transforma a Fase 3 de "escondida" em "descoberta".
- **Tabela de retorno por investimento (ECO-07):** uma medição que guia todo o balanceamento restante.
- **Música:** continua sendo o que mais separa protótipo de produto.

**4. Trabalho mínimo para uma versão comercial aceitável**
Fase 3.5; da Fase 4, opções, fonte, layout, música, GD-10 e GD-11; da Fase 5, Capítulo 2 e modo Livre; Fases 6 e 7; página da loja e demo saindo ao fim da Fase 4.

**5. Para ser realmente competitivo**
Tudo acima, mais: inglês, narrativa ligada aos sistemas (GD-12), eventos com escolha, pechincha que continua divertida no jogo longo (GD-13), conquistas, acessibilidade, Steam Deck, ciclo de playtest com dados (QA-06) e uma campanha de wishlists com demo em festival.

**6. O que deve ficar fora do lançamento inicial**
Sem mudança: economia nacional, logística interestadual, produção própria, imóveis, marcas, bolsa, multiplayer, modding oficial e idiomas além de PT-BR/EN.

---

# H. Resultado da Fase 3.5 (12/12/2026)

Implementada depois desta revisão, ainda não commitada. Todos os números abaixo vêm da simulação fiel.

## O que mudou no jogo

| Item | Mudança |
|---|---|
| ECO-07 segunda banca | Cada freguês da banca 2 traz uma lista de compras, como na principal (antes levava um único produto sorteado). Produto sem preço na principal sai pelo preço sugerido em vez de encalhar. Movimento-base de 45 para 60 fregueses. O resultado do dia (venda − mercadoria − taxa − combustível − salário) aparece na aba Expansão |
| ECO-07 Kombi | +300 kg na compra da madrugada (antes ela só barateava o frete, que quem compra no balcão nem paga). Nova opção **Vender a Kombi** (dois cliques; fecha a banca 2 e traz a mercadoria de volta), saída para quem gastou todo o caixa e ficou sem dinheiro para mercadoria |
| ECO-07 propaganda | Rádio de R$ 250 para R$ 100; além de trazer gente à feira, puxa freguês para a banca anunciada. A dica avisa que só compensa se a banca dá conta de atender |
| ECO-07 toldo | Atração de +0,06 para +0,10 |
| ECO-08 dificuldade | Dívida inicial: Tranquilo R$ 1.800 → R$ 2.300; Normal R$ 2.500 → R$ 2.850 (Difícil sem mudança) |
| GD-05 IA | Às 05:00 cada concorrente leva no máximo 40% do estoque do fornecedor de cada produto; o resto do pedido é comprado às 06:00, com o que sobrou. Quem madruga na CEASA encontra mercadoria em dia de quebra de safra |
| QA-03 bots | Investidor seletivo (só o que tem retorno para o jeito dele de jogar), imprudente (investe em tudo com dívida e microcrédito) e explorador (tenta arbitragem financeira) |
| QA-04 CI | `.github/workflows/testes.yml`: suíte rápida a cada push; balanceamento toda noite. Testado numa cópia limpa do projeto (sem `.godot`) |

## Retorno de cada investimento (`tests/roi_test.gd`)

O bot cauteloso joga até o dia 25 e faz um único investimento; diferença de PL contra o cauteloso puro, média das seeds 11 e 22.

| Investimento | +30 dias | +60 dias | Leitura |
|---|---|---|---|
| Balança digital | +R$ 633 | +R$ 694 | Melhor investimento: a banca de um atendente perde freguês na fila |
| Expositor extra | +R$ 262 | +R$ 367 | Bom quando há mercadoria para os espaços novos |
| Contrato (batata) | +R$ 564 | +R$ 822 | Forte; vigiar na Fase 5 para não virar dominante |
| Kombi + segunda banca com ajudante | +R$ 60 | +R$ 171 | Paga licença e depreciação em ~50 dias; depois rende |
| Balança + rádio semanal | +R$ 368 | +R$ 292 | A rádio sozinha devolve ~55% do custo quando repetida toda semana |
| Kombi sozinha | −R$ 153 | −R$ 361 | Habilitadora: vale pela capacidade e pela banca 2 |
| Carrinho, caixa térmica, megafone, toldo | −R$ 29 a −R$ 279 | | Situacionais: só rendem para quem compra volume, perecível ou usa pregão; o bot cauteloso não faz nada disso |
| Rádio semanal sem balança | −R$ 280 | −R$ 1.078 | Banca sem fôlego para atender: o freguês extra desiste na fila |

Decisão de design: a rádio é ferramenta de ocasião, não máquina de dinheiro. O teste exige que ela devolva pelo menos 40% do custo mesmo repetida toda semana.

## Estratégias em 120 dias

| Seed | Cauteloso (guarda o dinheiro) | Investidor | Imprudente | Explorador |
|---|---|---|---|---|
| 11 | R$ 17.262 | **R$ 23.036** | R$ 2.060 (perde o capítulo) | R$ 16.578 |
| 22 | R$ 18.102 | **R$ 23.970** | R$ 2.252 (perde o capítulo) | R$ 17.385 |

`sink_test` (investidor, seed 11): caixa parado médio 16% do PL; PL de R$ 10.624 no dia 60 para R$ 23.036 no dia 120. Antes da Fase 3.5 o PL caía de R$ 6.426 para R$ 5.019.

## Arbitragem (ECO-09)

Testes unitários: microcrédito aplicado na cooperativa por 4 semanas dá prejuízo; comprar e revender uma melhoria perde dinheiro; atrasar a parcela da dívida (multa + juros) custa mais que aplicar o dinheiro; juro do microcrédito acima do rendimento da aplicação. O bot explorador termina abaixo do cauteloso nas duas seeds. Trocar a dívida cara pelo microcrédito (refinanciar) continua possível e é uma decisão legítima.

## Dificuldade (`balance_sim.gd`, 20 dias, seeds 11/22/33)

| Dificuldade | Cauteloso | Agressivo | Ausente | Investidor |
|---|---|---|---|---|
| Tranquilo | 3/3, dívida paga dias 12–15 | 3/3, dias 12–15 | ainda deve R$ 133–300 no dia 20 (prazo dia 24): vitória apertada | 3/3, dias 12–15 |
| Normal | 3/3, dias 15–18 | 2/3, dias 18–19; 1 derrota por R$ 188 | 0/3 | 3/3, dias 15–18 |
| Difícil | 2/3, dias 15–17 | 0/3 | 0/3 | 2/3 |

## Ainda em aberto depois da Fase 3.5

- A rádio não se paga sozinha quando repetida; a Fase 4 pode dar a ela momentos claros de uso (dia de feira cheia, chegada do Vértice) e mostrar isso ao jogador.
- Carrinho, caixa térmica e megafone só têm retorno para estilos de jogo que nenhum bot ainda joga; vale um bot "volume" e um "perecível" na Fase 6.
- O contrato de fornecimento é o investimento pequeno mais forte; acompanhar quando entrarem mais fornecedores.
- A IA ainda não contrata nem abre segunda banca (resto do GD-05, Fase 5).
- ~~O workflow de CI ainda não rodou no GitHub.~~ Rodou no push da Fase 3.5 (`9beb082`) e passou em 2 min 20 s.

---

# I. Fase 4 — primeira parte (13/12/2026)

| Item | O que foi feito | Onde |
|---|---|---|
| **GD-10** lições da Cida | 8 lições curtas (juros, circuito, fiado e microcrédito, aplicação, contratos, Kombi, segunda banca, regra de pechincha) que aparecem uma vez, quando o sistema fica relevante, nunca durante o tutorial inicial e nunca por cima de pechincha, painel ou menu. Cada uma termina com "Para fazer agora: …". Releitura no F1; desligáveis em Opções. | `scripts/presentation/ui/lessons.gd`, `ui_root.gd` |
| **GD-11** metas da região | Nenhum texto fala mais em "protótipo". Depois do Capítulo 1, o painel J mostra 7 metas sem prazo, com progresso: as 3 feiras do circuito, segunda banca 7 dias seguidos no azul, um contrato cumprido, R$ 500 de fiado recebido, Vértice derrotado 3 vezes, R$ 20 mil de PL e "nada no prego" (sem dívidas e R$ 5 mil guardados). Ao cumprir todas, diálogo da Cida. O epílogo aponta para elas. | `quest_service.gd` (`REGION_GOALS`), `info_panels.gd` |
| **GD-13** pechincha automática | Liberada depois de 25 pechinchas respondidas. Botão na banca: pergunta / até 5% / até 10% / até 15%. Até o limite aceita sozinho; acima, propõe meio a meio. A Chef Renata sempre fala com o jogador. Vai no save. Com a regra em 15%, a simulação de 8 dias passa de ~140 para 9 pechinchas perguntadas. | `customer_mind.gd` (`auto_choice`), `business.gd`, `stall_panel.gd` |
| **UX-01** opções | Além de volumes e tela cheia: tamanho das janelas (90–130%), tempo para pechinchar (9/15/25 s ou sem limite), dicas da Cida, pausar fora da janela, VSync e registro de playtest. Tudo salvo e aplicado na hora. | `audio.gd` (prefs), `ui_root.gd` (`_option_cycle`), `game.gd` (`_notification`) |
| **UX-04** acessibilidade (parcial) | Tempo de reação configurável ou desligado (a pechincha é o único momento com pressão de tempo); janelas maiores; pausa automática. Falta: daltonismo (cores de lucro/prejuízo já vêm com sinal), remapeamento de teclas (UX-05). | idem |
| **UX-06** relatório por produto | O fechamento do dia mostra, por produto: quanto vendeu, receita, quantos fregueses **não acharam** o produto, quantos **acharam caro** e quantos recusaram pela **qualidade**, e o que sobrou. A dica da Cida passa a apontar o maior vazamento ("12 fregueses procuraram alface e não acharam aqui"). Cada freguês conta uma vez por produto. | `sale_service.gd`, `shopping_service.gd` (`note_missed`), `customer_mind.gd`, `info_panels.gd` |
| **UX-02** compra (parcial) | Botão "Repor as vendas de ontem" no fornecedor: compra de uma vez o que a banca vendeu no último dia (+15%), menos o que ainda tem, com um frete só. Shift + / − muda de 5 em 5. Falta medir "montar a banca em ≤ 30 s" em playtest. | `purchase_service.gd` (`restock_plan`), `supplier_panel.gd` |
| **REF-18** painéis pelo mouse | A linha de atalhos do rodapé virou 9 botões com ícone e tecla (Pregão G, Finanças F, Estoque I, Ajudantes H, Fornecedores P, Concorrência M, Melhorias B, Missões J, Ajuda F1). Mesmo efeito da tecla. Base do UX-05 e do Steam Deck. Origem: `docs/ESTUDO_REFERENCIAS.md`. | `ui_root.gd` (`DOCK`, `_dock_pressed`), `smoke_test.gd` |
| **REF-20** HUD recolhível (parte do UX-03) | Missões mostram só os títulos; o botão + abre as descrições, e missão nova ou concluída abre sozinha. A lista some enquanto um painel está aberto. O Caderno da Cida recolhe numa linha ("Cida 2/18: …") e reabre a cada passo novo. Falta: a barra do topo ainda passa da borda (resto do UX-03). | `ui_root.gd` (`_refresh_tracker`), `tutorial_panel.gd` |
| **REF-22** freguês diz a causa | Recusa pelo preço na sua banca cita o preço e quem vende mais barato ("Tomate a R$ 10,90? Com o Seu Jorge sai R$ 7,80!"); produto em falta ("Ué, hoje não tem batata na Banca da Cida?"); qualidade com o nome do produto; desistência da fila ou por falta de atendimento. Testado: o preço citado é o do concorrente mais barato. | `customer_lines.gd`, `customer_agent.gd`, `customer_mind.gd` (`missed_here`), `run_tests.gd` (`test_customer_lines`) |
| **REF-19** preço digitável e menor da feira | No painel da banca, cada preço virou um campo: clique e digite ("8,50", "R$ 8,50", "8.5"), ou use a roda do mouse (±10 centavos, Shift ±50); os botões − e + ficam para quem não tem roda. Saem os 4 botões por linha (32 na tela cheia, agora 16). Nova coluna "Menor na feira": preço e dono da banca concorrente mais barata, em vermelho quando é menor que o seu. | `stall_panel.gd`, `money.gd` (`parse`), `customer_lines.gd` (`lowest_rival`) |
| **REF-21** seta nos botões | Os passos do tutorial que pedem um botão (velocidade, descarregar, pregão, estoque, concorrência, finanças, xepa, encerrar dia, ajudantes, fornecedores, melhorias, missões) ganham moldura pulsante e seta amarela sobre o botão. Some com diálogo, pechincha, menu ou tutorial desligado. | `ui_pointer.gd`, `tutorial.gd` (`ui_target`), `ui_root.gd` (`ui_targets`) |
| **REF-23** ensino em capítulos | O primeiro dia tem 8 passos (andar, Cida, CEASA, comprar, montar, atender, pechinchar, encerrar). O resto virou 6 capítulos de 1 a 3 objetivos (ritmo da feira, estoque e contas, vizinhos, melhorias, ajudante, pedidos pelo orelhão). A Cida liga oferecendo um por dia a partir do dia 2 ("Agora não" guarda para depois); no orelhão (ou em P) o jogador liga para ela e escolhe qual aprender. Objetivos pedem o gesto de novo; o primeiro de cada capítulo vale 1 de reputação. Saves do roteiro antigo de 18 passos são convertidos. | `tutorial.gd` (`CHAPTERS`, `migrate`), `chapters_panel.gd`, `tutorial_panel.gd`, `suppliers_panel.gd`, `ui_root.gd` (`_check_lessons`) |
| **REF-24** arco de falas dos rivais | Seu Jorge, Dona Fátima e Augusto Valença têm 2 ou 3 falas para guerra de preços, trégua (evento novo `COMPETITOR_TRUCE`), cada postura, fechamento; o Augusto também para chegada, volta e rendição. O quadro de missões ganha "Concorrência": guerra de preços com o dia ("1º dia"), postura com "revê em N dias", "Vértice fora · volta em N dias". **Assédio:** com o Vértice na feira, um ajudante da banca principal com 5+ dias pode receber proposta (30% acima do valor de mercado dele, no máximo uma a cada 10 dias; quem já ganha isso não recebe outra); ele avisa, e você cobre, recusa (fica ou vai conforme confiabilidade e satisfação) ou deixa passar (vai embora no fim do dia). O bot de simulação cobre. | `rival_lines.gd`, `staff_service.gd` (`poach_check`, `answer_poach`), `competitor_ai.gd`, `day_service.gd`, `employees_panel.gd`, `feira_bot.gd` |
| **REF-01** reputação em eixos | A satisfação de cada venda é separada em preço justo, frescor e atendimento (que inclui quem desiste da fila ou da banca vazia), com a mesma conta de antes (teste: os termos somam exatamente a satisfação). Média móvel por dia. No painel da banca: barrinhas dos 3 eixos e de "Banca" (melhorias, só informativo) e a frase "o que mais pesou hoje". | `reputation_axes.gd`, `shopping_service.gd`, `day_service.gd`, `stall_panel.gd` |
| **REF-02** por que compram | Aba nova na concorrência (M): para um produto e um freguês típico de cada perfil, uma barra por banca com as parcelas de preço, qualidade e freguesia, e uma frase comparando você com o melhor concorrente. Calculada com as mesmas funções da decisão (`wtp_parts`, `utility_bonus`); teste confere que as parcelas somam a utilidade. Lição nova da Cida a partir do 5º dia. | `demand_model.gd` (`utility_parts`), `market_panel.gd`, `why_bar.gd`, `lessons.gd` |
| **REF-04** pendências | Quadro sob o caderno da Cida, por prioridade, cada linha abre o painel que resolve: produto esgotado ou acabando em menos de 1 h (pela velocidade de venda do dia), lote vencendo até amanhã, parcela da Cooperativa ou do microcrédito em até 2 dias, contas atrasadas, ajudante que faltou ou insatisfeito, segunda banca sem mercadoria ou sem ajudante, contrato acabando, proposta do Vértice. Nada é guardado: resolveu, sumiu. Na banca, selo "ESTOQUE BAIXO" / "CAIXOTE VAZIO". | `pending_service.gd`, `ui_root.gd` (`_refresh_pending`), `stall_view.gd` |
| **REF-05** eventos causados pelo jogo | Três eventos com gatilho no que acontece na feira e uma decisão para o jogador: **procura reprimida** (produto que pelo menos 8 fregueses procuram por dia e nenhuma banca tem, por 3 feiras: +60% de peso na lista de compras naquela feira por uma semana), **compra grande na CEASA** (levar mais de 40% da capacidade de um fornecedor: +20% no preço e menos caixas lá no dia seguinte) e **saturação** (4 bancas com o mesmo produto e sobrando mais da metade: o freguês espera 8% mais barato naquela feira por uma semana). Cada evento tem espera de 10 dias para repetir (a procura, no máximo uma por feira a cada 3 semanas). A **rádio da feira** guarda as notícias (eventos, aberturas, falências, idas e voltas do Vértice) e aparece na concorrência (M). `balance_sim` e `roi_test` contam os eventos. | `market_events.gd`, `market_effects.gd`, `customer_mind.gd`, `demand_model.gd`, `purchase_service.gd`, `day_service.gd`, `market_panel.gd` |
| **REF-06** Vértice reativo | Defesas ligadas ao que o jogador faz, cada uma com fala do Augusto e aviso no HUD: **corte de preço** (o jogador vende metade ou mais das unidades de um produto na feira: o Vértice baixa os 3 mais vendidos do jogador, até o custo; 10%/2 dias no Tranquilo, 15%/3 no Normal, 20%/4 no Difícil, com 7 dias de espera), **assédio** (REF-24, agora contado), **expansão** (segunda banca: o Vértice passa a ir a todas as feiras e leva 8/12/18% da freguesia da segunda banca) e **desistência por faixa de vitória** (35% da feira vale 1 ponto, 45% vale 2; dia fraco tira 1, abaixo de 25% zera; desiste com 3 pontos, 4 no Difícil). | `vertice_defense.gd`, `competitor_ai.gd` (`reprice`), `market_circuit.gd`, `expansion_service.gd`, `rival_lines.gd`, `difficulty.json`, `quest_service.gd` |
| **ART-03** fonte (parcial) | O "í" virava "⁄" ou "ſ" (acento grudado na haste). Agora a haste fica centrada sob o acento, com um pixel de folga. Folhas de prévia regeneradas. Falta conferir em 720p e 1440p. | `pixel_font.gd`, `docs/art/fonte_feirante*.png` |
| **QA-06** registro de playtest | Desligado por padrão. Ligado, grava uma linha JSON por dia fechado, fim de capítulo e fim de campanha em `user://playtest/partida_<seed>.jsonl`: dívida, caixa, PL, participação, atendidos e perdidos, passo do tutorial, lições vistas, sistemas usados, pechinchas, metas. Nada sai do computador; o botão só abre a pasta. | `scripts/infrastructure/telemetry/playtest_log.gd` |

**Testes:** `run_tests` 292/0 (novo `test_phase4`: regra de pechincha, save, simulação com regra, circuito contado, metas da região, receita por produto, plano de reposição, registro de playtest, lições); regressão 34/0; fumaça sem erros; fidelidade 0,0%; curva de preço 19%; sink igual ao da Fase 3.5 (PL R$ 23.035,92 no dia 120), já que nada disso mexe na economia dos bots. Os saves do jogador foram conferidos por hash antes e depois.

**Correção de teste:** o TEC-06 da regressão contava 600 quadros como "uns 10 segundos"; numa máquina mais rápida o prazo de 9 s não vencia a tempo. Agora o teste espera o prazo vencer de fato (com teto). O teste também fixa na memória as preferências que importam (tempo de pechincha, lições), para não depender das opções do jogador.

**O que ainda falta na Fase 4:**
- UX-03: a barra do topo passa da borda numa janela de 1600 px (já acontecia antes); por isso o "tamanho das janelas" não aumenta o HUD.
- ART-01 música licenciada (encomenda externa), ART-02 feedback audiovisual de venda e de clima, ART-04 sprites por arquivo.
- UX-05 teclado e controle; daltonismo.
- Playtest externo para medir os critérios de GD-10 (≥ 70% usam 3 sistemas antes do dia 30), GD-13 e UX-02.

---

# Anexo 1 — Economia hoje (atualizado)

**Fluxo de valor:** igual ao da revisão 1 (fornecedor → lote → preço → disposição a pagar → venda → razão), com estas mudanças:
- Compra é probabilidade contínua e o freguês escolhe a banca por um modelo logit (`customer_mind.gd`, `demand_model.gd`).
- O razão guarda saldos e totais diários e só os lançamentos dos últimos 7 dias (`ledger.gd`).
- Novas contas: juros, depreciação, contas a pagar, fiado a receber, aplicação, microcrédito, com checagem no `verify`.
- Cada feira do circuito tem público, movimento, taxa e concorrentes próprios (`data/markets/markets.json`, `market_circuit.gd`).

**Curva de preço atual** (`price_curve_test`, lucro bruto do dia por multiplicador do sugerido): sobe de R$ 333 (0,8×) até o máximo de R$ 995 (1,4×) e desce suavemente até R$ 52 (2,3×). Maior degrau: 19%. O preço sugerido aprende com o último dia, mas o lucro máximo continua em 1,4×: o sugerido ainda deixa dinheiro na mesa. Isso é aceitável se for intencional (o jogador descobre que pode cobrar mais), mas vale explicitar na lição de preços.

**Exploits conhecidos:** pausa e fim de jogo resolvidos; despesas evitáveis resolvidas. A verificar: combinações de crédito (ECO-09).

**Cenários de simulação recomendados (atualizados):**
1. Retorno isolado de cada investimento em 30/60 dias (ECO-07).
2. Bots explorador, imprudente, só perecível, só não perecível (QA-03).
3. Corrida de 120 e 365 dias em cada dificuldade, com PL, caixa parado, falências da IA.
4. Choques: 5 dias de chuva, quebra de safra dupla, falta do ajudante, Vértice Gourmet com o dobro do capital, calote em massa do fiado.

---

# Anexo 2 — Plano de QA (atualizado)

| Tipo | Já existe | Criar |
|---|---|---|
| Funcional | `run_tests.gd` (238) | Casos de ECO-09 |
| Integração / regressão | `smoke_test`, `regression_test` (34), `fidelity_test` | Cenários com 2ª banca, Kombi e contratos na cena real |
| Determinismo | `fidelity_test` (hash do razão em 10 dias) | Hash de 60 dias por dificuldade |
| Balanceamento | `balance_sim`, `price_curve_test`, `sink_test` | Bots novos (QA-03), critério de PL no `sink_test` |
| Save | Fuzz com 600 saves, validador, migração | Migração entre versões públicas |
| Interface | `screenshot_tour`, `hover_probe` | Tour em 5 resoluções com detecção de sobreposição |
| Desempenho / sessões longas | — | 300 dias sem crescimento de objetos (QA-05); FPS em hardware fraco (TEC-10) |
| Automação | Execução manual | CI no GitHub (QA-04) |
| Playtest humano | — | Roteiro com 10–20 pessoas + log local (QA-06) |

---

# Anexo 3 — Requisitos de publicação

Sem mudança em relação à revisão 1 (verificados na documentação oficial da Steam e do Godot em 12/12/2026): Store Presence e Game Build checklists; página em "Coming Soon" por pelo menos 2 semanas; assets nas dimensões atuais (Header 920×430, Small 462×174, Main 1232×706, Vertical 748×896, screenshots ≥ 1920×1080, Library Capsule 600×900, Library Hero 3840×1240, Library Logo, Library Header 920×430, ícones 256×256 e 184×184, Event Cover 800×450); Content Survey com a seção de IA generativa; licença MIT do Godot no jogo e `GODOT_COPYRIGHT.txt` no pacote.

---

# Anexo 4 — Identidade própria

As propostas da revisão 1 continuam válidas. Várias já existem como sistema e agora precisam de rosto e texto:
- **Circuito semanal de feiras:** existe (3 feiras). Falta dar a cada uma um personagem e uma freguesia com nome.
- **Fiado e caderneta:** existe. Falta a caderneta visível como objeto (quem deve, desde quando, histórico de calote).
- **Fregueses com memória:** a fidelidade existe no modelo, mas ainda é pouco visível.
- **Pregão, pechincha, xepa:** existem; ver GD-13 para que a pechincha continue boa no jogo longo.
- **A fazer:** barracas vizinhas vivas (pastel, caldo de cana), fiscalização e prefeitura, datas comemorativas.

---

# Anexo 5 — Método e limitações desta revisão

- Leitura dos commits `f23eac3`, `499617f` e `521360a` e conferência pontual do código nos itens citados.
- Execução de 7 testes e simulações headless (seção "O que foi executado"), com backup e conferência de hash da pasta de saves do jogador.
- **Não verificado nesta revisão:** capturas de tela e layout (não recapturados), build exportada, desempenho em hardware fraco, experiência de jogadores reais.
- Os números de balanceamento vêm da simulação fiel, que reproduz o jogo real no dia 1 com 0,0% de divergência, mas os bots tomam decisões diferentes das de uma pessoa. Servem para comparar versões e estratégias, não para prever a experiência de um iniciante.
- A causa de ECO-07 é hipótese; o sintoma é comprovado.
