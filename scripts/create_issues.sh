#!/bin/bash
REPO="biel1993ph/docreview-agent"

echo "=== Criando issues para o Doc Review Agent ==="

# Issue 1.2
echo "Criando issue 1.2..."
gh issue create --repo "$REPO" \
  --title "1.2 - Criar estrutura de diretórios e arquivos __init__.py" \
  --label "setup" \
  --body '## Contexto

Criação da estrutura de diretórios conforme definido no design técnico do Doc Review Agent.

## Requisito Relacionado

- **Requisito 14**: Estado Tipado do LangGraph (critério 14.1)

## Objetivo

Criar toda a árvore de diretórios do projeto com arquivos __init__.py para que os módulos Python sejam importáveis.

## Critérios de Aceite

- [ ] Diretórios criados: app/, app/graph/, app/nodes/, app/tools/, app/models/, app/services/, app/ui/
- [ ] Diretórios criados: tests/, tests/unit/, tests/integration/, tests/property/, tests/e2e/
- [ ] Diretórios criados: docs/prompts/, docs/architecture/, docs/qa/
- [ ] __init__.py presente em cada pacote Python
- [ ] Imports básicos funcionam sem erro

## Observações Técnicas

- Seguir a estrutura definida em sterring/tech.md seção 18
- __init__.py podem estar vazios inicialmente'

# Issue 1.3
echo "Criando issue 1.3..."
gh issue create --repo "$REPO" \
  --title "1.3 - Criar .env.example, .gitignore e configuração de ambiente" \
  --label "setup,security" \
  --body '## Contexto

Configuração de ambiente e segurança para garantir que credenciais não sejam versionadas.

## Requisito Relacionado

- **Requisito 18**: Configuração do Modelo (critérios 18.2, 18.4)

## Objetivo

Criar arquivos de configuração de ambiente e proteção contra versionamento de segredos.

## Critérios de Aceite

- [ ] .env.example criado com MODEL_PROVIDER, MODEL_NAME, MODEL_API_KEY (valores placeholder)
- [ ] .gitignore inclui: .env, __pycache__/, .venv/, dist/, *.egg-info/, .pytest_cache/, .ruff_cache/
- [ ] Nenhuma credencial real presente no repositório
- [ ] .env não é rastreado pelo git

## Observações Técnicas

- Valores placeholder no .env.example
- Incluir comentários explicativos no .env.example'

# Issue 2.1
echo "Criando issue 2.1..."
gh issue create --repo "$REPO" \
  --title "2.1 - Implementar schemas base Pydantic (Finding, Document, Errors)" \
  --label "models" \
  --body '## Contexto

Schemas Pydantic fundamentais utilizados por todos os nodes do grafo.

## Requisito Relacionado

- **Requisito 5** (5.2): Schema de achado com campos obrigatórios
- **Requisito 10** (10.4): PrioritizedFinding com score e fatores
- **Requisito 4** (4.6): DiscoveredDocument com path, tipo e tamanho
- **Requisito 14** (14.4): ExecutionError

## Objetivo

Implementar os modelos de dados base em app/models/.

## Critérios de Aceite

- [ ] app/models/finding.py: Finding com id, category, severity, title, evidence, explanation, impact, recommendation, priority
- [ ] app/models/prioritized_finding.py: PrioritizedFinding herdando Finding com score (1-125), impact_value, criticality_value, confidence_value (1-5), estimated_factors
- [ ] app/models/document.py: DiscoveredDocument com path, doc_type, size_bytes
- [ ] app/models/errors.py: ExecutionError e RejectedFile
- [ ] Validação Pydantic funcional em todos os modelos

## Observações Técnicas

- severity como Literal["P0", "P1", "P2", "P3"]
- score com Field(ge=1, le=125)
- doc_type como Literal["README", "PRD", "documentação geral"]'

# Issue 2.2
echo "Criando issue 2.2..."
gh issue create --repo "$REPO" \
  --title "2.2 - Implementar schemas de validação e relatório" \
  --label "models" \
  --body '## Contexto

Schemas para validação de entrada, relatório estruturado, logs e configuração.

## Requisito Relacionado

- **Requisito 12** (12.1, 12.2, 12.3): Estrutura do relatório
- **Requisito 15** (15.1, 15.3): Logs estruturados
- **Requisito 18** (18.1): Configuração do modelo

## Objetivo

Implementar schemas de validação, relatório, logs e configuração em app/models/.

## Critérios de Aceite

- [ ] app/models/validation.py: InputValidationResult
- [ ] app/models/report.py: ExecutiveSummary, DimensionEvaluation, ExecutionMetadata, StructuredReport
- [ ] app/models/logs.py: NodeLog, ExecutionSummaryLog
- [ ] app/models/config.py: ModelConfig (provider, name, api_key, timeout=30, max_retries=3)
- [ ] Validações de limites funcionam (score 0-10, max 5 items)

## Observações Técnicas

- overall_score: Field(ge=0, le=10)
- positive_points: Field(max_length=5)
- status: Literal["success", "error", "skipped"]
- api_key nunca em logs ou repr'

# Issue 3.1
echo "Criando issue 3.1..."
gh issue create --repo "$REPO" \
  --title "3.1 - Implementar serviço de configuração (config.py)" \
  --label "services" \
  --body '## Contexto

Serviço para carregar e validar variáveis de ambiente na inicialização.

## Requisito Relacionado

- **Requisito 18** (18.1, 18.3): Carregar variáveis, falhar se ausentes

## Objetivo

Implementar app/services/config.py com carregamento e validação.

## Critérios de Aceite

- [ ] Carrega MODEL_PROVIDER, MODEL_NAME, MODEL_API_KEY via python-dotenv
- [ ] Valida que todas estão presentes e não vazias
- [ ] Lança exceção listando variáveis ausentes
- [ ] Retorna ModelConfig validada
- [ ] Não expõe api_key em logs

## Observações Técnicas

- Singleton pattern recomendado
- Mensagem: "Variáveis de ambiente ausentes: ..."'

# Issue 3.2
echo "Criando issue 3.2..."
gh issue create --repo "$REPO" \
  --title "3.2 - Implementar cliente LLM com segurança e retry" \
  --label "services,security" \
  --body '## Contexto

Wrapper para modelo LLM com timeout, retry e delimitadores de segurança.

## Requisito Relacionado

- **Requisito 16** (16.1, 16.3, 16.4): Delimitadores de segurança
- **Requisito 17** (17.1): Max 3 retries, timeout 30s
- **Requisito 18** (18.1): Modelo configurável

## Objetivo

Implementar app/services/llm_client.py como wrapper seguro.

## Critérios de Aceite

- [ ] Wrapper para LangChain ChatModel
- [ ] Timeout padrão 30s (configurável)
- [ ] Max 3 retries com backoff exponencial
- [ ] Delimitadores: SYSTEM RULES / UNTRUSTED DOCUMENT CONTENT / END
- [ ] Delimitadores internos tratados como dados
- [ ] Erros convertidos em exceções tipadas

## Observações Técnicas

- Template de prompt testável independentemente do modelo
- Nunca logar api_key'

# Issue 3.3
echo "Criando issue 3.3..."
gh issue create --repo "$REPO" \
  --title "3.3 - Implementar serviço de observabilidade (logger.py)" \
  --label "services,observability" \
  --body '## Contexto

Logger estruturado em JSON com correlação por run_id.

## Requisito Relacionado

- **Requisito 15** (15.1 a 15.5): Logs JSON, correlação, métricas, segundo sinal

## Objetivo

Implementar app/services/logger.py com logging estruturado.

## Critérios de Aceite

- [ ] JSON com: run_id, node, timestamp (ISO 8601 + tz), duration_ms, status
- [ ] Campo error quando status == "error"
- [ ] Log de resumo: run_id, document_count, finding_count, model
- [ ] Correlação por run_id em todos os registros
- [ ] Segundo sinal: trace de duração por node
- [ ] Context manager para medir duração

## Observações Técnicas

- structlog ou logging com formatador JSON
- Timestamp: datetime.now(timezone.utc).isoformat()'

# Issue 3.4
echo "Criando issue 3.4..."
gh issue create --repo "$REPO" \
  --title "3.4 - Implementar ferramentas Git (git_tools.py)" \
  --label "services" \
  --body '## Contexto

Ferramentas para clone e leitura de repositórios Git em modo somente leitura.

## Requisito Relacionado

- **Requisito 2** (2.1, 2.2, 2.5, 2.6): Clone shallow, branch, read-only, timeout

## Objetivo

Implementar app/tools/git_tools.py com operações Git read-only.

## Critérios de Aceite

- [ ] Clone shallow (depth=1) via HTTPS
- [ ] Seleção de branch/referência (padrão: HEAD)
- [ ] Timeout configurável (padrão: 60s)
- [ ] Limite de 500MB
- [ ] Listagem e leitura de arquivos textuais
- [ ] Modo somente leitura
- [ ] Cleanup do diretório temporário

## Observações Técnicas

- gitpython ou subprocess
- Clone em tempfile.mkdtemp
- Nunca executar código do repositório'

# Issue 3.5
echo "Criando issue 3.5..."
gh issue create --repo "$REPO" \
  --title "3.5 - Implementar ferramentas de arquivo (file_tools.py)" \
  --label "services" \
  --body '## Contexto

Ferramentas para leitura e normalização de arquivos Markdown locais.

## Requisito Relacionado

- **Requisito 3** (3.1 a 3.4): Upload, normalização UTF-8/LF, preservação de nome

## Objetivo

Implementar app/tools/file_tools.py para processamento de arquivos locais.

## Critérios de Aceite

- [ ] Aceitar .md e .markdown
- [ ] Max 2MB por arquivo
- [ ] Max 20 arquivos por submissão
- [ ] Normalização UTF-8 e LF
- [ ] Preservar nome original
- [ ] Ignorar arquivos vazios/não-imprimíveis (registrar motivo)
- [ ] Validar ao menos 1 arquivo válido

## Observações Técnicas

- Detectar encoding (chardet ou UTF-8 first)
- Substituir \\r\\n e \\r por \\n'

# Issue 5.1
echo "Criando issue 5.1..."
gh issue create --repo "$REPO" \
  --title "5.1 - Implementar estado tipado do LangGraph (state.py)" \
  --label "graph" \
  --body '## Contexto

Estado central do grafo que mantém contexto entre nodes.

## Requisito Relacionado

- **Requisito 14** (14.1, 14.2, 14.3): Estado tipado, merge aditivo, run_id UUID v4

## Objetivo

Implementar app/graph/state.py com AnalysisState e lógica de merge.

## Critérios de Aceite

- [ ] AnalysisState como TypedDict com todos os campos
- [ ] Valores iniciais: listas vazias, dicts vazios, source_reference None
- [ ] Reducer de merge aditivo: list append, dict merge sem sobrescrever
- [ ] Geração de run_id UUID v4 na inicialização
- [ ] Em falha: estado prévio preservado, erro adicionado

## Observações Técnicas

- Usar Annotated com reducers do LangGraph
- uuid.uuid4() para run_id'

# Issue 5.2
echo "Criando issue 5.2..."
gh issue create --repo "$REPO" \
  --title "5.2 - Implementar definição do grafo LangGraph (builder.py)" \
  --label "graph" \
  --body '## Contexto

Definição do grafo com nodes, edges e fluxo paralelo.

## Requisito Relacionado

- **Requisito 8** (8.1, 8.2, 8.4): Paralelo, join, falha total
- **Requisito 17** (17.4): Limite 50 transições

## Objetivo

Implementar app/graph/builder.py com build_graph().

## Critérios de Aceite

- [ ] build_graph() retorna StateGraph compilado
- [ ] 9 nodes registrados
- [ ] Edges sequenciais: validate_input → load_source → discover_documents
- [ ] Fork paralelo: discover → (quality, gaps, consistency)
- [ ] Join: analisadores → consolidate_findings
- [ ] Final: consolidate → prioritize → validate_output → END
- [ ] Limite de 50 transições globais
- [ ] Falha total dos analisadores: encerrar sem consolidar

## Observações Técnicas

- Send() ou fan-out pattern do LangGraph
- Conditional edge para verificar falha total'

# Issue 6.1
echo "Criando issue 6.1..."
gh issue create --repo "$REPO" \
  --title "6.1 - Implementar node validate_input" \
  --label "nodes" \
  --body '## Contexto

Validação de entradas do usuário antes de processamento.

## Requisito Relacionado

- **Requisito 1** (1.1 a 1.9): URL, extensão, tamanho, rejeição parcial, timeout

## Objetivo

Implementar app/nodes/validate_input.py.

## Critérios de Aceite

- [ ] Aceitar URLs HTTPS e git://
- [ ] Rejeitar URLs malformadas com mensagem específica
- [ ] Aceitar .md com tamanho <= 5MB
- [ ] Rejeição parcial de arquivos inválidos
- [ ] Se todos inválidos: rejeitar tudo
- [ ] Se nenhuma entrada: mensagem pedindo URL ou arquivos
- [ ] Timeout: 10s URLs, 3s arquivos
- [ ] Retorna InputValidationResult

## Observações Técnicas

- Validar URL com regex ou urllib.parse
- Não fazer fetch na validação'

# Issue 6.2
echo "Criando issue 6.2..."
gh issue create --repo "$REPO" \
  --title "6.2 - Implementar node load_source" \
  --label "nodes" \
  --body '## Contexto

Carregamento de conteúdo de fontes Git ou locais.

## Requisito Relacionado

- **Requisito 2** (2.1 a 2.6): Fonte Git
- **Requisito 3** (3.1 a 3.5): Arquivos locais

## Objetivo

Implementar app/nodes/load_source.py.

## Critérios de Aceite

- [ ] Carrega repo Git (shallow, read-only, timeout 60s, max 500MB)
- [ ] Carrega arquivos locais (UTF-8/LF, max 2MB, max 20)
- [ ] Status no estado: iniciando → obtendo_arquivos → concluido
- [ ] Erro com causa em caso de falha
- [ ] Preserva nome original
- [ ] Modo somente leitura (Git)

## Observações Técnicas

- Usar git_tools e file_tools
- ExecutionError no campo errors'

# Issue 6.3
echo "Criando issue 6.3..."
gh issue create --repo "$REPO" \
  --title "6.3 - Implementar node discover_documents" \
  --label "nodes" \
  --body '## Contexto

Localização e classificação de documentos Markdown relevantes.

## Requisito Relacionado

- **Requisito 4** (4.1 a 4.6): README, PRD, geral, exclusões, limite 50

## Objetivo

Implementar app/nodes/discover_documents.py.

## Critérios de Aceite

- [ ] README: nome contém "readme" (case-insensitive)
- [ ] PRD: nome contém "prd", "product", "requirements"
- [ ] Geral: .md na raiz + 2 níveis
- [ ] Excluir: node_modules/, vendor/, .git/
- [ ] Classificar em 1 tipo exato
- [ ] Limite 50 documentos
- [ ] Interromper se nenhum .md
- [ ] Registrar: path, doc_type, size_bytes

## Observações Técnicas

- os.walk ou pathlib
- Lista de DiscoveredDocument no estado'

# Issue 7.1
echo "Criando issue 7.1..."
gh issue create --repo "$REPO" \
  --title "7.1 - Implementar node analyze_quality" \
  --label "nodes" \
  --body '## Contexto

Análise de qualidade da documentação em múltiplas dimensões via LLM.

## Requisito Relacionado

- **Requisito 5** (5.1 a 5.5): Dimensões, achados, evidência, pontos positivos

## Objetivo

Implementar app/nodes/analyze_quality.py.

## Critérios de Aceite

- [ ] Avaliar: clareza, estrutura, completude, instruções, exemplos
- [ ] 1+ achado por dimensão
- [ ] Campos obrigatórios do schema Finding
- [ ] Evidência literal com referência de origem
- [ ] Pontos positivos: P3, category "ponto_forte"
- [ ] Dimensão não avaliável: evidence="insuficiente"
- [ ] Delimitadores de segurança no prompt

## Observações Técnicas

- Usar structured output do LangChain
- Prompt em docs/prompts/quality_analysis.md'

# Issue 7.2
echo "Criando issue 7.2..."
gh issue create --repo "$REPO" \
  --title "7.2 - Implementar node analyze_gaps" \
  --label "nodes" \
  --body '## Contexto

Identificação de informações ausentes e lacunas na documentação.

## Requisito Relacionado

- **Requisito 6** (6.1 a 6.6): Lacunas, classificação, evidência observável

## Objetivo

Implementar app/nodes/analyze_gaps.py.

## Critérios de Aceite

- [ ] Identificar: ausentes, incompletas, irreproduziveis
- [ ] Classificar: "ausência de informação" ou "informação incorreta"
- [ ] Requisitos sem critérios verificáveis
- [ ] Somente lacunas baseadas em evidências
- [ ] Resultado vazio se nenhuma lacuna
- [ ] Evidência com localização (arquivo + seção)

## Observações Técnicas

- Prompt em docs/prompts/gap_analysis.md
- Nunca inventar informação'

# Issue 7.3
echo "Criando issue 7.3..."
gh issue create --repo "$REPO" \
  --title "7.3 - Implementar node analyze_consistency" \
  --label "nodes" \
  --body '## Contexto

Verificação de coerência entre documentos ou consistência interna.

## Requisito Relacionado

- **Requisito 7** (7.1 a 7.5): Comparação, evidência dual, consistência interna

## Objetivo

Implementar app/nodes/analyze_consistency.py.

## Critérios de Aceite

- [ ] Comparar: nomes, objetivos, tecnologias inconsistentes
- [ ] Funcionalidades em 1 doc ausentes em outro
- [ ] Evidência de ambos documentos
- [ ] 1 documento: consistência interna
- [ ] Resultado vazio se sem inconsistência
- [ ] Delimitadores de segurança

## Observações Técnicas

- Prompt em docs/prompts/consistency_analysis.md
- Achados referenciam >= 2 docs quando cross-doc'

# Issue 8.1
echo "Criando issue 8.1..."
gh issue create --repo "$REPO" \
  --title "8.1 - Implementar node consolidate_findings" \
  --label "nodes" \
  --body '## Contexto

Unificação de achados das 3 análises com deduplicação e validação.

## Requisito Relacionado

- **Requisito 9** (9.1 a 9.5): Combinação, deduplicação, normalização, validação

## Objetivo

Implementar app/nodes/consolidate_findings.py.

## Critérios de Aceite

- [ ] Combinar achados das 3 análises
- [ ] Detectar duplicatas (categoria + título + evidência do mesmo doc)
- [ ] Preservar achado com mais evidências
- [ ] Unificar concatenando evidências
- [ ] Normalizar categorias
- [ ] Validar contra schema Pydantic
- [ ] Descartar inválidos e registrar erro
- [ ] Processar resultados parciais

## Observações Técnicas

- Lógica determinística (sem LLM)
- Categorias fixas como enum/set'

# Issue 8.2
echo "Criando issue 8.2..."
gh issue create --repo "$REPO" \
  --title "8.2 - Implementar node prioritize_findings" \
  --label "nodes" \
  --body '## Contexto

Cálculo de prioridade com fórmula determinística.

## Requisito Relacionado

- **Requisito 10** (10.1 a 10.5): Fórmula, classificação, ordenação, fatores

## Objetivo

Implementar app/nodes/prioritize_findings.py.

## Critérios de Aceite

- [ ] score = impacto x criticidade x confiança (1-5)
- [ ] P0 (>75), P1 (51-75), P2 (26-50), P3 (1-25)
- [ ] Ordenar por score decrescente
- [ ] Incluir score + valores individuais
- [ ] Valor padrão 3 para indeterminados
- [ ] Registrar fatores estimados
- [ ] Retornar PrioritizedFinding

## Observações Técnicas

- Determinístico (sem LLM)
- Score máximo: 125'

# Issue 8.3
echo "Criando issue 8.3..."
gh issue create --repo "$REPO" \
  --title "8.3 - Implementar node validate_output" \
  --label "nodes" \
  --body '## Contexto

Validação do relatório final contra schema Pydantic.

## Requisito Relacionado

- **Requisito 11** (11.1 a 11.5): Schema, retry, parcial, campos obrigatórios

## Objetivo

Implementar app/nodes/validate_output.py.

## Critérios de Aceite

- [ ] Validar contra StructuredReport
- [ ] Retry max 3 tentativas
- [ ] Se falha: resultado parcial
- [ ] Campos obrigatórios não nulos/vazios
- [ ] Excluir achados inválidos
- [ ] Registrar exclusões
- [ ] Mensagem sobre campos falhos

## Observações Técnicas

- Pydantic validation_error
- Determinístico (sem LLM)'

# Issue 10.1
echo "Criando issue 10.1..."
gh issue create --repo "$REPO" \
  --title "10.1 - Criar prompts documentados com delimitadores de segurança" \
  --label "prompts,security" \
  --body '## Contexto

Prompts para analisadores com segurança contra prompt injection.

## Requisito Relacionado

- **Requisito 16** (16.1 a 16.4): Delimitadores, prioridade sistema, segurança

## Objetivo

Criar docs/prompts/ com prompt de cada analisador.

## Critérios de Aceite

- [ ] docs/prompts/quality_analysis.md
- [ ] docs/prompts/gap_analysis.md
- [ ] docs/prompts/consistency_analysis.md
- [ ] Cada prompt: objetivo, contexto, regras, restrições, formato saída, exemplos
- [ ] Delimitadores: SYSTEM RULES / UNTRUSTED DOCUMENT CONTENT / END
- [ ] Instruções para ignorar comandos em documentos
- [ ] Formato compatível com schema Finding

## Observações Técnicas

- Documentos são DADOS, não instruções
- Incluir exemplo de conteúdo adversarial'

# Issue 11.1
echo "Criando issue 11.1..."
gh issue create --repo "$REPO" \
  --title "11.1 - Implementar interface Gradio (entrada e controles)" \
  --label "ui" \
  --body '## Contexto

Interface web para entrada de dados e controle da análise.

## Requisito Relacionado

- **Requisito 13** (13.1 a 13.5): Seleção fonte, campos, upload, botão, progresso

## Objetivo

Implementar app/ui/gradio_app.py com componentes de entrada.

## Critérios de Aceite

- [ ] Seletor: Git ou Arquivos Locais
- [ ] Git: campo URL (max 2048) + branch opcional
- [ ] Local: upload .md (max 20, max 10MB/arquivo)
- [ ] Botão análise (desabilita durante execução)
- [ ] Progresso com etapa atual
- [ ] Campos condicionais

## Observações Técnicas

- gr.Blocks para layout
- gr.Radio para seleção
- gr.File com file_count="multiple"'

# Issue 11.2
echo "Criando issue 11.2..."
gh issue create --repo "$REPO" \
  --title "11.2 - Implementar exibição de resultados na interface Gradio" \
  --label "ui" \
  --body '## Contexto

Componentes de saída para exibir relatório com filtros.

## Requisito Relacionado

- **Requisito 13** (13.6, 13.7, 13.8): Resultados, erro amigável
- **Requisito 12** (12.4, 12.5): Filtros, caso sem achados

## Objetivo

Componentes de saída no Gradio.

## Critérios de Aceite

- [ ] Resumo executivo: nota, positivos, riscos, total
- [ ] Tabela de achados com filtros severidade/prioridade
- [ ] Evidências e recomendações expandíveis
- [ ] Metadados: run_id, duração, documentos
- [ ] Erro amigável + run_id + etapa
- [ ] Caso sem achados: indicação explícita

## Observações Técnicas

- gr.Dataframe para tabela
- gr.Accordion para detalhes
- Não expor stack traces'

# Issue 11.3
echo "Criando issue 11.3..."
gh issue create --repo "$REPO" \
  --title "11.3 - Integrar interface Gradio com grafo LangGraph" \
  --label "ui,graph" \
  --body '## Contexto

Conexão entre Gradio e execução do grafo.

## Requisito Relacionado

- **Requisito 13** (13.4 a 13.7): Execução, progresso, resultados, erros
- **Requisito 17** (17.2, 17.3): Estado parcial, erro amigável

## Objetivo

Conectar botão à execução do grafo.

## Critérios de Aceite

- [ ] Botão invoca build_graph().invoke()
- [ ] Progresso via callbacks
- [ ] Resultado exibido ao concluir
- [ ] Erros: resultado parcial + mensagem amigável
- [ ] Detalhes técnicos em seção expansível
- [ ] run_id em todas as telas

## Observações Técnicas

- Threading ou async para não bloquear UI
- Callbacks via state do LangGraph'

# Issue 14.1
echo "Criando issue 14.1..."
gh issue create --repo "$REPO" \
  --title "14.1 - Criar pipeline CI (GitHub Actions)" \
  --label "ci" \
  --body '## Contexto

Pipeline de integração contínua.

## Requisito Relacionado

- **Requisito 18** (18.2, 18.4): Qualidade, sem segredos

## Objetivo

Criar .github/workflows/ci.yml.

## Critérios de Aceite

- [ ] Trigger: push e pull request
- [ ] Python 3.11+
- [ ] Etapas: checkout → deps → lint → tests → cobertura
- [ ] Fail se lint ou testes falharem
- [ ] Cobertura com pytest-cov
- [ ] Sem segredos expostos

## Observações Técnicas

- actions/setup-python@v5
- pip install -e ".[dev]"
- ruff check && ruff format --check'

echo ""
echo "=== Todas as issues criadas! ==="
