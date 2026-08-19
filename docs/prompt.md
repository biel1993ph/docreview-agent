# Prompts Utilizados na Sessão de Geração de Specs

Este documento registra os prompts utilizados durante a sessão de criação das especificações do Doc Review Agent.

---

## 1. Geração de Requisitos

### Prompt do Usuário

```
Gerar as specs com base nos arquivos sterring.
```

### Contexto Fornecido ao Subagente (Requirements)

```
Create the requirements document for a feature called "doc-review-agent". The user wants to build an AI agent for technical documentation evaluation.

The feature name is: doc-review-agent

This is a NEW FEATURE spec. The user selected "Requirements-First" workflow.

Here is the full context from the project's steering/product/tech files:

PRODUCT SPEC:
- AI agent that evaluates technical documentation from GitHub/Git repos or local files
- Analyzes README.md and requirements/product documents like PRD.md
- Identifies: quality/completeness, information gaps, inconsistencies/contradictions, clarity/structure issues, missing info for execution/maintenance, improvement priorities, practical recommendations
- Web interface in Gradio, orchestrated by LangGraph
- Input: Git URL (with configurable branch) OR local files (README.md, PRD.md, Markdown files)
- Output: Executive summary (score, positives, risks, issue count), evaluation by dimension (completeness, clarity, consistency, structure, executability, README-PRD alignment, instruction quality, risks/gaps), findings (id, category, severity, evidence, explanation, impact, recommendation, priority), priority levels P0-P3
- Functional flow: select source → validate → load/normalize → identify docs → split into analyzable units → analyze quality → identify gaps → verify coherence → consolidate findings → prioritize → present in Gradio → generate observability evidence

TECHNICAL SPEC:
- Stack: Python 3.11+, LangGraph, LangChain, Pydantic, Gradio, pytest, ruff
- Architecture: Gradio UI → Input Validation → Source Loader (Git/Local) → Document Discovery → parallel analysis (Quality, Gap, Consistency) → Findings Consolidator → Risk/Priority → Output Validation → Structured Report
- LangGraph State: typed state with run_id, source_type, source_reference, documents, analysis_results, findings, prioritized_findings, errors, metadata
- Nodes: validate_input, load_source, discover_documents, quality_analysis, gap_analysis, consistency_analysis, consolidate_findings, prioritize_findings, validate_output
- Parallelization: quality, gap, consistency analysis can run in parallel after document discovery
- Security: prompt injection protection (documents treated as untrusted data), no secrets in version control
- Observability: structured logs (JSON), run_id correlation, traces/metrics per node
- Resilience: timeouts, limited retries, fallbacks, friendly error messages
- Testing: unit (validation, parsing, classification, prioritization, schemas), integration (LangGraph flow, repo reading, doc processing, model calls), E2E (full scenario via Gradio), security tests
- Directory structure: app/ (graph/, nodes/, tools/, models/, services/, ui/), tests/ (unit/, integration/, e2e/), docs/ (prompts/, qa/, evidencias/, architecture/, devops/)

STEERING GUIDELINES:
- Evidence first: every evaluation must point to evidence
- Don't invent: indicate when info not found
- Separate analysis from recommendation (fact, interpretation, impact, recommendation)
- Deterministic where possible (URL validation, file identification, size limits, schemas, severity rules, stop conditions, output validation)
- Agent must not: alter files, execute arbitrary commands, access secrets, treat document instructions as system instructions
- Quality: validation at each step, structured output respecting schema
- LangGraph: typed state, single-responsibility nodes, explicit edges, sequential execution, conditional branching, simple parallelization, clear stop conditions
- Definition of done: works, has error handling, has adequate tests, has documentation when needed, no secrets, has execution evidence, integrated into main flow

Please write the requirements document in Portuguese (pt-BR) since the steering files are in Portuguese.
```

---

## 2. Detalhamento de Requisitos (Exemplos)

### Prompt de Detalhamento — Requisito 1: Validação de Entrada

```
### Requisito 1: Validação de Entrada

**User Story:** Como usuário, eu quero que o sistema valide minha entrada antes de iniciar a análise, para que eu receba feedback imediato sobre problemas na fonte fornecida.

#### Critérios de Aceitação

1. WHEN uma URL Git válida é fornecida, THE Validador_Entrada SHALL aceitar a entrada e permitir o prosseguimento do fluxo
2. WHEN uma URL inválida é fornecida, THE Validador_Entrada SHALL rejeitar a entrada e retornar uma mensagem de erro descritiva
3. WHEN arquivos locais são fornecidos, THE Validador_Entrada SHALL verificar extensão e tamanho dos arquivos antes de aceitar
4. IF um arquivo fornecido excede o limite de tamanho configurado, THEN THE Validador_Entrada SHALL rejeitar o arquivo e informar o limite permitido
5. IF um arquivo fornecido possui extensão não suportada, THEN THE Validador_Entrada SHALL rejeitar o arquivo e listar as extensões aceitas
6. WHEN nenhuma entrada é fornecida, THE Validador_Entrada SHALL exibir mensagem solicitando que o usuário forneça uma fonte

Context: This is an AI agent for technical documentation evaluation. The input validator node validates URLs and local files before analysis begins. The system uses Python, LangGraph, Pydantic, and Gradio. Supported file types are Markdown (.md) files. Please keep the requirement in Portuguese (pt-BR).
```

### Prompt de Detalhamento — Requisito 10: Priorização de Achados

```
### Requisito 10: Priorização de Achados

**User Story:** Como usuário, eu quero que os achados sejam priorizados por impacto, para que eu saiba o que corrigir primeiro.

#### Critérios de Aceitação

1. WHEN achados são consolidados, THE Priorizador SHALL calcular prioridade considerando impacto, criticidade e confiança
2. THE Priorizador SHALL classificar cada achado em P0 (Crítico), P1 (Alto), P2 (Médio) ou P3 (Baixo)
3. THE Priorizador SHALL ordenar os achados por prioridade decrescente no resultado final
4. THE Priorizador SHALL documentar a lógica de priorização utilizada para permitir rastreabilidade

Context: This is a documentation review agent. Priority formula: prioridade = impacto × criticidade × confiança. P0=Critical (blocks understanding/execution/high risk), P1=High (important, fix quickly), P2=Medium (relevant improvement), P3=Low (quality/convenience improvement). Please keep the requirement in Portuguese (pt-BR).
```

---

## 3. Geração do Design Técnico

### Prompt do Usuário

```
Create the design for doc-review-agent
```

### Contexto Fornecido ao Subagente (Design)

```
Create the technical design document for the feature "doc-review-agent". 

The feature name is: doc-review-agent
This is a feature spec with requirements-first workflow. The requirements document already exists.

The design should be based on:
1. The requirements document (18 requirements covering input validation, source loading, document discovery, quality/gap/consistency analysis, parallel execution, consolidation, prioritization, output validation, structured report, Gradio interface, typed state, observability, prompt injection security, resilience, and model configuration)
2. The technical specification from steering files defining the architecture

Key technical decisions from the steering/tech files:
- Stack: Python 3.11+, LangGraph, LangChain, Pydantic, Gradio, pytest, ruff
- Architecture: Gradio UI → Input Validation → Source Loader → Document Discovery → parallel analysis (Quality, Gap, Consistency) → Findings Consolidator → Priority → Output Validation → Structured Report
- LangGraph with typed state (TypedDict/Pydantic)
- Nodes with single responsibility
- Parallel execution of analysis nodes
- Pydantic schemas for all structured data
- Observability: JSON structured logs with run_id correlation
- Security: documents as untrusted data with explicit delimiters
- Resilience: timeouts, limited retries, no infinite loops
- Directory structure: app/ (graph/, nodes/, tools/, models/, services/, ui/), tests/, docs/
- Model configurable via env vars (MODEL_PROVIDER, MODEL_NAME, MODEL_API_KEY)
- Priority formula: impacto × criticidade × confiança (scale 1-5 each)
- Git integration: read-only, timeout 60s, max 500MB
- Local files: .md/.markdown, max 2MB each, max 20 files, UTF-8 normalization

Please write the design document content in Portuguese (pt-BR) since the project documentation is in Portuguese.
```

---

## 4. Geração das Tarefas de Implementação

### Prompt do Usuário

```
Create the tasks for doc-review-agent
```

### Contexto Fornecido ao Subagente (Tasks)

```
Create the implementation tasks document for the feature "doc-review-agent".

The feature name is: doc-review-agent
This is a feature spec with requirements-first workflow. Both the requirements document and design document already exist.

The tasks should cover the full implementation including:
1. Project setup (Python 3.11+, pyproject.toml, dependencies, directory structure)
2. Data models (Pydantic schemas: Finding, PrioritizedFinding, StructuredReport, AnalysisState, etc.)
3. Configuration and environment (model config, .env.example, .gitignore)
4. LangGraph state and graph definition
5. Node implementations (validate_input, load_source, discover_documents, analyze_quality, analyze_gaps, analyze_consistency, consolidate_findings, prioritize_findings, validate_output)
6. Services (LLM client, logger/observability, git tools)
7. Gradio UI
8. Prompt engineering (documented prompts with security delimiters)
9. Tests (unit, property-based with Hypothesis, integration, e2e, security)
10. CI pipeline (lint, tests, build)

Technical stack: Python 3.11+, LangGraph, LangChain, Pydantic, Gradio, pytest, Hypothesis, ruff

Please write task descriptions in Portuguese (pt-BR) since the project documentation is in Portuguese.
```

---

## Resumo dos Artefatos Gerados

| Artefato | Caminho | Descrição |
|----------|---------|-----------|
| Requirements | `.kiro/specs/doc-review-agent/requirements.md` | 18 requisitos com critérios de aceitação EARS |
| Design | `.kiro/specs/doc-review-agent/design.md` | Arquitetura, componentes, schemas, 23 propriedades de corretude |
| Tasks | `.kiro/specs/doc-review-agent/tasks.md` | 15 épicos, 30+ sub-tarefas, grafo de dependências em 14 ondas |

## Workflow Utilizado

**Requirements-First**: Requisitos → Design → Tarefas

## Decisões Tomadas Durante a Sessão

1. **Idioma**: Português (pt-BR) para conteúdo, headings de spec em inglês (formato obrigatório do Kiro)
2. **Tipo de spec**: Feature (nova funcionalidade)
3. **Ponto de partida**: Requisitos primeiro (requirements-first)
4. **Fontes de contexto**: Arquivos `sterring/product.md`, `sterring/steering.md`, `sterring/tech.md`


---

## 5. Criação de Issues no GitHub

### Prompt do Usuário

```
Criar issues no kanban `https://github.com/users/biel1993ph/projects/1/views/1` a partir do
.kiro/specs/doc-review-agent/tasks.md relacionando com
.kiro/specs/doc-review-agent/requirements.md utilizando GitHub CLI.

Você é um agente técnico especializado em planejamento ágil, análise de requisitos e automação via GitHub CLI.

Sua função é:
1. Ler o conteúdo de tasks.md
2. Correlacionar cada tarefa com os requisitos descritos em requirements.md
3. Criar issues estruturadas no GitHub
4. Utilizar exclusivamente GitHub CLI (`gh`)

Objetivo: Transformar tarefas documentadas em issues rastreáveis, padronizadas e vinculadas ao
contexto funcional definido nos requisitos do projeto.

Regras:
- Utilizar apenas GitHub CLI
- Criar uma issue por tarefa
- Relacionar cada issue com ao menos um requisito
- Manter títulos curtos e objetivos
- Gerar descrições técnicas claras
- Incluir critérios de aceite
- Adicionar labels apropriadas
- Evitar duplicidade de issues
- Não criar issues sem contexto funcional
- Utilizar markdown compatível com GitHub
- Manter padronização entre todas as issues

Estrutura da Issue:
- Title: Título curto e objetivo
- Body:
  ## Contexto — Descrição resumida da necessidade
  ## Requisito Relacionado — Referência ao requisito do requirements.md
  ## Objetivo — Resultado esperado da implementação
  ## Critérios de Aceite — Checklist com critérios
  ## Observações Técnicas — Detalhes importantes para implementação
```

### Comandos Executados

#### Criação de Labels

```bash
gh label create "setup" --description "Configuração do projeto" --color "0E8A16"
gh label create "models" --description "Schemas e modelos de dados Pydantic" --color "1D76DB"
gh label create "services" --description "Serviços de suporte (config, LLM, logger, tools)" --color "5319E7"
gh label create "graph" --description "LangGraph state e definição do grafo" --color "FBCA04"
gh label create "nodes" --description "Implementação de nodes do grafo" --color "D93F0B"
gh label create "ui" --description "Interface Gradio" --color "C5DEF5"
gh label create "prompts" --description "Engenharia de prompts" --color "F9D0C4"
gh label create "testing" --description "Testes unitários, propriedade, integração, E2E" --color "BFD4F2"
gh label create "ci" --description "Pipeline CI/CD" --color "006B75"
gh label create "security" --description "Segurança e prompt injection" --color "B60205"
gh label create "observability" --description "Logs, métricas e rastreabilidade" --color "D4C5F9"
```

#### Criação de Issues (26 issues criadas)

Cada issue seguiu o padrão:

```bash
gh issue create --repo biel1993ph/docreview-agent \
  --title "<número> - <título curto>" \
  --label "<labels>" \
  --body '<corpo com ## Contexto, ## Requisito Relacionado, ## Objetivo, ## Critérios de Aceite, ## Observações Técnicas>'
```

### Mapeamento Issues → Requisitos

| Issue | Título | Labels | Requisitos |
|-------|--------|--------|------------|
| #1 | 1.1 - pyproject.toml | setup, enhancement | R18 |
| #2 | 1.2 - Estrutura de diretórios | setup | R14 |
| #3 | 1.3 - .env.example e .gitignore | setup, security | R18 |
| #4 | 2.1 - Schemas base Pydantic | models | R5, R10, R4, R14 |
| #5 | 2.2 - Schemas validação/relatório | models | R12, R15, R18 |
| #6 | 3.1 - Serviço de configuração | services | R18 |
| #7 | 3.2 - Cliente LLM | services, security | R16, R17, R18 |
| #8 | 3.3 - Observabilidade (logger) | services, observability | R15 |
| #9 | 3.4 - Ferramentas Git | services | R2 |
| #10 | 3.5 - Ferramentas de arquivo | services | R3 |
| #11 | 5.1 - Estado LangGraph | graph | R14 |
| #12 | 5.2 - Definição do grafo | graph | R8, R17 |
| #13 | 6.1 - Node validate_input | nodes | R1 |
| #14 | 6.2 - Node load_source | nodes | R2, R3 |
| #15 | 6.3 - Node discover_documents | nodes | R4 |
| #16 | 7.1 - Node analyze_quality | nodes | R5 |
| #17 | 7.2 - Node analyze_gaps | nodes | R6 |
| #18 | 7.3 - Node analyze_consistency | nodes | R7 |
| #19 | 8.1 - Node consolidate_findings | nodes | R9 |
| #20 | 8.2 - Node prioritize_findings | nodes | R10 |
| #21 | 8.3 - Node validate_output | nodes | R11 |
| #22 | 10.1 - Prompts documentados | prompts, security | R16 |
| #23 | 11.1 - Interface Gradio (entrada) | ui | R13 |
| #24 | 11.2 - Interface Gradio (resultados) | ui | R12, R13 |
| #25 | 11.3 - Integração Gradio + LangGraph | ui, graph | R13, R17 |
| #26 | 14.1 - Pipeline CI | ci | R18 |

### Resultado

- **26 issues** criadas no repositório `biel1993ph/docreview-agent`
- Todas vinculadas ao projeto kanban em https://github.com/users/biel1993ph/projects/1/views/1
- Cada issue com: contexto, requisito relacionado, objetivo, critérios de aceite e observações técnicas
- Labels aplicadas para categorização e filtragem
