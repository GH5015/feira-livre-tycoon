\# FEIRA LIVRE TYCOON

\## Game Design Document (GDD)

\*\*Versão:\*\* 1.0  

\*\*Data:\*\* Dezembro de 2026  

\*\*Status:\*\* Documento-base oficial do projeto



\---



\# 1. VISÃO GERAL



\## 1.1 Conceito



Feira Livre Tycoon é um simulador empresarial 2D ambientado no Brasil, no qual o jogador começa como um pequeno feirante e pode desenvolver seu negócio até construir um conglomerado empresarial com atuação nacional.



O jogo combina administração empresarial, simulação econômica, construção, logística, interação com personagens, gestão de funcionários, concorrência e expansão territorial.



A experiência será construída sobre dois pilares:



\- \*\*Gestão operacional e interação com o mundo:\*\* inspirada em Big Ambitions.

\- \*\*Profundidade econômica e empresarial:\*\* inspirada em Capitalism Lab.



O jogador não ficará limitado a administrar números em menus. Poderá circular pelo mundo, visitar fornecedores, comprar mercadorias, transportar produtos, organizar barracas, interagir com comerciantes e acompanhar pessoalmente suas operações.



Ao mesmo tempo, terá acesso a ferramentas empresariais avançadas, podendo administrar múltiplas unidades, controlar cadeias de abastecimento, estabelecer contratos, analisar concorrentes e delegar operações a gestores.



\## 1.2 Fantasia central



Começar com pouco dinheiro, uma pequena barraca e uma quantidade limitada de mercadorias.



Trabalhar para conquistar clientes, encontrar bons fornecedores, desenvolver uma reputação, contratar funcionários, abrir novas unidades e superar concorrentes.



No longo prazo, transformar uma operação comercial simples em uma empresa nacional, controlando diferentes etapas da cadeia de abastecimento.



\## 1.3 Objetivos de design



1\. Criar uma economia dinâmica e interconectada.

2\. Proporcionar interação física com o ambiente.

3\. Permitir crescimento empresarial sem limites artificiais rígidos.

4\. Desenvolver comerciantes e empresas independentes controlados por IA.

5\. Representar a realidade comercial brasileira.

6\. Permitir diferentes estratégias empresariais.

7\. Garantir que as decisões tenham consequências econômicas.

8\. Permitir campanhas longas com evolução persistente do mundo.



\# 2. REFERÊNCIAS E IDENTIDADE



\## 2.1 Big Ambitions



Elementos de inspiração:



\- Personagem controlável.

\- Exploração de ambientes urbanos.

\- Imóveis comerciais.

\- Aluguel e aquisição de propriedades.

\- Compra de equipamentos.

\- Aquisição de mercadorias.

\- Transporte de produtos.

\- Contratação de funcionários.

\- Operação direta de estabelecimentos.

\- Crescimento gradual do negócio.

\- Delegação de atividades.



\## 2.2 Capitalism Lab



Elementos de inspiração:



\- Economia baseada em oferta e demanda.

\- Cadeias produtivas e comerciais.

\- Concorrência empresarial.

\- Gestão de preços e margens.

\- Fornecedores e contratos.

\- Administração financeira.

\- Gestão corporativa.

\- Expansão territorial.

\- Inteligência artificial empresarial.

\- Análise de indicadores econômicos.

\- Subsidiárias e estruturas administrativas.



\## 2.3 Diferencial próprio



A identidade de Feira Livre Tycoon será construída sobre o comércio popular brasileiro.



Elementos característicos:



\- Feiras livres municipais.

\- Feirantes independentes.

\- Negociação direta.

\- Relações comerciais informais.

\- Centrais atacadistas e CEASAs.

\- Produtores rurais.

\- Sazonalidade agrícola.

\- Fiscalização municipal.

\- Montagem e desmontagem das feiras.

\- Produtos regionais.

\- Concorrência entre comerciantes.

\- Relações de confiança entre fornecedores e compradores.



O jogo não será uma reprodução de nenhuma das referências. Os sistemas deverão ser adaptados e combinados para formar uma experiência própria.



\# 3. CONFIGURAÇÕES FUNDAMENTAIS



| Característica | Definição |

|---|---|

| Plataforma | PC |

| Perspectiva | 2D |

| Identidade visual | Realista |

| Ambientação | Brasil |

| Controle | Misto |

| Tempo | Híbrido |

| Clientes | Individuais com otimização |

| Propriedade | Própria e independente |

| Profundidade econômica | Extrema |

| Dimensão geográfica | Nacional |

| Arquitetura proposta | Modular |

| Motor proposto | Godot |



A escolha definitiva entre top-down, isométrico e 2D oblíquo ainda está pendente.



\# 4. EXPERIÊNCIA DO JOGADOR



O jogo terá dois níveis de experiência.



\## 4.1 Experiência operacional



O jogador poderá:



\- Caminhar pelo ambiente.

\- Interagir com objetos e personagens.

\- Visitar fornecedores.

\- Comprar mercadorias.

\- Transportar produtos.

\- Organizar estoques.

\- Construir barracas.

\- Atender clientes.

\- Negociar com comerciantes.

\- Inspecionar estabelecimentos.

\- Dirigir veículos.



\## 4.2 Experiência administrativa



O jogador poderá:



\- Consultar relatórios.

\- Definir preços.

\- Gerenciar funcionários.

\- Controlar estoques.

\- Negociar contratos.

\- Administrar fornecedores.

\- Gerenciar propriedades.

\- Avaliar investimentos.

\- Controlar empresas.

\- Gerenciar subsidiárias.

\- Analisar concorrentes.

\- Planejar expansões.



As atividades poderão ser realizadas pessoalmente ou delegadas.



\# 5. PERSONAGEM DO JOGADOR



O jogador terá um personagem próprio, controlável no ambiente 2D.



\## 5.1 Atributos



\- Experiência empresarial.

\- Habilidade de negociação.

\- Conhecimento comercial.

\- Capacidade administrativa.

\- Habilidade logística.

\- Reputação pessoal.



\## 5.2 Interações



O personagem poderá conversar, negociar, comprar, vender, contratar, inspecionar e executar atividades comerciais.



\## 5.3 Necessidades pessoais



Poderão existir sistemas simplificados de energia, descanso e alimentação.



Esses sistemas deverão complementar a experiência, sem transformar o jogo em um simulador de sobrevivência.



\# 6. MUNDO E GEOGRAFIA



O mundo será baseado no território brasileiro.



\## 6.1 Organização territorial



\- País.

\- Regiões.

\- Estados.

\- Municípios.

\- Bairros.

\- Distritos.

\- Feiras.

\- Estabelecimentos.



\## 6.2 Escala geográfica



A dimensão nacional será representada por uma combinação de mapas locais detalhados e mapas estratégicos regionais.



O jogador poderá operar negócios em diferentes municípios e estados sem que cada quilômetro do território precise ser renderizado.



\## 6.3 Mundo persistente



O mundo continuará evoluindo independentemente da presença do jogador.



Empresas poderão crescer, falir, contratar, demitir, alterar preços e estabelecer relações comerciais.



\# 7. SISTEMA DE FEIRAS



As feiras serão os principais ambientes comerciais do jogo.



Cada feira possuirá:



\- Localização.

\- Capacidade.

\- Infraestrutura.

\- Quantidade de barracas.

\- Fluxo de consumidores.

\- Reputação.

\- Concorrência.

\- Condições de acesso.

\- Custos operacionais.

\- Regras municipais.



\## 7.1 Funcionamento



As feiras poderão operar em dias e horários determinados.



O sistema deverá contemplar:



\- Montagem.

\- Funcionamento.

\- Abastecimento.

\- Desmontagem.

\- Limpeza.

\- Fiscalização.

\- Manutenção.



\## 7.2 Propriedade



O jogador poderá administrar feiras próprias ou participar de feiras administradas por terceiros.



Feirantes independentes poderão alugar espaços e desenvolver seus próprios negócios.



\# 8. SISTEMA DE BARRACAS



Cada barraca será uma unidade comercial configurável.



Atributos:



\- Dimensões.

\- Equipamentos.

\- Capacidade de exposição.

\- Estoque.

\- Funcionários.

\- Produtos.

\- Preços.

\- Reputação.

\- Custos.

\- Produtividade.



O jogador poderá construir, reformar, ampliar, equipar e personalizar barracas.



\# 9. PRODUTOS E MERCADORIAS



Cada produto possuirá características econômicas e físicas.



Atributos:



\- Identificador.

\- Nome.

\- Categoria.

\- Unidade de medida.

\- Preço de referência.

\- Qualidade.

\- Custo de aquisição.

\- Validade.

\- Perecibilidade.

\- Sensibilidade à temperatura.

\- Sazonalidade.

\- Demanda.

\- Produtos substitutos.

\- Procedência.



\## 9.1 Categorias



\- Frutas.

\- Verduras.

\- Legumes.

\- Carnes.

\- Pescados.

\- Laticínios.

\- Grãos.

\- Temperos.

\- Flores.

\- Alimentos processados.

\- Produtos regionais.

\- Utensílios e artigos domésticos.



\## 9.2 Qualidade



A qualidade poderá ser afetada por:



\- Procedência.

\- Conservação.

\- Transporte.

\- Armazenamento.

\- Tempo em estoque.

\- Manuseio.



Produtos de qualidade superior poderão alcançar preços maiores.



\# 10. FORNECEDORES E ABASTECIMENTO



Tipos:



\- Produtores rurais.

\- Cooperativas.

\- Centrais atacadistas.

\- Distribuidores.

\- Indústrias.

\- Importadores.



Cada fornecedor terá capacidade, estoque, preços, reputação, confiabilidade, localização, condições de pagamento e capacidade logística.



\## 10.1 Negociação



O jogador poderá:



\- Comprar à vista.

\- Comprar a prazo.

\- Negociar preços.

\- Contratar fornecimento recorrente.

\- Negociar volumes.

\- Estabelecer exclusividade.

\- Avaliar fornecedores alternativos.



\## 10.2 Relações comerciais



Histórico, volume de compras, pontualidade e reputação poderão influenciar condições comerciais.



\# 11. ESTOQUE E ARMAZENAMENTO



O estoque será controlado por lotes.



Cada lote possuirá:



\- Produto.

\- Quantidade.

\- Custo unitário.

\- Data de aquisição.

\- Validade.

\- Qualidade.

\- Fornecedor.

\- Local de armazenamento.



\## 11.1 Regras



\- Entrada e saída de mercadorias.

\- Perdas por deterioração.

\- Vencimento.

\- Reposição.

\- Transferências.

\- Controle de qualidade.

\- Custo médio e rastreabilidade.



A conservação inadequada poderá gerar perdas financeiras.



\# 12. CLIENTES E CONSUMIDORES



Os clientes serão agentes individuais otimizados.



\## 12.1 Perfil individual



Cada cliente poderá possuir:



\- Renda.

\- Orçamento.

\- Preferências.

\- Hábitos.

\- Sensibilidade a preços.

\- Frequência de compras.

\- Fidelidade.

\- Exigência de qualidade.

\- Localização.

\- Satisfação.



\## 12.2 Comportamento



O cliente poderá:



1\. Escolher uma feira.

2\. Procurar estabelecimentos.

3\. Comparar preços e qualidade.

4\. Avaliar sua capacidade de compra.

5\. Comprar ou desistir.

6\. Avaliar a experiência.

7\. Retornar futuramente.



\## 12.3 Otimização



Clientes próximos serão simulados individualmente com maior detalhamento.



Populações distantes poderão ser representadas por grupos estatísticos.



\# 13. FUNCIONÁRIOS



Funções:



\- Vendedor.

\- Caixa.

\- Repositor.

\- Estoquista.

\- Motorista.

\- Transportador.

\- Gerente.

\- Supervisor.

\- Comprador.

\- Administrador.



Atributos:



\- Experiência.

\- Produtividade.

\- Velocidade.

\- Precisão.

\- Atendimento.

\- Confiabilidade.

\- Salário.

\- Especialização.



Sistemas complementares:



\- Contratação.

\- Demissão.

\- Treinamento.

\- Promoção.

\- Escalas.

\- Fadiga.

\- Absenteísmo.

\- Rotatividade.

\- Satisfação.



\# 14. ECONOMIA E FORMAÇÃO DE PREÇOS



A economia será um dos sistemas centrais do projeto.



Os preços serão influenciados por:



\- Oferta.

\- Demanda.

\- Custo de aquisição.

\- Concorrência.

\- Qualidade.

\- Sazonalidade.

\- Logística.

\- Inflação.

\- Poder de compra.

\- Condições regionais.



\## 14.1 Elasticidade



A demanda deverá reagir a alterações de preço.



Produtos essenciais e produtos substituíveis terão comportamentos diferentes.



\## 14.2 Concorrência



Empresas concorrentes poderão modificar preços, qualidade, estoques, publicidade e estratégias comerciais.



\## 14.3 Inflação



O mundo possuirá indicadores de inflação, custos e preços regionais.



A inflação não será aplicada como um multiplicador aleatório. Deverá surgir de mudanças econômicas coerentes.



\# 15. PRODUÇÃO AGRÍCOLA E SAZONALIDADE



A produção será simulada por região, produtor e produto.



Variáveis:



\- Capacidade produtiva.

\- Área cultivada.

\- Insumos.

\- Produtividade.

\- Custos.

\- Clima.

\- Ciclo de cultivo.

\- Safras.

\- Perdas.



Eventos climáticos poderão afetar regiões de maneira diferente.



\# 16. LOGÍSTICA E TRANSPORTE



O jogador poderá utilizar transporte terceirizado ou frota própria.



Veículos:



\- Motocicletas.

\- Utilitários.

\- Vans.

\- Caminhões leves.

\- Caminhões pesados.

\- Caminhões refrigerados.



Variáveis:



\- Capacidade.

\- Consumo.

\- Combustível.

\- Distância.

\- Tempo.

\- Manutenção.

\- Pedágios.

\- Conservação da carga.



\## 16.1 Centros de distribuição



Permitirão:



\- Consolidar compras.

\- Armazenar mercadorias.

\- Distribuir produtos.

\- Gerenciar grandes volumes.

\- Abastecer múltiplas unidades.



\# 17. IMÓVEIS E CONSTRUÇÃO



O jogador poderá alugar, comprar, vender, construir e reformar propriedades.



Categorias:



\- Pontos comerciais.

\- Terrenos.

\- Galpões.

\- Depósitos.

\- Câmaras frias.

\- Escritórios.

\- Centros de distribuição.

\- Estruturas de feiras.



A localização influenciará demanda, acesso, logística e valorização imobiliária.



\# 18. MARCAS E MARKETING



O jogador poderá criar e desenvolver marcas comerciais.



Mecânicas:



\- Identidade visual.

\- Embalagens.

\- Publicidade.

\- Promoções.

\- Fidelização.

\- Qualidade.

\- Reputação.

\- Posicionamento comercial.



A reputação poderá influenciar a disposição dos clientes em comprar e pagar por determinados produtos.



\# 19. COMERCIANTES INDEPENDENTES



Feirantes independentes terão empresas próprias.



Poderão:



\- Alugar espaços.

\- Contratar funcionários.

\- Comprar mercadorias.

\- Negociar contratos.

\- Fazer investimentos.

\- Concorrer.

\- Expandir.

\- Contrair dívidas.

\- Encerrar atividades.



Cada comerciante terá personalidade, capital, experiência, ambição, tolerância a riscos e capacidade administrativa.



\# 20. SISTEMA FINANCEIRO E CONTABILIDADE



Cada empresa possuirá contabilidade própria.



\## 20.1 Estrutura



\- Caixa.

\- Bancos.

\- Ativos.

\- Passivos.

\- Patrimônio líquido.

\- Receitas.

\- Custos.

\- Despesas.

\- Empréstimos.

\- Contas a pagar.

\- Contas a receber.



\## 20.2 Contabilidade



O sistema utilizará partidas dobradas.



Toda operação financeira deverá gerar lançamentos consistentes.



\## 20.3 Indicadores



\- Faturamento.

\- Receita líquida.

\- CMV.

\- Lucro bruto.

\- Resultado operacional.

\- EBITDA simplificado.

\- Resultado líquido.

\- Margem de contribuição.

\- Ponto de equilíbrio.

\- Capital de giro.

\- Liquidez.

\- Endividamento.

\- ROI.

\- ROE.



\## 20.4 Tributação



A tributação será inspirada na realidade brasileira, inicialmente simplificada e posteriormente expansível.



\# 21. GESTÃO CORPORATIVA



O jogador poderá desenvolver uma estrutura empresarial com diferentes níveis administrativos.



Estrutura prevista:



\- Diretoria central.

\- Departamentos.

\- Gerências regionais.

\- Subsidiárias.

\- Unidades comerciais.



Departamentos:



\- Comercial.

\- Compras.

\- Logística.

\- Financeiro.

\- Recursos humanos.

\- Marketing.

\- Operações.



\## 21.1 Delegação



O jogador poderá definir políticas empresariais e delegar decisões a gestores.



Os gestores terão competência, experiência, autonomia e custos próprios.



\## 21.2 Expansão corporativa



Possibilidades:



\- Abrir unidades.

\- Comprar concorrentes.

\- Fundir empresas.

\- Criar subsidiárias.

\- Adquirir fornecedores.

\- Expandir para outros estados.



\# 22. INTELIGÊNCIA ARTIFICIAL



A IA deverá controlar clientes, fornecedores, comerciantes, concorrentes e gestores.



\## 22.1 Princípios



\- Decisões baseadas em objetivos.

\- Avaliação de recursos.

\- Restrições financeiras.

\- Histórico de resultados.

\- Personalidades distintas.

\- Estratégias econômicas.



\## 22.2 Concorrentes



Poderão abrir unidades, alterar preços, investir, contratar, adquirir imóveis e disputar fornecedores.



\## 22.3 Implementação



A primeira abordagem será baseada em regras, pontuação de ações e avaliação econômica.



Aprendizado de máquina não é requisito do projeto.



\# 23. EVENTOS E MUNDO DINÂMICO



Eventos possíveis:



\- Quebra de safra.

\- Chuvas intensas.

\- Enchentes.

\- Secas.

\- Greves.

\- Problemas logísticos.

\- Inflação.

\- Mudanças de legislação.

\- Fiscalização.

\- Expansão urbana.

\- Crises econômicas.

\- Novos concorrentes.



Os eventos deverão gerar consequências regionais e econômicas coerentes.



\# 24. TEMPO E SIMULAÇÃO



O jogo utilizará tempo híbrido.



O relógio avançará durante a operação, com opções de pausa e aceleração.



Atividades operacionais poderão ocorrer em tempo real, enquanto processos econômicos mais amplos serão atualizados em intervalos apropriados.



A simulação deverá diferenciar:



\- Processamento visual.

\- Processamento individual.

\- Processamento econômico.

\- Processamento regional.

\- Processamento nacional.



\# 25. PROGRESSÃO



Etapas sugeridas:



1\. Feirante autônomo.

2\. Empresário local.

3\. Proprietário de múltiplas barracas.

4\. Administrador de feiras.

5\. Empresário regional.

6\. Grupo empresarial.

7\. Conglomerado nacional.



Não haverá obrigação de seguir uma única especialização.



O jogador poderá priorizar varejo, atacado, produção, logística, administração de feiras ou integração vertical.



\# 26. INTERFACE E CONTROLES



A interface terá dois contextos:



\*\*Operacional:\*\* mapa, personagem, interações, construção e inspeção.



\*\*Administrativo:\*\* relatórios, finanças, estoques, fornecedores, contratos, funcionários e expansão.



Controles preliminares:



\- WASD: movimentação.

\- Mouse: câmera e interação.

\- Scroll: zoom.

\- Clique esquerdo: selecionar.

\- Esc: cancelar.

\- B: construção.

\- F: finanças.

\- I: estoque.

\- E: funcionários.

\- S: fornecedores.

\- Espaço: pausar.

\- Teclas numéricas: velocidade da simulação.



\# 27. ARQUITETURA TÉCNICA



Motor proposto: Godot.



A arquitetura deverá separar:



1\. Presentation Layer.

2\. Application Layer.

3\. Domain Layer.

4\. Infrastructure Layer.



Princípios:



\- Modularidade.

\- Separação de responsabilidades.

\- Dados configuráveis.

\- Eventos entre sistemas.

\- Identificadores únicos.

\- Testes automatizados.

\- Simulação independente da interface.

\- Persistência versionada.



Módulos principais:



\- Core.

\- Character.

\- World.

\- Economy.

\- Finance.

\- Products.

\- Inventory.

\- Businesses.

\- Customers.

\- Suppliers.

\- Employees.

\- Logistics.

\- Construction.

\- Geography.

\- Agriculture.

\- AI.

\- Corporate.

\- Persistence.



\# 28. MODELO DE DADOS



Entidades principais:



\- World.

\- Region.

\- State.

\- Municipality.

\- District.

\- Market.

\- Stall.

\- Business.

\- Person.

\- CustomerProfile.

\- Employee.

\- Supplier.

\- Product.

\- InventoryLot.

\- Transaction.

\- Contract.

\- Vehicle.

\- Warehouse.

\- Event.

\- Building.

\- CompanyGroup.

\- Subsidiary.

\- Manager.



Pessoas poderão desempenhar diferentes papéis.



Dados econômicos deverão utilizar precisão controlada para evitar inconsistências financeiras.



Dados estáticos deverão ser separados do estado dinâmico da campanha.



\# 29. PERSISTÊNCIA



Estratégia proposta:



\- JSON versionado para dados estruturados e intercâmbio.

\- SQLite para históricos, transações e coleções extensas.

\- Resources e configurações para conteúdo estático.



Requisitos:



\- Salvamento automático.

\- Salvamento manual.

\- Backup.

\- Integridade.

\- Migração de versões.

\- Recuperação de arquivos corrompidos.

\- Consistência entre módulos.



\# 30. DESEMPENHO



A simulação deverá utilizar níveis de detalhe.



\- Clientes próximos: processamento individual e visual.

\- Clientes distantes: processamento simplificado.

\- Populações regionais: processamento agregado.

\- Empresas relevantes: decisões individuais periódicas.

\- Empresas pequenas distantes: processamento agregado.

\- Economia nacional: indicadores e atualizações por lotes.



A otimização deverá ser orientada por medições e testes.



\# 31. ESCOPO DO PRIMEIRO PROTÓTIPO



\## Feira Livre Tycoon 0.1



Objetivo: entregar uma experiência operacional e comercial completa em pequena escala.



Conteúdo:



\- Um mapa jogável.

\- Uma feira.

\- Uma barraca inicial.

\- Um personagem controlável.

\- Um fornecedor visitável.

\- Cinco categorias de produtos.

\- Vinte produtos.

\- Três fornecedores.

\- Dez perfis de clientes.

\- Cinco funcionários possíveis.

\- Sistema de compras.

\- Transporte básico.

\- Estoque e validade.

\- Vendas.

\- Preços.

\- Painel financeiro.

\- Relógio híbrido.

\- Salvamento.



\## Critérios de conclusão



O jogador deverá conseguir:



1\. Iniciar uma campanha.

2\. Caminhar pelo mapa.

3\. Interagir com objetos e personagens.

4\. Visitar um fornecedor.

5\. Comprar mercadorias.

6\. Transportar produtos.

7\. Organizar estoque.

8\. Definir preços.

9\. Atender clientes.

10\. Registrar vendas.

11\. Consultar resultados financeiros.

12\. Fechar o dia.

13\. Salvar e carregar a campanha.



\# 32. ROADMAP



\*\*Fase 1: Fundação\*\*

\- Projeto Godot.

\- Arquitetura.

\- Personagem.

\- Câmera.

\- Mapa.

\- Interações.

\- Relógio.

\- Salvamento.



\*\*Fase 2: Operação comercial\*\*

\- Barracas.

\- Produtos.

\- Fornecedores.

\- Compras.

\- Estoque.

\- Vendas.



\*\*Fase 3: Simulação humana\*\*

\- Clientes.

\- Funcionários.

\- Atendimento.

\- Satisfação.

\- Produtividade.



\*\*Fase 4: Economia\*\*

\- Oferta e demanda.

\- Precificação.

\- Concorrência.

\- Comerciantes independentes.

\- Contratos.



\*\*Fase 5: Administração\*\*

\- Contabilidade.

\- Finanças.

\- Imóveis.

\- Construção.

\- Marketing.



\*\*Fase 6: Expansão\*\*

\- Múltiplas unidades.

\- Centros de distribuição.

\- Veículos.

\- Gestores.

\- Subsidiárias.



\*\*Fase 7: Economia nacional\*\*

\- Produção agrícola.

\- Estados e municípios.

\- Logística interestadual.

\- Economia regional.

\- Eventos nacionais.



\*\*Fase 8: Polimento\*\*

\- Balanceamento.

\- Otimização.

\- Interface.

\- Animações.

\- Áudio.

\- Testes.

\- Lançamento.



\# 33. PRINCÍPIOS INEGOCIÁVEIS DO PROJETO



1\. O mundo econômico não existe exclusivamente em função do jogador.

2\. Empresas independentes devem ter autonomia.

3\. Toda operação financeira deve ser rastreável.

4\. Estoques devem respeitar quantidades, custos e validade.

5\. Decisões econômicas devem gerar consequências.

6\. O jogador deve conseguir compreender os motivos dos resultados.

7\. A expansão deve exigir capacidade administrativa.

8\. A simulação deve continuar coerente em campanhas longas.

9\. A experiência operacional e a administrativa devem funcionar integradas.

10\. A arquitetura deve permitir expansão sem reconstrução completa dos sistemas.



\# 34. VISÃO FINAL



Feira Livre Tycoon pretende oferecer uma experiência empresarial profunda e imersiva, na qual uma pequena barraca pode se transformar em uma rede comercial nacional.



O jogador terá liberdade para trabalhar pessoalmente, administrar equipes, negociar, investir, construir, competir e expandir.



O mundo terá seus próprios consumidores, fornecedores, comerciantes, empresas e transformações econômicas.



A ambição é construir um simulador em que o jogador não apenas observe números crescerem, mas entenda, influencie e participe de toda a estrutura econômica que sustenta seu negócio.



\*\*Da primeira barraca ao maior conglomerado de feiras do Brasil.\*\*

