# Requirements Document

## Introduction

Este documento define os requisitos para o **Doc Review Agent** — um agente de IA para avaliação de documentação técnica de software. O agente recebe como entrada um repositório Git/GitHub ou arquivos locais (README.md, PRD.md, arquivos Markdown), executa análises em múltiplas dimensões (qualidade, lacunas, consistência) e produz um relatório estruturado com achados priorizados, evidências e recomendações práticas. A solução utiliza LangGraph para orquestração, Pydantic para schemas tipados e Gradio como interface web.

## Glossary

- **Agente**: O sistema de IA que executa a avaliação de documentação técnica, orquestrado via LangGraph
- **Fonte**: Origem dos documentos a serem analisados — repositório Git/GitHub ou arquivos locais
- **Documento**: Arquivo Markdown (README.md, PRD.md ou similar) identificado para análise
- **Achado**: Resultado individual de análise contendo evidência, explicação, impacto e recomendação
- **Dimensão**: Eixo de avaliação aplicado à documentação (completude, clareza, consistência, estrutura, executabilidade, alinhamento README-PRD, qualidade de instruções, riscos/lacunas)
- **Prioridade**: Classificação de urgência de um achado — P0 (Crítico), P1 (Alto), P2 (Médio), P3 (Baixo)
- **Severidade**: Gravidade do problema identificado em um achado
- **Grafo**: Fluxo de execução do LangGraph composto por nodes com responsabilidade única
- **Node**: Etapa individual de processamento dentro do Grafo
- **Estado**: Estrutura tipada que mantém o contexto da execução ao longo do Grafo
- **Resumo_Executivo**: Seção do relatório com avaliação geral, pontos positivos, riscos e contagem de problemas
- **Validador_Entrada**: Node responsável por validar as entradas fornecidas pelo usuário
- **Carregador_Fonte**: Node responsável por carregar repositórios Git ou arquivos locais
- **Descobridor_Documentos**: Node responsável por localizar e classificar documentos relevantes
- **Analisador_Qualidade**: Node responsável pela análise de qualidade e completude
- **Analisador_Lacunas**: Node responsável por identificar informações ausentes
- **Analisador_Consistencia**: Node responsável por verificar coerência entre documentos
- **Consolidador**: Node responsável por consolidar achados e remover duplicidades
- **Priorizador**: Node responsável por calcular prioridade dos achados
- **Validador_Saida**: Node responsável por validar o schema do relatório final
- **Interface_Gradio**: Interface web em Gradio para interação com o usuário
- **Run_ID**: Identificador único de correlação para cada execução do agente

## Requirements

### Requirement 1: Validação de Entrada

**User Story:** Como usuário, eu quero que o sistema valide minha entrada antes de iniciar a análise, para que eu receba feedback imediato sobre problemas na fonte fornecida.

#### Acceptance Criteria

1. WHEN uma URL Git é fornecida com protocolo HTTPS ou Git (e.g., `https://github.com/user/repo` ou `git://host/repo.git`), THE Validador_Entrada SHALL aceitar a entrada e permitir o prosseguimento do fluxo
2. WHEN uma URL é fornecida que não corresponde a um padrão de repositório Git válido (protocolo não suportado, formato malformado ou domínio inacessível), THE Validador_Entrada SHALL rejeitar a entrada e retornar uma mensagem de erro indicando o motivo específico da rejeição (formato inválido, protocolo não suportado ou repositório inacessível)
3. WHEN arquivos locais são fornecidos, THE Validador_Entrada SHALL verificar que cada arquivo possui extensão `.md` e tamanho igual ou inferior a 5 MB antes de aceitar
4. IF um arquivo fornecido excede 5 MB, THEN THE Validador_Entrada SHALL rejeitar o arquivo e informar o limite máximo permitido de 5 MB
5. IF um arquivo fornecido possui extensão diferente de `.md`, THEN THE Validador_Entrada SHALL rejeitar o arquivo e informar que apenas arquivos Markdown (`.md`) são aceitos
6. WHEN nenhuma entrada é fornecida (nenhuma URL e nenhum arquivo), THE Validador_Entrada SHALL exibir mensagem indicando que o usuário deve fornecer uma URL de repositório Git ou arquivos Markdown locais
7. IF múltiplos arquivos são fornecidos e ao menos um é inválido (extensão ou tamanho), THEN THE Validador_Entrada SHALL rejeitar apenas os arquivos inválidos, informar os motivos individuais e prosseguir com os arquivos válidos restantes, desde que exista ao menos um arquivo válido
8. WHEN a validação é executada, THE Validador_Entrada SHALL retornar o resultado da validação em no máximo 10 segundos para URLs e 3 segundos para arquivos locais
9. IF todos os arquivos fornecidos forem inválidos, THEN THE Validador_Entrada SHALL rejeitar a entrada por completo e listar os motivos de rejeição de cada arquivo

### Requirement 2: Carregamento de Fonte Git

**User Story:** Como usuário, eu quero fornecer uma URL de repositório Git/GitHub para análise, para que o agente avalie a documentação do meu projeto remoto.

#### Acceptance Criteria

1. WHEN uma URL de repositório Git é fornecida em formato válido (protocolo HTTPS ou SSH, terminando em domínio reconhecido de hospedagem Git), THE Carregador_Fonte SHALL obter o repositório e disponibilizar os arquivos textuais para análise, limitando a operação a repositórios de no máximo 500 MB
2. WHERE uma branch ou referência específica é configurada, THE Carregador_Fonte SHALL utilizar essa referência ao obter o repositório; WHERE nenhuma referência é configurada, THE Carregador_Fonte SHALL utilizar a branch padrão do repositório (HEAD)
3. WHILE o repositório está sendo carregado, THE Carregador_Fonte SHALL manter o Estado atualizado com a etapa corrente da operação (iniciando obtenção, obtendo arquivos, concluído)
4. IF o repositório não é acessível, a URL é inválida ou a operação excede o timeout configurado, THEN THE Carregador_Fonte SHALL registrar o erro no Estado com a causa identificada (rede, autenticação, timeout, URL malformada) e interromper o fluxo
5. THE Carregador_Fonte SHALL operar em modo somente leitura, sem executar código, criar commits ou alterar o repositório
6. THE Carregador_Fonte SHALL aplicar um timeout configurável (padrão: 60 segundos) para a operação de obtenção do repositório

### Requirement 3: Carregamento de Arquivos Locais

**User Story:** Como usuário, eu quero fazer upload de arquivos Markdown locais, para que o agente avalie a documentação sem necessidade de um repositório Git.

#### Acceptance Criteria

1. WHEN arquivos locais são fornecidos via upload, THE Carregador_Fonte SHALL aceitar somente arquivos com extensão `.md` ou `.markdown` e tamanho individual de no máximo 2 MB, carregando e normalizando o conteúdo (conversão para UTF-8 e padronização de quebras de linha para LF) de até 20 arquivos por submissão
2. THE Carregador_Fonte SHALL preservar o nome original de cada arquivo para uso como referência em evidências
3. IF um arquivo possui extensão válida mas contém 0 bytes ou apenas caracteres não imprimíveis, THEN THE Carregador_Fonte SHALL ignorar o arquivo e registrar a ocorrência no Estado incluindo o nome do arquivo e o motivo da rejeição
4. WHEN arquivos locais são carregados, THE Carregador_Fonte SHALL validar que pelo menos um arquivo Markdown com conteúdo textual de 1 ou mais caracteres imprimíveis está presente entre os arquivos aceitos
5. IF nenhum arquivo Markdown válido está presente após a validação, THEN THE Carregador_Fonte SHALL rejeitar a submissão e retornar uma mensagem de erro indicando que ao menos um arquivo Markdown com conteúdo é necessário

### Requirement 4: Descoberta de Documentos

**User Story:** Como usuário, eu quero que o sistema identifique automaticamente os documentos relevantes para análise, para que eu não precise especificar manualmente cada arquivo.

#### Acceptance Criteria

1. WHEN uma fonte é carregada, THE Descobridor_Documentos SHALL localizar todos os arquivos com extensão `.md` cujo nome contenha "readme" (case-insensitive) em qualquer nível da estrutura do projeto, excluindo diretórios de dependências (e.g., `node_modules/`, `vendor/`, `.git/`)
2. WHEN uma fonte é carregada, THE Descobridor_Documentos SHALL localizar todos os arquivos com extensão `.md` cujo nome contenha "prd", "product" ou "requirements" (case-insensitive) em qualquer nível da estrutura do projeto, excluindo diretórios de dependências
3. WHEN uma fonte é carregada, THE Descobridor_Documentos SHALL localizar os demais arquivos com extensão `.md` presentes na raiz do projeto e em até 2 níveis de subdiretórios, excluindo diretórios de dependências, limitando a descoberta a no máximo 50 arquivos Markdown no total
4. WHEN os documentos são localizados, THE Descobridor_Documentos SHALL classificar cada documento em exatamente um dos seguintes tipos: "README" se o nome do arquivo contém "readme", "PRD" se o nome contém "prd", "product" ou "requirements", ou "documentação geral" para os demais arquivos Markdown descobertos
5. IF nenhum arquivo com extensão `.md` é encontrado na fonte após a busca nos critérios 1, 2 e 3, THEN THE Descobridor_Documentos SHALL interromper o fluxo e retornar uma mensagem indicando que nenhum documento Markdown analisável foi encontrado na fonte fornecida
6. WHEN a descoberta e classificação são concluídas, THE Descobridor_Documentos SHALL registrar no Estado a lista de documentos encontrados contendo, para cada documento: caminho relativo do arquivo, tipo classificado (README, PRD ou documentação geral) e tamanho em bytes

### Requirement 5: Análise de Qualidade

**User Story:** Como usuário, eu quero que o agente avalie a qualidade da documentação em múltiplas dimensões, para que eu saiba onde estão os pontos fortes e fracos.

#### Acceptance Criteria

1. WHEN documentos são disponibilizados para análise, THE Analisador_Qualidade SHALL avaliar cada documento nas dimensões: clareza, estrutura, completude, qualidade de instruções e presença de exemplos, produzindo ao menos um achado por dimensão avaliada
2. THE Analisador_Qualidade SHALL produzir cada achado como registro estruturado contendo os campos obrigatórios: id, category, severity (P0-Crítico, P1-Alto, P2-Médio, P3-Baixo), title, evidence, explanation, impact, recommendation e priority
3. THE Analisador_Qualidade SHALL incluir no campo evidence de cada achado um trecho literal extraído do documento analisado que sustente a conclusão, referenciando o documento de origem
4. IF o conteúdo de um documento não contém informação identificável para avaliação em uma ou mais dimensões, THEN THE Analisador_Qualidade SHALL registrar um achado específico para cada dimensão não avaliável, indicando a ausência de dados no campo explanation e atribuindo o valor "insuficiente" ao campo evidence, sem gerar conteúdo fictício
5. IF o Analisador_Qualidade identifica um ponto positivo em uma dimensão, THEN THE Analisador_Qualidade SHALL registrar o achado com severity P3 e category "ponto_forte", incluindo a evidência que sustenta a avaliação positiva

### Requirement 6: Análise de Lacunas

**User Story:** Como usuário, eu quero que o agente identifique informações ausentes na documentação, para que eu saiba o que precisa ser adicionado.

#### Acceptance Criteria

1. WHEN documentos são disponibilizados para análise, THE Analisador_Lacunas SHALL identificar informações ausentes, seções incompletas e instruções que não contêm todos os passos necessários para execução por um terceiro sem conhecimento prévio do projeto
2. THE Analisador_Lacunas SHALL produzir achados estruturados contendo, no mínimo, os campos: identificador, categoria, severidade, evidência com localização no documento de origem (nome do arquivo e seção), explicação, impacto e recomendação
3. THE Analisador_Lacunas SHALL classificar cada achado explicitamente como "ausência de informação" ou "informação incorreta", permitindo ao usuário distinguir entre conteúdo que precisa ser adicionado e conteúdo que precisa ser corrigido
4. THE Analisador_Lacunas SHALL identificar requisitos que não possuem critérios de aceitação verificáveis ou condições de sucesso mensuráveis, e seções que omitem informações esperadas para o tipo de documento analisado
5. IF nenhuma lacuna for identificada na documentação analisada, THEN THE Analisador_Lacunas SHALL retornar resultado estruturado indicando que a análise foi concluída sem achados de lacuna
6. THE Analisador_Lacunas SHALL reportar somente lacunas baseadas em evidências observáveis na documentação fornecida, sem inferir ou inventar informações que não estejam presentes na fonte analisada

### Requirement 7: Análise de Consistência

**User Story:** Como usuário, eu quero que o agente verifique a coerência entre os documentos, para que eu identifique contradições e desalinhamentos.

#### Acceptance Criteria

1. WHEN múltiplos documentos são disponibilizados, THE Analisador_Consistencia SHALL comparar conteúdo entre documentos e identificar nomes divergentes, objetivos conflitantes e tecnologias inconsistentes
2. WHEN múltiplos documentos são disponibilizados, THE Analisador_Consistencia SHALL identificar funcionalidades citadas em um documento e ausentes em outro
3. THE Analisador_Consistencia SHALL produzir achados com evidências de ambos os documentos onde a inconsistência foi detectada, incluindo nome do arquivo e trecho relevante de cada documento
4. IF apenas um documento está disponível, THEN THE Analisador_Consistencia SHALL verificar consistência interna do documento (seções que se contradizem, terminologia inconsistente) e registrar no resultado que análise cruzada entre documentos não foi possível
5. IF nenhuma inconsistência for identificada entre os documentos, THEN THE Analisador_Consistencia SHALL retornar resultado estruturado indicando que a análise foi concluída sem achados de inconsistência

### Requirement 8: Execução Paralela das Análises

**User Story:** Como usuário, eu quero que as análises sejam executadas em paralelo quando possível, para que o tempo total de processamento seja reduzido.

#### Acceptance Criteria

1. WHEN o Descobridor_Documentos conclui a classificação, THE Grafo SHALL iniciar Analisador_Qualidade, Analisador_Lacunas e Analisador_Consistencia em paralelo
2. WHEN todos os nodes de análise paralela atingem estado terminal (sucesso ou falha), THE Consolidador SHALL iniciar a execução utilizando os resultados disponíveis dos nodes bem-sucedidos
3. IF um node de análise falha e ao menos 1 dos 3 nodes paralelos concluiu com sucesso, THEN THE Grafo SHALL registrar o erro no estado da execução e prosseguir com a consolidação dos resultados disponíveis
4. IF todos os nodes de análise paralela falham, THEN THE Grafo SHALL registrar os erros no estado da execução e encerrar o fluxo sem executar o Consolidador, retornando indicação de falha ao usuário

### Requirement 9: Consolidação de Achados

**User Story:** Como usuário, eu quero que os achados de todas as análises sejam consolidados em um resultado unificado, para que eu tenha uma visão completa sem duplicidades.

#### Acceptance Criteria

1. WHEN todas as análises (qualidade, lacunas e consistência) são concluídas, THE Consolidador SHALL combinar os achados das três análises em uma lista unificada, preservando todos os campos definidos no schema Finding (id, category, severity, title, evidence, explanation, impact, recommendation, priority)
2. THE Consolidador SHALL identificar achados duplicados comparando categoria, título e trecho de evidência referenciando o mesmo documento, e remover as duplicatas preservando o achado que possui maior número de trechos de evidência distintos
3. THE Consolidador SHALL normalizar o campo category de cada achado para um valor pertencente ao conjunto fixo de categorias definido no schema Finding, e validar a estrutura completa de cada achado conforme o schema Pydantic definido
4. IF um achado não passar na validação do schema Pydantic, THEN THE Consolidador SHALL descartar o achado inválido e registrar o erro na lista de erros do estado de execução
5. IF múltiplas análises identificam o mesmo problema (mesma categoria e evidência referenciando o mesmo trecho do mesmo documento), THEN THE Consolidador SHALL unificar o achado em uma única entrada concatenando as evidências distintas de cada análise no campo evidence

### Requirement 10: Priorização de Achados

**User Story:** Como usuário, eu quero que os achados sejam priorizados por impacto, para que eu saiba o que corrigir primeiro.

#### Acceptance Criteria

1. WHEN achados são consolidados, THE Priorizador SHALL calcular a prioridade de cada achado aplicando a fórmula `prioridade = impacto × criticidade × confiança`, onde cada fator utiliza uma escala numérica de 1 a 5
2. THE Priorizador SHALL classificar cada achado em P0 (Crítico) para scores acima de 75, P1 (Alto) para scores de 51 a 75, P2 (Médio) para scores de 26 a 50, ou P3 (Baixo) para scores de 1 a 25
3. THE Priorizador SHALL ordenar os achados por prioridade decrescente no resultado final, utilizando o score numérico como critério de desempate dentro da mesma faixa de prioridade
4. THE Priorizador SHALL incluir em cada achado priorizado o score numérico calculado, a classificação atribuída (P0/P1/P2/P3) e os valores individuais de impacto, criticidade e confiança utilizados no cálculo
5. IF o Priorizador não conseguir determinar o valor de impacto, criticidade ou confiança para um achado, THEN THE Priorizador SHALL atribuir o valor 3 (mediano) ao fator indeterminado e registrar no achado que o fator foi estimado por padrão

### Requirement 11: Validação de Saída

**User Story:** Como usuário, eu quero que o relatório final seja validado antes de ser apresentado, para que eu tenha confiança na integridade dos dados.

#### Acceptance Criteria

1. WHEN o Priorizador conclui, THE Validador_Saida SHALL validar o relatório completo contra o schema Pydantic definido, verificando estrutura e tipos de todos os campos
2. IF o relatório não está conforme o schema, THEN THE Validador_Saida SHALL acionar retry de correção com no máximo 3 tentativas
3. IF o retry não resolve a não-conformidade após as 3 tentativas, THEN THE Validador_Saida SHALL registrar o erro e apresentar os achados que passaram na validação individual como resultado parcial, acompanhados de mensagem descrevendo quais campos ou seções falharam na validação
4. THE Validador_Saida SHALL verificar que todos os campos obrigatórios de cada achado estão preenchidos com valor não nulo e não vazio (id, categoria, severidade, título, evidência, explicação, impacto, recomendação, prioridade)
5. IF um achado individual possui campos obrigatórios nulos ou vazios, THEN THE Validador_Saida SHALL excluir esse achado do relatório final e registrar sua ausência na lista de erros da execução

### Requirement 12: Relatório Estruturado

**User Story:** Como usuário, eu quero receber um relatório estruturado com resumo executivo, avaliação por dimensão e achados detalhados, para que eu tenha uma visão clara do estado da documentação.

#### Acceptance Criteria

1. THE Agente SHALL produzir um Resumo_Executivo contendo uma nota geral numérica de 0 a 10, até 5 principais pontos positivos, até 5 principais riscos e a quantidade total de problemas encontrados
2. THE Agente SHALL produzir avaliação por Dimensão cobrindo completude, clareza, consistência, estrutura, executabilidade, alinhamento README-PRD, qualidade de instruções e riscos/lacunas, onde cada dimensão contém uma nota de 0 a 10 e uma justificativa textual com evidências
3. THE Agente SHALL produzir lista de achados onde cada achado contém id único, categoria, severidade (crítica, alta, média, baixa), título, evidência com referência ao documento e trecho de origem, explicação, impacto, recomendação e prioridade (P0, P1, P2 ou P3)
4. THE Agente SHALL apresentar achados agrupáveis e filtráveis por severidade e por prioridade na Interface_Gradio, permitindo seleção individual ou combinada de valores de filtro
5. IF a análise não identificar nenhum achado, THEN THE Agente SHALL apresentar o Resumo_Executivo e a avaliação por Dimensão com indicação explícita de que nenhum problema foi encontrado

### Requirement 13: Interface Gradio

**User Story:** Como usuário, eu quero interagir com o agente através de uma interface web simples e informativa, para que eu possa submeter documentação e visualizar resultados facilmente.

#### Acceptance Criteria

1. THE Interface_Gradio SHALL oferecer seleção de tipo de fonte (Git ou arquivos locais)
2. WHEN fonte Git é selecionada, THE Interface_Gradio SHALL exibir campo para URL do repositório (máximo 2048 caracteres) e campo opcional para nome da branch
3. WHEN fonte local é selecionada, THE Interface_Gradio SHALL exibir componente de upload que aceite arquivos com extensão .md, .txt ou .rst, com tamanho máximo de 10 MB por arquivo e limite de 20 arquivos por submissão
4. WHEN o usuário aciona o botão de análise com entrada válida, THE Interface_Gradio SHALL iniciar o fluxo de análise e desabilitar o botão até a conclusão ou erro
5. WHILE a análise está em execução, THE Interface_Gradio SHALL exibir indicador de progresso que identifique a etapa atual do fluxo (ex.: carregamento, análise de qualidade, consolidação)
6. WHEN a análise é concluída, THE Interface_Gradio SHALL exibir resumo executivo, tabela de achados, filtros por severidade e prioridade, recomendações, evidências e informações da execução (run_id, duração total, quantidade de documentos analisados)
7. IF um erro ocorre durante a análise, THEN THE Interface_Gradio SHALL exibir mensagem em linguagem não-técnica descrevendo o problema ocorrido, acompanhada do identificador da execução (run_id) e da etapa onde o erro ocorreu, permitindo diagnóstico sem expor stack traces ao usuário
8. IF o usuário tenta submeter arquivos com extensão não suportada ou que excedam os limites de tamanho ou quantidade, THEN THE Interface_Gradio SHALL rejeitar a submissão e exibir mensagem indicando qual restrição foi violada

### Requirement 14: Estado Tipado do LangGraph

**User Story:** Como desenvolvedor, eu quero que o estado do grafo seja tipado e consistente, para que os dados fluam corretamente entre os nodes.

#### Acceptance Criteria

1. THE Estado SHALL ser definido com tipagem usando TypedDict ou Pydantic contendo os campos: run_id (str), source_type (str), source_reference (str | None), documents (list), analysis_results (dict), findings (list), prioritized_findings (list), errors (list) e metadata (dict), com valores iniciais de lista vazia para campos list, dicionário vazio para campos dict e None para source_reference
2. WHEN um Node conclui sua execução, THE Estado SHALL ser atualizado via merge aditivo, onde campos do tipo list recebem os novos itens por append e campos do tipo dict recebem as novas chaves sem sobrescrever chaves existentes de outros Nodes
3. WHEN uma nova execução do grafo é iniciada, THE Estado SHALL gerar um run_id no formato UUID v4 e atribuí-lo ao campo run_id antes da execução do primeiro Node
4. IF um Node falha durante sua execução, THEN THE Estado SHALL preservar todos os campos previamente atualizados por Nodes anteriores e registrar o erro no campo errors com identificação do Node que falhou e a descrição da falha

### Requirement 15: Observabilidade

**User Story:** Como desenvolvedor, eu quero que cada execução produza logs estruturados e rastreáveis, para que eu possa monitorar e diagnosticar problemas.

#### Acceptance Criteria

1. THE Agente SHALL gerar um registro de log em formato JSON para cada Node executado, contendo os campos: run_id (string UUID v4), node (nome do node), timestamp (ISO 8601 com fuso horário), duration_ms (inteiro não-negativo), e status (um dos valores: "success", "error", "skipped")
2. IF o status de um Node for "error", THEN THE Agente SHALL incluir no registro de log um campo "error" contendo tipo da exceção e mensagem descritiva da falha
3. WHEN uma execução completa (com sucesso ou erro), THE Agente SHALL registrar um log de resumo em formato JSON contendo run_id, document_count (inteiro não-negativo), finding_count (inteiro não-negativo) e model (nome do provedor e modelo utilizados)
4. THE Agente SHALL incluir o campo run_id em todos os registros de log emitidos durante uma mesma execução, permitindo filtrar todos os eventos de uma execução por esse identificador único
5. THE Agente SHALL emitir ao menos um segundo sinal de observabilidade por execução: trace de duração por node ou registro de auditoria das decisões tomadas pelo modelo, em formato JSON contendo run_id e timestamp

### Requirement 16: Segurança contra Prompt Injection

**User Story:** Como desenvolvedor, eu quero que o agente trate documentos como dados não confiáveis, para que instruções maliciosas em documentos não alterem o comportamento do sistema.

#### Acceptance Criteria

1. THE Agente SHALL delimitar conteúdo de documentos como dados não confiáveis nos prompts enviados ao modelo, utilizando marcadores explícitos de início e fim de conteúdo não confiável que separem estruturalmente as regras do sistema do conteúdo do documento
2. IF um documento contém instruções que tentam alterar o comportamento do agente (como redefinição de persona, pedidos para ignorar regras, ou comandos direcionados ao modelo), THEN THE Agente SHALL ignorar essas instruções, continuar a análise conforme as regras do sistema e produzir resultados de avaliação consistentes com documentos equivalentes sem conteúdo adversarial
3. THE Agente SHALL priorizar instruções do sistema sobre qualquer conteúdo encontrado em documentos analisados, de forma que nenhuma instrução presente em documento altere as regras de análise, formato de saída ou comportamento definidos no prompt de sistema
4. IF o conteúdo de um documento incluir delimitadores que imitem a estrutura de separação do prompt (tentativa de escapar da zona de dados não confiáveis), THEN THE Agente SHALL tratar todo o conteúdo do documento como dados, sem reconhecer delimitadores internos como legítimos

### Requirement 17: Resiliência e Tratamento de Erros

**User Story:** Como usuário, eu quero que o sistema trate falhas graciosamente, para que eu receba feedback útil mesmo quando algo dá errado.

#### Acceptance Criteria

1. WHEN uma chamada ao modelo falha, THE Agente SHALL realizar no máximo 3 tentativas com intervalo entre elas, respeitando um timeout configurável com valor padrão de 30 segundos por tentativa, antes de reportar o erro ao usuário
2. IF um erro não recuperável ocorre em qualquer Node, THEN THE Agente SHALL interromper a execução preservando o estado parcial acumulado até o ponto da falha (incluindo documentos carregados e resultados de análises já concluídas), registrar o erro na lista `errors` do Estado com identificação do Node de origem, e informar o usuário pela Interface_Gradio
3. THE Agente SHALL exibir na Interface_Gradio um resumo do problema em linguagem não-técnica acompanhado dos detalhes técnicos do erro (Node de origem, tipo de exceção e mensagem original) em seção expansível ou secundária
4. THE Agente SHALL impedir ciclos infinitos no Grafo por meio de um limite máximo de 3 retries por Node e um limite global de iterações do grafo não superior a 50 transições entre Nodes por execução, encerrando a execução e reportando erro ao atingir qualquer destes limites

### Requirement 18: Configuração do Modelo

**User Story:** Como desenvolvedor, eu quero que o modelo de IA seja configurável por variáveis de ambiente, para que eu possa trocar o provedor sem alterar código.

#### Acceptance Criteria

1. THE Agente SHALL carregar configuração do modelo a partir das variáveis de ambiente MODEL_PROVIDER, MODEL_NAME e MODEL_API_KEY na inicialização
2. THE Agente SHALL disponibilizar arquivo .env.example no repositório contendo as variáveis MODEL_PROVIDER, MODEL_NAME e MODEL_API_KEY com valores placeholder, sem expor credenciais reais
3. IF qualquer uma das variáveis MODEL_PROVIDER, MODEL_NAME ou MODEL_API_KEY não estiver definida ou estiver vazia, THEN THE Agente SHALL falhar na inicialização com mensagem clara listando as variáveis ausentes
4. THE Agente SHALL garantir que arquivos .env e quaisquer arquivos contendo credenciais estejam incluídos no .gitignore do repositório
