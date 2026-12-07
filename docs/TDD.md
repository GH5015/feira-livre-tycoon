\# FEIRA LIVRE TYCOON

\## Technical Design Document (TDD)

\*\*Versão:\*\* 1.0  

\*\*Data:\*\* Dezembro de 2026  

\*\*Motor:\*\* Godot Engine 4.x  

\*\*Linguagem principal:\*\* GDScript  

\*\*Plataforma-alvo:\*\* PC  

\*\*Resolução-base:\*\* 1920 × 1080  

\*\*Perspectiva:\*\* 2D Top-Down



\---



\# 1. OBJETIVO DO DOCUMENTO



Este documento define a arquitetura técnica e as diretrizes de implementação do Feira Livre Tycoon.



O projeto deverá ser construído para suportar uma simulação empresarial de grande escala, começando com uma única barraca e podendo evoluir para um conglomerado que domine a maioria das vendas das feiras livres brasileiras.



A arquitetura deverá permitir expansão progressiva sem exigir reconstruções estruturais.



\## 1.1 Princípios técnicos fundamentais



1\. Separação entre simulação, apresentação e interface.

2\. Sistemas independentes e modularizados.

3\. Dados econômicos centralizados e rastreáveis.

4\. Empresas controladas por jogadores e por inteligência artificial utilizando as mesmas regras.

5\. Simulação escalável, com diferentes níveis de detalhamento.

6\. Persistência confiável para campanhas longas.

7\. Conteúdo configurável por dados externos.

8\. Comunicação entre módulos por interfaces e eventos.

9\. Testes automatizados para regras econômicas.

10\. Compatibilidade com futuras expansões geográficas e empresariais.



\# 2. STACK TECNOLÓGICA



\## 2.1 Tecnologias principais



| Tecnologia | Responsabilidade |

|---|---|

| Godot Engine 4.x | Motor do jogo |

| GDScript | Lógica principal |

| SQLite | Persistência econômica e histórica |

| JSON | Configurações, importação e exportação |

| Godot Resources | Definições de conteúdo e objetos |

| Git | Versionamento |

| GUT ou testes próprios | Testes automatizados |



A versão exata do Godot deverá ser fixada no repositório no início do desenvolvimento, evitando atualizações automáticas que possam comprometer a compatibilidade.



\## 2.2 Bibliotecas e dependências



A prioridade será utilizar recursos nativos do Godot.



Dependências externas só serão adicionadas quando houver necessidade técnica clara.



O banco SQLite deverá ser acessado por uma camada de abstração, evitando que regras de negócio dependam diretamente de uma biblioteca específica.



\# 3. ARQUITETURA GERAL



O projeto utilizará arquitetura modular em camadas.



\## 3.1 Camadas



\### A. Presentation Layer



Responsável por tudo que o jogador visualiza e manipula.



Componentes:

\- Cenas do mundo.

\- Personagem.

\- Câmera.

\- Barracas.

\- Clientes visíveis.

\- Veículos.

\- Construções.

\- Animações.

\- Interface gráfica.

\- Painéis administrativos.

\- Mapas e gráficos.



A camada de apresentação não deverá calcular diretamente lucros, impostos, custos ou decisões econômicas.



\### B. Application Layer



Responsável por coordenar operações.



Exemplos:

\- Realizar compra de mercadorias.

\- Registrar venda.

\- Contratar funcionário.

\- Abrir estabelecimento.

\- Comprar imóvel.

\- Criar contrato.

\- Transferir estoque.

\- Processar fechamento diário.



Essa camada recebe solicitações da interface e aciona os serviços de domínio.



\### C. Domain Layer



Contém as regras fundamentais do jogo.



Módulos:

\- Economia.

\- Finanças.

\- Produtos.

\- Estoques.

\- Empresas.

\- Clientes.

\- Funcionários.

\- Fornecedores.

\- Logística.

\- Geografia.

\- Agricultura.

\- Concorrência.

\- Inteligência artificial.

\- Gestão corporativa.



As regras dessa camada deverão funcionar independentemente da interface gráfica.



\### D. Infrastructure Layer



Responsável pelos recursos técnicos.



Componentes:

\- Banco de dados.

\- Salvamento.

\- Carregamento.

\- Logs.

\- Configurações.

\- Importação de dados.

\- Gerenciamento de arquivos.

\- Migração de versões.

\- Serviços de desempenho.



\## 3.2 Fluxo arquitetural



Interface → Application Service → Domain Service → Repositório de dados.



O resultado retorna por eventos ou respostas controladas.



Exemplo de venda:



1\. O cliente solicita um produto.

2\. O sistema verifica disponibilidade.

3\. O sistema calcula o preço.

4\. O pagamento é processado.

5\. O estoque é atualizado.

6\. A movimentação financeira é registrada.

7\. A satisfação do cliente é atualizada.

8\. Os indicadores comerciais recebem a nova informação.



Nenhuma venda poderá alterar apenas o dinheiro sem atualizar o estoque e os registros correspondentes.



\# 4. ESTRUTURA DE DIRETÓRIOS



Estrutura inicial recomendada:



```text

feira\_livre\_tycoon/

│

├── project.godot

│

├── assets/

│   ├── characters/

│   ├── customers/

│   ├── buildings/

│   ├── stalls/

│   ├── products/

│   ├── vehicles/

│   ├── environments/

│   ├── interface/

│   ├── audio/

│   └── fonts/

│

├── scenes/

│   ├── main/

│   ├── world/

│   ├── character/

│   ├── market/

│   ├── business/

│   ├── vehicles/

│   └── interface/

│

├── scripts/

│   ├── core/

│   ├── application/

│   ├── domain/

│   │   ├── economy/

│   │   ├── finance/

│   │   ├── products/

│   │   ├── inventory/

│   │   ├── businesses/

│   │   ├── customers/

│   │   ├── suppliers/

│   │   ├── employees/

│   │   ├── logistics/

│   │   ├── geography/

│   │   ├── agriculture/

│   │   ├── construction/

│   │   ├── competition/

│   │   ├── corporate/

│   │   └── ai/

│   │

│   ├── infrastructure/

│   │   ├── database/

│   │   ├── persistence/

│   │   ├── logging/

│   │   └── configuration/

│   │

│   └── presentation/

│       ├── camera/

│       ├── ui/

│       └── world/

│

├── data/

│   ├── products/

│   ├── suppliers/

│   ├── customers/

│   ├── geography/

│   ├── events/

│   ├── companies/

│   └── balancing/

│

├── database/

│   ├── schemas/

│   └── migrations/

│

├── tests/

│   ├── unit/

│   ├── integration/

│   ├── economy/

│   ├── finance/

│   └── persistence/

│

└── docs/

&#x20;   ├── GDD.md

&#x20;   ├── TDD.md

&#x20;   └── CHANGELOG.md

```



\# 5. SISTEMA CENTRAL DO JOGO



\## 5.1 GameManager



Responsabilidades:

\- Inicializar a campanha.

\- Coordenar os principais sistemas.

\- Gerenciar o estado geral do jogo.

\- Controlar pausa.

\- Controlar carregamento.

\- Coordenar transições de cena.



Não deverá concentrar todas as regras de negócio.



\## 5.2 WorldManager



Responsável por:

\- Gerenciar o mundo carregado.

\- Ativar e desativar regiões.

\- Carregar mapas.

\- Controlar entidades físicas.

\- Gerenciar áreas próximas do jogador.

\- Coordenar níveis de simulação.



\## 5.3 SimulationManager



Responsável por:

\- Controlar ciclos econômicos.

\- Executar atualizações periódicas.

\- Processar empresas independentes.

\- Atualizar mercados.

\- Processar eventos.

\- Gerenciar simulação acelerada.



\## 5.4 EventBus



Sistema de comunicação desacoplada.



Eventos iniciais:



```text

SALE\_COMPLETED

PURCHASE\_COMPLETED

STOCK\_UPDATED

PRODUCT\_EXPIRED

EMPLOYEE\_HIRED

EMPLOYEE\_DISMISSED

BUSINESS\_CREATED

BUSINESS\_CLOSED

CONTRACT\_SIGNED

VEHICLE\_PURCHASED

PROPERTY\_ACQUIRED

MARKET\_SHARE\_UPDATED

ECONOMIC\_EVENT\_STARTED

DAY\_STARTED

DAY\_ENDED

```



Os eventos comunicam acontecimentos. Eles não substituem operações transacionais nem devem ser utilizados como único mecanismo de persistência.



\# 6. SISTEMA DE TEMPO E SIMULAÇÃO



\## 6.1 Modelo temporal híbrido



O jogo combinará:



\- Tempo em tempo real para movimentação e interação.

\- Simulação em intervalos para processos econômicos.

\- Fechamento diário para consolidação financeira.

\- Atualizações periódicas para empresas distantes.



\## 6.2 Unidade de tempo



A unidade interna será o minuto simulado.



O relógio deverá permitir:



\- Pausa.

\- Velocidade normal.

\- Velocidade acelerada.

\- Velocidade máxima configurável.



A velocidade do relógio não deverá depender da quantidade de quadros por segundo.



\## 6.3 Ciclos de processamento



| Frequência | Processos |

|---|---|

| Contínua | Movimento e colisões |

| A cada intervalo curto | Clientes próximos e interações |

| A cada intervalo comercial | Vendas, demanda e reposição |

| Horária | Operações empresariais e logística |

| Diária | Fechamento financeiro e vencimentos |

| Semanal | Planejamento empresarial e contratos |

| Mensal | Relatórios, tendências e indicadores |



Os intervalos serão configuráveis.



\# 7. SISTEMA GEOGRÁFICO



\## 7.1 Hierarquia geográfica



```text

Brasil

&#x20;└── Região

&#x20;     └── Estado

&#x20;          └── Município

&#x20;               └── Distrito

&#x20;                    └── Bairro

&#x20;                         └── Feira

&#x20;                              └── Barracas

```



Cada entidade terá identificador único.



\## 7.2 Entidades geográficas



\*\*Region\*\*

\- ID.

\- Nome.

\- Estados associados.

\- Características econômicas.



\*\*State\*\*

\- ID.

\- Nome.

\- Sigla.

\- Região.

\- Indicadores econômicos.



\*\*Municipality\*\*

\- ID.

\- Nome.

\- Estado.

\- População.

\- Renda média.

\- Custo de vida.

\- Demanda regional.



\*\*District\*\*

\- ID.

\- Nome.

\- Município.

\- Densidade populacional.

\- Perfil comercial.



\*\*Market\*\*

\- ID.

\- Nome.

\- Localização.

\- Capacidade.

\- Infraestrutura.

\- Quantidade de barracas.

\- Fluxo de clientes.

\- Custos operacionais.

\- Regras administrativas.

\- Reputação.



O mapa nacional será uma representação estratégica, não uma reprodução física detalhada de todos os municípios brasileiros.



\# 8. SISTEMA DE PERSONAGEM E MUNDO FÍSICO



\## 8.1 Personagem



O personagem terá:

\- Posição.

\- Velocidade.

\- Direção.

\- Animação.

\- Inventário pessoal.

\- Dinheiro disponível.

\- Reputação.

\- Atributos comerciais.



Atributos:

\- Negociação.

\- Administração.

\- Logística.

\- Conhecimento de produtos.

\- Atendimento.



Os atributos poderão influenciar resultados, mas não substituirão os sistemas empresariais.



\## 8.2 Câmera híbrida



A câmera terá dois modos:



\*\*Modo próximo\*\*

\- Acompanha o personagem.

\- Mostra detalhes das barracas.

\- Permite interação física.



\*\*Modo estratégico\*\*

\- Permite afastamento.

\- Mostra estabelecimentos e áreas maiores.

\- Facilita construção e planejamento.



A interface deverá adaptar seus elementos ao nível de aproximação.



\## 8.3 Construção híbrida



Objetos pequenos poderão utilizar encaixe em grade.



Objetos grandes poderão ser posicionados livremente, respeitando:

\- Colisões.

\- Limites do terreno.

\- Áreas de circulação.

\- Restrições de construção.

\- Infraestrutura existente.



A construção deverá possuir validação antes da confirmação.



\# 9. SISTEMA DE PRODUTOS



Cada produto deverá possuir:



```text

Product

\- id

\- name

\- category\_id

\- unit

\- base\_price

\- base\_quality

\- perishability

\- shelf\_life

\- temperature\_requirement

\- seasonality

\- demand\_sensitivity

\- substitution\_group

\- origin

\- production\_type

```



Categorias iniciais:

\- Frutas.

\- Verduras e legumes.

\- Carnes.

\- Pescados.

\- Laticínios.

\- Mercearia.

\- Produtos processados.



Os produtos deverão permitir variações de qualidade, procedência, custo e validade.



A definição do produto será separada dos lotes existentes em estoque.



\# 10. SISTEMA DE ESTOQUE



O estoque será controlado por lotes.



Cada lote conterá:

\- ID.

\- Produto.

\- Quantidade.

\- Custo unitário.

\- Fornecedor.

\- Data de entrada.

\- Validade.

\- Qualidade.

\- Localização.



\## 10.1 Regras



1\. Mercadorias poderão vencer.

2\. Mercadorias perecíveis poderão perder qualidade.

3\. Produtos poderão ser transferidos entre depósitos.

4\. O estoque será atualizado por compras, vendas, perdas e transferências.

5\. O custo será calculado de forma consistente.

6\. O sistema deverá suportar inventários em diferentes estabelecimentos.



O método de custeio deverá ser configurável, começando com custo médio ponderado.



A baixa de mercadorias deverá priorizar lotes com vencimento mais próximo, respeitando as condições de qualidade.



\# 11. SISTEMA DE CLIENTES



\## 11.1 Perfil individual



Cada cliente poderá possuir:

\- Renda.

\- Orçamento.

\- Preferências.

\- Produtos favoritos.

\- Sensibilidade a preços.

\- Exigência de qualidade.

\- Frequência de compra.

\- Fidelidade.

\- Satisfação.

\- Localização.



\## 11.2 Comportamento



O cliente poderá:

1\. Escolher uma feira.

2\. Avaliar os estabelecimentos disponíveis.

3\. Comparar produtos e preços.

4\. Comprar ou desistir.

5\. Avaliar sua experiência.

6\. Retornar em outros dias.



\## 11.3 Otimização



Clientes próximos do jogador serão simulados individualmente.



Clientes distantes serão representados por grupos estatísticos.



O nível de detalhamento deverá ser independente da importância econômica do estabelecimento.



\# 12. SISTEMA DE VENDAS



Toda venda deverá produzir registros consistentes.



Fluxo:



```text

Solicitação de compra

&#x20;       ↓

Verificação de estoque

&#x20;       ↓

Definição do preço

&#x20;       ↓

Avaliação do cliente

&#x20;       ↓

Confirmação da venda

&#x20;       ↓

Baixa de estoque

&#x20;       ↓

Registro financeiro

&#x20;       ↓

Atualização de indicadores

```



Uma venda não poderá ser concluída parcialmente sem regras explícitas para essa situação.



Deverão existir:

\- Vendas unitárias.

\- Vendas por peso.

\- Descontos.

\- Promoções.

\- Devoluções.

\- Cancelamentos.

\- Perdas.

\- Formas de pagamento.



\# 13. SISTEMA ECONÔMICO



\## 13.1 Oferta e demanda



A economia utilizará fatores como:



\- Quantidade disponível.

\- Demanda regional.

\- Preço.

\- Qualidade.

\- Sazonalidade.

\- Renda.

\- Concorrência.

\- Custos logísticos.

\- Condições climáticas.



A demanda não deverá ser um valor fixo.



Ela deverá variar de acordo com as condições do mercado.



\## 13.2 Formação de preços



O preço de mercado poderá ser influenciado por:



\- Custo de aquisição.

\- Margem desejada.

\- Concorrência.

\- Elasticidade.

\- Qualidade.

\- Disponibilidade.

\- Reputação.



O jogador terá liberdade para estabelecer preços, mas decisões economicamente ruins deverão produzir consequências.



\## 13.3 Mercado independente



Cada região terá indicadores econômicos próprios.



Empresas independentes poderão:

\- Comprar.

\- Vender.

\- Contratar.

\- Demitir.

\- Investir.

\- Contrair dívidas.

\- Expandir.

\- Encerrar atividades.



A economia deverá continuar funcionando mesmo sem intervenção do jogador.



\# 14. SISTEMA FINANCEIRO E CONTÁBIL



O sistema financeiro deverá utilizar registros de partidas dobradas.



\## 14.1 Entidades



\- Account.

\- JournalEntry.

\- JournalLine.

\- CashAccount.

\- Receivable.

\- Payable.

\- Loan.

\- FinancialStatement.



\## 14.2 Indicadores



\- Faturamento.

\- Receita líquida.

\- CMV.

\- Lucro bruto.

\- Despesas operacionais.

\- Resultado operacional.

\- EBITDA simplificado.

\- Margem.

\- Ponto de equilíbrio.

\- Capital de giro.

\- Liquidez.

\- Endividamento.

\- ROI.

\- ROE.



\## 14.3 Regra de integridade



Toda movimentação deverá possuir contrapartida contábil.



O saldo de débitos e créditos deverá ser igual em cada lançamento.



Os relatórios deverão ser derivados dos registros financeiros, evitando manter valores duplicados e inconsistentes.



\# 15. SISTEMA DE FORNECEDORES



Tipos:

\- Produtores rurais.

\- Cooperativas.

\- Centrais atacadistas.

\- Distribuidores.

\- Indústrias.

\- Importadores.



Operações:

\- Compra à vista.

\- Compra a prazo.

\- Negociação por volume.

\- Contratos recorrentes.

\- Exclusividade.

\- Negociação de qualidade.

\- Frete.

\- Prazo de entrega.



Fornecedores também deverão possuir capacidade de produção, disponibilidade, reputação e condições comerciais.



\# 16. SISTEMA DE FUNCIONÁRIOS



Cada funcionário poderá possuir:

\- Identificador.

\- Nome.

\- Idade.

\- Experiência.

\- Especialidade.

\- Produtividade.

\- Velocidade.

\- Atendimento.

\- Confiabilidade.

\- Salário.

\- Jornada.

\- Fadiga.

\- Satisfação.



Operações:

\- Contratação.

\- Demissão.

\- Treinamento.

\- Promoção.

\- Escalas.

\- Afastamentos.

\- Rotatividade.



\# 17. SISTEMA DE LOGÍSTICA



\## 17.1 Veículos



Categorias:

\- Motocicletas.

\- Utilitários.

\- Vans.

\- Caminhões leves.

\- Caminhões pesados.

\- Veículos refrigerados.



Atributos:

\- Capacidade.

\- Consumo.

\- Velocidade.

\- Custo de manutenção.

\- Autonomia.

\- Condição.

\- Necessidade de refrigeração.



\## 17.2 Operações



\- Coleta.

\- Transporte.

\- Entrega.

\- Transferência de estoque.

\- Distribuição.

\- Armazenamento.

\- Roteirização.



A logística deverá considerar distância, tempo, combustível, capacidade, conservação e custos.



\# 18. SISTEMA EMPRESARIAL E CORPORATIVO



\## 18.1 Empresas



Cada empresa terá:

\- Identificador.

\- Nome.

\- Proprietário.

\- Setor.

\- Patrimônio.

\- Caixa.

\- Dívidas.

\- Funcionários.

\- Estabelecimentos.

\- Fornecedores.

\- Clientes.

\- Reputação.

\- Participação de mercado.



\## 18.2 Grupos empresariais



Um grupo poderá controlar diversas subsidiárias.



Exemplo:



```text

Grupo Empresarial

│

├── Empresa de Varejo

│    ├── Barraca A

│    ├── Barraca B

│    └── Barraca C

│

├── Empresa de Distribuição

│    ├── Centro de Distribuição

│    └── Frota

│

├── Empresa Agrícola

│    ├── Fazenda A

│    └── Fazenda B

│

└── Empresa Imobiliária

&#x20;    ├── Galpões

&#x20;    └── Imóveis Comerciais

```



As subsidiárias poderão possuir contabilidade própria e consolidação financeira no grupo.



\## 18.3 Gestão



Departamentos:

\- Comercial.

\- Compras.

\- Logística.

\- Financeiro.

\- Recursos Humanos.

\- Marketing.

\- Operações.



Gestores poderão receber autonomia para executar políticas determinadas pelo jogador.



\# 19. INTELIGÊNCIA ARTIFICIAL EMPRESARIAL



A primeira versão utilizará IA baseada em regras, objetivos, avaliação de ações e planejamento periódico.



Cada empresa controlada pela IA deverá possuir:



\- Objetivos.

\- Orçamento.

\- Estratégia.

\- Capacidade operacional.

\- Estoque.

\- Funcionários.

\- Fornecedores.

\- Indicadores.

\- Histórico de decisões.



\## 19.1 Processo decisório



1\. Analisar situação atual.

2\. Identificar problemas.

3\. Gerar ações possíveis.

4\. Avaliar custos e benefícios.

5\. Verificar restrições.

6\. Executar a melhor ação viável.

7\. Registrar resultados.



A IA deverá tomar decisões economicamente justificáveis, sem acesso privilegiado às informações privadas do jogador.



\## 19.2 Grupo Vértice



O Grupo Vértice será uma empresa independente controlada pela IA.



Terá:

\- Presidente.

\- Diretoria.

\- Subsidiárias.

\- Patrimônio.

\- Contratos.

\- Concorrentes.

\- Estratégia de expansão.



Augusto Valença será o personagem narrativo associado ao grupo.



O comportamento empresarial deverá existir independentemente dos eventos narrativos.



\# 20. SISTEMA DE PARTICIPAÇÃO DE MERCADO



O sistema de Market Share será central para a campanha.



Fórmula:



Market Share = Vendas do grupo nas feiras / Vendas totais nas feiras × 100



O cálculo deverá considerar:

\- Vendas de todas as unidades.

\- Vendas de subsidiárias.

\- Vendas de concorrentes.

\- Vendas de comerciantes independentes.

\- Vendas por município e região.

\- Período de apuração.



A condição principal de vitória será superar 50% das vendas nacionais das feiras livres, manter presença comercial em todas as regiões brasileiras e sustentar essa posição por 90 dias simulados.



A apuração deverá evitar dupla contagem entre subsidiárias e empresas controladas.



\# 21. EVENTOS ECONÔMICOS



Eventos possíveis:

\- Quebra de safra.

\- Chuvas intensas.

\- Enchentes.

\- Secas.

\- Greves.

\- Inflação.

\- Crises de abastecimento.

\- Mudanças tributárias.

\- Fiscalizações.

\- Expansão urbana.

\- Entrada de concorrentes.

\- Falência de fornecedores.



Os eventos poderão afetar regiões específicas e gerar efeitos em cadeia.



\# 22. PERSISTÊNCIA E BANCO DE DADOS



\## 22.1 Estratégia



SQLite será utilizado para os registros persistentes da campanha.



JSON será utilizado para configurações, intercâmbio e dados de conteúdo.



Godot Resources serão utilizados para definições de objetos e recursos estáticos.



\## 22.2 Tabelas principais



```text

campaigns

worlds

regions

states

municipalities

districts

markets

businesses

companies

company\_groups

subsidiaries

persons

customers

employees

suppliers

products

inventory\_lots

transactions

journal\_entries

journal\_lines

contracts

vehicles

properties

events

managers

simulation\_snapshots

```



\## 22.3 Requisitos de persistência



\- Salvamento manual.

\- Salvamento automático.

\- Backup.

\- Identificação de versão.

\- Migração de banco.

\- Integridade referencial.

\- Recuperação de falhas.

\- Verificação de dados.

\- Histórico de operações importantes.



As transações financeiras e de estoque deverão utilizar transações atômicas no banco de dados.



O jogo não deverá salvar apenas a posição do jogador: deverá salvar o estado econômico da campanha.



\# 23. DESEMPENHO E ESCALABILIDADE



\## 23.1 Níveis de simulação



\*\*Nível 1: Detalhado\*\*



Para o ambiente próximo do jogador:

\- Personagens individuais.

\- Animações.

\- Colisões.

\- Compras.

\- Vendas.

\- Interações físicas.



\*\*Nível 2: Simplificado\*\*



Para regiões carregadas:

\- Clientes agregados ou parcialmente individuais.

\- Empresas com decisões periódicas.

\- Atualizações comerciais reduzidas.



\*\*Nível 3: Agregado\*\*



Para regiões distantes:

\- Oferta e demanda agregadas.

\- Indicadores empresariais.

\- Estoques resumidos.

\- Vendas estatísticas.

\- Atualizações em lotes.



\## 23.2 Regras de otimização



1\. Não utilizar processamento por quadro para todos os sistemas.

2\. Utilizar intervalos de atualização.

3\. Evitar cálculos repetidos.

4\. Separar dados visuais de dados econômicos.

5\. Utilizar carregamento por região.

6\. Limitar entidades físicas simultâneas.

7\. Agrupar operações de banco de dados.

8\. Monitorar tempo de processamento por módulo.



O objetivo é permitir campanhas extensas sem exigir que cada cliente e cada empresa sejam representados fisicamente ao mesmo tempo.



\# 24. INTERFACE E EXPERIÊNCIA



\## 24.1 Interface operacional



Elementos:

\- Dinheiro disponível.

\- Horário.

\- Indicador de interação.

\- Inventário.

\- Status do estabelecimento.

\- Informações rápidas.



\## 24.2 Interface administrativa



Painéis:

\- Visão geral.

\- Finanças.

\- Estoques.

\- Compras.

\- Vendas.

\- Funcionários.

\- Fornecedores.

\- Logística.

\- Empresas.

\- Concorrência.

\- Mercado.

\- Mapa nacional.



\## 24.3 Resolução



Resolução-base: 1920 × 1080.



A interface deverá utilizar layouts adaptáveis, escalonamento e âncoras, evitando posicionamentos rígidos que prejudiquem outras resoluções.



\# 25. SEGURANÇA E CONSISTÊNCIA DOS DADOS



Mesmo sendo um jogo offline, os sistemas deverão prevenir inconsistências.



Requisitos:

\- Identificadores únicos.

\- Validação de operações.

\- Controle de estoque negativo.

\- Validação financeira.

\- Transações atômicas.

\- Verificação de contratos.

\- Proteção contra duplicação de operações.

\- Logs de erros.

\- Recuperação de salvamentos inválidos.



\# 26. TESTES



\## 26.1 Testes unitários



Validar:

\- Cálculo de preços.

\- Cálculo de lucro.

\- Atualização de estoque.

\- Validade de produtos.

\- Formação de demanda.

\- Cálculo de participação de mercado.

\- Lançamentos contábeis.



\## 26.2 Testes de integração



Validar:

\- Compra e entrada de estoque.

\- Venda e baixa de estoque.

\- Venda e registro financeiro.

\- Contratação e pagamento.

\- Transporte e transferência.

\- Aquisição de empresa e consolidação.



\## 26.3 Testes de simulação



Validar:

\- Funcionamento de um dia comercial.

\- Funcionamento de uma semana.

\- Evolução de empresas independentes.

\- Falência.

\- Expansão regional.

\- Competição entre empresas.

\- Crescimento do Grupo Vértice.



\## 26.4 Testes de desempenho



Simular aumento progressivo de:

\- Feiras.

\- Barracas.

\- Produtos.

\- Empresas.

\- Clientes.

\- Transações.

\- Regiões.



O desempenho deverá ser medido em cenários controlados, com metas definidas após a construção da primeira versão funcional.



\# 27. ESCOPO TÉCNICO DO PROTÓTIPO 0.1



O primeiro protótipo deverá comprovar a arquitetura central.



\## 27.1 Conteúdo



\- Uma cidade fictícia brasileira.

\- Uma feira.

\- Uma barraca.

\- Um personagem controlável.

\- Um fornecedor visitável.

\- Três fornecedores cadastrados.

\- Vinte produtos.

\- Dez perfis de clientes.

\- Cinco funcionários possíveis.

\- Um sistema de estoque.

\- Um sistema de vendas.

\- Um sistema financeiro inicial.

\- Relógio híbrido.

\- Salvamento e carregamento.



\## 27.2 Funcionalidades obrigatórias



1\. Iniciar campanha.

2\. Controlar personagem.

3\. Interagir com objetos.

4\. Visitar fornecedor.

5\. Comprar mercadorias.

6\. Transportar mercadorias.

7\. Organizar estoque.

8\. Definir preços.

9\. Atender clientes.

10\. Registrar vendas.

11\. Consultar resultados financeiros.

12\. Encerrar o dia.

13\. Salvar e carregar campanha.



\## 27.3 Critérios de aprovação



O protótipo será considerado funcional quando:



\- O jogador conseguir operar uma barraca.

\- As compras reduzirem corretamente o dinheiro disponível.

\- As compras aumentarem o estoque.

\- As vendas reduzirem o estoque.

\- As vendas gerarem receitas.

\- Os custos e lucros forem calculados corretamente.

\- Os produtos vencerem conforme suas regras.

\- Os clientes apresentarem comportamento comercial.

\- O fechamento diário consolidar os resultados.

\- O salvamento preservar os dados da campanha.



\# 28. ROADMAP DE IMPLEMENTAÇÃO



\## Fase 1: Fundação



\- Criar projeto Godot.

\- Configurar pastas.

\- Implementar arquitetura central.

\- Criar sistema de tempo.

\- Criar personagem.

\- Criar câmera.

\- Criar mapa inicial.

\- Implementar interações.

\- Implementar persistência inicial.



\## Fase 2: Operação comercial



\- Produtos.

\- Fornecedores.

\- Compras.

\- Estoques.

\- Clientes.

\- Vendas.

\- Financeiro.



\## Fase 3: Simulação humana



\- Funcionários.

\- Perfis de clientes.

\- Atendimento.

\- Satisfação.

\- Produtividade.

\- Rotinas.



\## Fase 4: Economia e concorrência



\- Oferta e demanda.

\- Precificação.

\- Concorrentes.

\- Empresas independentes.

\- Participação de mercado.



\## Fase 5: Expansão empresarial



\- Novas barracas.

\- Imóveis.

\- Depósitos.

\- Frota.

\- Centros de distribuição.

\- Gestão corporativa.



\## Fase 6: Brasil



\- Estados.

\- Municípios.

\- Regiões.

\- Feiras.

\- Produção agrícola.

\- Eventos regionais.

\- Economia nacional.



\## Fase 7: Inteligência artificial avançada



\- Empresas concorrentes autônomas.

\- Gestores.

\- Estratégias empresariais.

\- Grupo Vértice.

\- Eventos narrativos emergentes.



\## Fase 8: Polimento



\- Interface.

\- Animações.

\- Áudio.

\- Balanceamento.

\- Otimização.

\- Testes de campanha longa.



\# 29. REGRAS DE DESENVOLVIMENTO COM CODEX



O desenvolvimento deverá ocorrer em tarefas pequenas, integradas e testáveis.



O Codex não deverá implementar todos os módulos de uma vez.



Cada tarefa deverá conter:



1\. Objetivo.

2\. Arquivos envolvidos.

3\. Responsabilidade do módulo.

4\. Dependências.

5\. Critérios de aceite.

6\. Testes necessários.

7\. Restrições arquiteturais.



Antes de criar novos sistemas, deverá analisar a estrutura existente e reutilizar componentes compatíveis.



Não deverá substituir arquivos completos sem necessidade.



Não deverá criar funcionalidades fictícias apenas para aparentar que um sistema está funcionando.



Toda funcionalidade deverá ser integrada ao projeto e validada no Godot.



\# 30. PRINCÍPIOS INEGOCIÁVEIS



\- A economia funciona independentemente do jogador.

\- Empresas concorrentes são autônomas.

\- O estoque corresponde às movimentações reais.

\- Toda operação financeira é rastreável.

\- O mercado responde às decisões empresariais.

\- O mundo físico e o mundo econômico compartilham dados.

\- A expansão exige capacidade operacional e administrativa.

\- O sistema de participação de mercado utiliza vendas efetivas.

\- A simulação deve permitir campanhas longas.

\- Os módulos devem ser expansíveis.

\- O protótipo deve utilizar a mesma arquitetura fundamental do jogo completo.



\---



\*\*FIM DO TECHNICAL DESIGN DOCUMENT – VERSÃO 1.0\*\*



Próximo marco: implementação da fundação técnica e validação do primeiro ciclo comercial jogável.

