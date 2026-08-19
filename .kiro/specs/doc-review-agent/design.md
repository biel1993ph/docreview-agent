# Design Document — Doc Review Agent

## Overview

O Doc Review Agent é um agente de IA para avaliação de documentação técnica de software. Recebe como entrada um repositório Git/GitHub ou arquivos Markdown locais, executa análises paralelas em múltiplas dimensões (qualidade, lacunas, consistência) e produz um relatório estruturado com achados priorizados, evidências e recomendações práticas.

A solução utiliza **LangGraph** para orquestração do fluxo de análise como grafo com estado tipado, **Pydantic** para validação de schemas, **Gradio** como interface web e **LangChain** para integração com modelos de linguagem.

### Decisões-Chave

- **Grafo com estado tipado**: Cada execução mantém contexto via `AnalysisState` (TypedDict/Pydantic) com `run_id` UUID v4 para correlação
- **Nodes com responsabilidade única**: Cada etapa do pipeline é um node isolado, testável independentemente
- **Execução paralela**: Os três analisadores (qualidade, lacunas, consistência) executam em paralelo após a descoberta de documentos
- **Documentos como dados não confiáveis**: Todo conteúdo de documentos é delimitado explicitamente nos prompts, prevenindo prompt injection
- **Modelo configurável**: Provedor e modelo definidos por variáveis de ambiente, sem acoplamento a vendor específico

## Architecture

### Diagrama do Fluxo Principal

```mermaid
graph TD
    A[Interface Gradio] --> B[Validador de Entrada]
    B --> C[Carregador de Fonte]
    C --> D[Descobridor de Documentos]
    D --> E[Analisador de Qualidade]
    D --> F[Analisador de Lacunas]
    D --> G[Analisador de Consistência]
    E --> H[Consolidador de Achados]
    F --> H
    G --> H
    H --> I[Priorizador]
    I --> J[Validador de Saída]
    J --> K[Relatório Estruturado]
    K --> A
```

### Princípios Arquiteturais

1. **Determinístico onde possível**: Validações, limites, schemas e regras de prioridade ficam na aplicação. O LLM é usado apenas para tarefas semânticas (avaliar qualidade, identificar lacunas, verificar consistência)
2. **Evidência primeiro**: Toda avaliação aponta para evidência literal extraída do documento
3. **Separação de responsabilidades**: Análise ≠ Recomendação. O fluxo distingue fato observado, interpretação, impacto e recomendação
4. **Resiliência**: Timeouts configuráveis, retries limitados (max 3), sem ciclos infinitos (max 50 transições)
5. **Somente leitura**: O agente nunca altera repositórios ou executa código externo

### Estrutura de Diretórios

```text
.
├── app/
│   ├── graph/          # Definição do grafo LangGraph, edges, condições
│   ├── nodes/          # Implementação de cada node (1 arquivo por node)
│   ├── tools/          # Utilitários: git clone, file reader, chunker
│   ├── models/         # Schemas Pydantic (Finding, Report, State, etc.)
│   ├── services/       # Serviços: LLM client, logger, config loader
│   └── ui/             # Interface Gradio
├── tests/
│   ├── unit/           # Testes unitários
│   ├── integration/    # Testes de integração
│   ├── property/       # Testes baseados em propriedades
│   └── e2e/            # Testes end-to-end
├── docs/
│   ├── prompts/        # Prompts documentados
│   ├── architecture/   # Documentação de arquitetura
│   └── qa/             # Evidências de qualidade
├── .env.example
├── pyproject.toml
└── README.md
```

## Components and Interfaces

### 1. Interface Gradio (`app/ui/`)

**Responsabilidade**: Receber entrada do usuário e apresentar resultados.

```python
class GradioInterface:
    def select_source_type(source_type: str) -> None
    def submit_git_url(url: str, branch: str | None) -> RunResult
    def submit_local_files(files: list[UploadedFile]) -> RunResult
    def get_progress(run_id: str) -> ProgressStatus
    def display_report(report: StructuredReport) -> None
```

**Componentes UI**:
- Seletor de tipo de fonte (Git / Arquivos Locais)
- Campo URL (max 2048 caracteres) + campo branch opcional
- Upload de arquivos (.md, max 20 arquivos, max 10 MB/arquivo)
- Botão de análise (desabilitado durante execução)
- Indicador de progresso com etapa atual
- Painel de resumo executivo
- Tabela de achados com filtros (severidade, prioridade)
- Seção de evidências e recomendações
- Rodapé com metadados da execução (run_id, duração, documentos)

### 2. Validador de Entrada (`app/nodes/validate_input.py`)

**Responsabilidade**: Validar entradas antes do processamento.

```python
class InputValidationResult(BaseModel):
    is_valid: bool
    source_type: Literal["git", "local"]
    source_reference: str | None
    valid_files: list[str]
    rejected_files: list[RejectedFile]
    errors: list[str]

def validate_input(state: AnalysisState) -> dict:
    """Valida URL Git ou arquivos locais.
    
    Regras:
    - URL Git: protocolo HTTPS ou git://, formato válido
    - Arquivos: extensão .md/.markdown, max 2MB cada, max 20 arquivos
    - Timeout: 10s para URLs, 3s para arquivos
    """
```

### 3. Carregador de Fonte (`app/nodes/load_source.py`)

**Responsabilidade**: Obter conteúdo da fonte (Git ou local).

```python
class LoadedSource(BaseModel):
    source_type: Literal["git", "local"]
    files: list[SourceFile]
    load_status: Literal["iniciando", "obtendo_arquivos", "concluido"]

def load_source(state: AnalysisState) -> dict:
    """Carrega repositório Git (clone shallow, read-only) ou arquivos locais.
    
    Regras:
    - Git: timeout 60s, max 500MB, somente leitura
    - Local: normalização UTF-8, LF, max 2MB/arquivo, max 20 arquivos
    - Preserva nome original para referência em evidências
    """
```

### 4. Descobridor de Documentos (`app/nodes/discover_documents.py`)

**Responsabilidade**: Localizar e classificar documentos relevantes.

```python
class DiscoveredDocument(BaseModel):
    path: str
    doc_type: Literal["README", "PRD", "documentação geral"]
    size_bytes: int

def discover_documents(state: AnalysisState) -> dict:
    """Localiza e classifica documentos Markdown.
    
    Regras:
    - README: nome contém "readme" (case-insensitive)
    - PRD: nome contém "prd", "product" ou "requirements"
    - Geral: demais .md na raiz + 2 níveis
    - Exclui: node_modules/, vendor/, .git/
    - Limite: max 50 arquivos
    """
```

### 5. Analisadores Paralelos (`app/nodes/analyze_*.py`)

**Interface comum**:

```python
class AnalysisResult(BaseModel):
    node_name: str
    findings: list[Finding]
    status: Literal["success", "error"]
    error_detail: str | None

# Cada analisador segue a mesma assinatura:
def analyze_quality(state: AnalysisState) -> dict
def analyze_gaps(state: AnalysisState) -> dict
def analyze_consistency(state: AnalysisState) -> dict
```

**Analisador de Qualidade**: Avalia clareza, estrutura, completude, qualidade de instruções, presença de exemplos.

**Analisador de Lacunas**: Identifica informações ausentes, seções incompletas, instruções não reproduzíveis. Classifica como "ausência de informação" ou "informação incorreta".

**Analisador de Consistência**: Compara documentos entre si (nomes, objetivos, tecnologias). Se só há 1 documento, verifica consistência interna.

### 6. Consolidador de Achados (`app/nodes/consolidate_findings.py`)

**Responsabilidade**: Unificar achados, remover duplicatas, validar schema.

```python
def consolidate_findings(state: AnalysisState) -> dict:
    """Combina achados das 3 análises.
    
    Regras:
    - Remove duplicatas (mesma categoria + título + evidência do mesmo doc)
    - Preserva achado com mais evidências distintas
    - Normaliza categorias para conjunto fixo
    - Descarta achados que falham validação Pydantic
    """
```

### 7. Priorizador (`app/nodes/prioritize_findings.py`)

**Responsabilidade**: Calcular e atribuir prioridade.

```python
def prioritize_findings(state: AnalysisState) -> dict:
    """Calcula prioridade de cada achado.
    
    Fórmula: score = impacto × criticidade × confiança (1-5 cada)
    Classificação:
    - P0 (Crítico): score > 75
    - P1 (Alto): 51 ≤ score ≤ 75
    - P2 (Médio): 26 ≤ score ≤ 50
    - P3 (Baixo): 1 ≤ score ≤ 25
    
    Padrão para fatores indeterminados: 3 (mediano)
    """
```

### 8. Validador de Saída (`app/nodes/validate_output.py`)

**Responsabilidade**: Garantir conformidade do relatório com schema.

```python
def validate_output(state: AnalysisState) -> dict:
    """Valida relatório final contra schema Pydantic.
    
    Regras:
    - Verifica estrutura e tipos de todos os campos
    - Retry max 3 tentativas se inválido
    - Exclui achados com campos obrigatórios nulos/vazios
    - Se retry falha: resultado parcial + mensagem de erro
    """
```

### 9. Definição do Grafo (`app/graph/`)

```python
from langgraph.graph import StateGraph, END

def build_graph() -> StateGraph:
    graph = StateGraph(AnalysisState)
    
    # Nodes sequenciais
    graph.add_node("validate_input", validate_input)
    graph.add_node("load_source", load_source)
    graph.add_node("discover_documents", discover_documents)
    
    # Nodes paralelos
    graph.add_node("analyze_quality", analyze_quality)
    graph.add_node("analyze_gaps", analyze_gaps)
    graph.add_node("analyze_consistency", analyze_consistency)
    
    # Nodes pós-análise
    graph.add_node("consolidate_findings", consolidate_findings)
    graph.add_node("prioritize_findings", prioritize_findings)
    graph.add_node("validate_output", validate_output)
    
    # Edges
    graph.add_edge("validate_input", "load_source")
    graph.add_edge("load_source", "discover_documents")
    
    # Fork para paralelo
    graph.add_edge("discover_documents", "analyze_quality")
    graph.add_edge("discover_documents", "analyze_gaps")
    graph.add_edge("discover_documents", "analyze_consistency")
    
    # Join após paralelo
    graph.add_edge("analyze_quality", "consolidate_findings")
    graph.add_edge("analyze_gaps", "consolidate_findings")
    graph.add_edge("analyze_consistency", "consolidate_findings")
    
    # Sequencial final
    graph.add_edge("consolidate_findings", "prioritize_findings")
    graph.add_edge("prioritize_findings", "validate_output")
    graph.add_edge("validate_output", END)
    
    return graph
```

## Data Models

### Estado do Grafo

```python
from typing import TypedDict

class AnalysisState(TypedDict):
    run_id: str                          # UUID v4, gerado no início
    source_type: str                     # "git" | "local"
    source_reference: str | None         # URL ou None para local
    documents: list[DiscoveredDocument]   # Documentos encontrados
    analysis_results: dict               # Resultados por analisador
    findings: list[Finding]              # Achados consolidados
    prioritized_findings: list[PrioritizedFinding]  # Achados priorizados
    errors: list[ExecutionError]         # Erros registrados
    metadata: dict                       # Metadados da execução
```

### Schema de Achado (Finding)

```python
from pydantic import BaseModel, Field
from typing import Literal

class Finding(BaseModel):
    id: str = Field(description="Identificador único do achado")
    category: str = Field(description="Categoria normalizada")
    severity: Literal["P0", "P1", "P2", "P3"]
    title: str = Field(description="Título descritivo do achado")
    evidence: str = Field(description="Trecho literal do documento + referência")
    explanation: str = Field(description="Explicação do problema encontrado")
    impact: str = Field(description="Impacto no projeto/equipe")
    recommendation: str = Field(description="Recomendação prática")
    priority: str = Field(description="Classificação P0-P3")
```

### Schema de Achado Priorizado

```python
class PrioritizedFinding(Finding):
    score: int = Field(ge=1, le=125, description="Score: impacto × criticidade × confiança")
    impact_value: int = Field(ge=1, le=5)
    criticality_value: int = Field(ge=1, le=5)
    confidence_value: int = Field(ge=1, le=5)
    estimated_factors: list[str] = Field(default_factory=list,
        description="Fatores que usaram valor padrão 3")
```

### Schema do Relatório

```python
class DimensionEvaluation(BaseModel):
    dimension: str
    score: float = Field(ge=0, le=10)
    justification: str

class ExecutiveSummary(BaseModel):
    overall_score: float = Field(ge=0, le=10)
    positive_points: list[str] = Field(max_length=5)
    risks: list[str] = Field(max_length=5)
    total_issues: int = Field(ge=0)

class StructuredReport(BaseModel):
    run_id: str
    executive_summary: ExecutiveSummary
    dimension_evaluations: list[DimensionEvaluation]
    findings: list[PrioritizedFinding]
    documents_analyzed: list[DiscoveredDocument]
    execution_metadata: ExecutionMetadata
```

### Schema de Erro

```python
class ExecutionError(BaseModel):
    node: str
    error_type: str
    message: str
    timestamp: str  # ISO 8601
```

### Schema de Log

```python
class NodeLog(BaseModel):
    run_id: str
    node: str
    timestamp: str  # ISO 8601 com timezone
    duration_ms: int = Field(ge=0)
    status: Literal["success", "error", "skipped"]
    error: str | None = None

class ExecutionSummaryLog(BaseModel):
    run_id: str
    document_count: int = Field(ge=0)
    finding_count: int = Field(ge=0)
    model: str  # "provider/model_name"
```

### Schema de Documento Descoberto

```python
class DiscoveredDocument(BaseModel):
    path: str = Field(description="Caminho relativo do arquivo")
    doc_type: Literal["README", "PRD", "documentação geral"]
    size_bytes: int = Field(ge=0)
```

### Schema de Validação de Entrada

```python
class RejectedFile(BaseModel):
    filename: str
    reason: str

class InputValidationResult(BaseModel):
    is_valid: bool
    source_type: Literal["git", "local"]
    source_reference: str | None
    valid_files: list[str]
    rejected_files: list[RejectedFile]
    errors: list[str]
```

### Configuração do Modelo

```python
class ModelConfig(BaseModel):
    provider: str       # Valor de MODEL_PROVIDER
    name: str           # Valor de MODEL_NAME
    api_key: str        # Valor de MODEL_API_KEY (nunca logado)
    timeout: int = 30   # Segundos por chamada
    max_retries: int = 3
```



## Correctness Properties

*Uma propriedade é uma característica ou comportamento que deve se manter verdadeiro em todas as execuções válidas de um sistema — essencialmente, uma declaração formal sobre o que o sistema deve fazer. Propriedades servem como ponte entre especificações legíveis por humanos e garantias de corretude verificáveis por máquina.*

### Property 1: Validação de URL Git

*Para qualquer* string de entrada, o validador de URL Git SHALL aceitar strings que correspondam a padrões válidos de repositório Git (protocolo HTTPS com domínio de hospedagem Git, ou protocolo `git://`) e rejeitar strings que não correspondam, retornando mensagem de erro com o motivo específico da rejeição (formato inválido, protocolo não suportado).

**Validates: Requirements 1.1, 1.2**

### Property 2: Validação de Metadados de Arquivo

*Para qualquer* arquivo com nome e tamanho arbitrários, o validador de entrada SHALL aceitar se e somente se a extensão for `.md` E o tamanho for ≤ 5 MB, rejeitando com mensagem específica caso contrário.

**Validates: Requirements 1.3, 1.4, 1.5**

### Property 3: Aceitação Parcial de Arquivos

*Para qualquer* lista de arquivos contendo ao menos um arquivo válido, o validador SHALL particionar a lista em dois conjuntos: arquivos válidos (que passam ao processamento) e arquivos rejeitados (com motivo individual), de forma que `|válidos| + |rejeitados| = |total|` e o processamento prossiga com os válidos.

**Validates: Requirements 1.7, 1.9**

### Property 4: Carregamento com Normalização e Preservação de Nome

*Para qualquer* arquivo Markdown com conteúdo textual válido, após o carregamento o conteúdo SHALL estar normalizado em UTF-8 com quebras de linha LF, E o nome original do arquivo SHALL ser preservado na referência de saída.

**Validates: Requirements 3.1, 3.2**

### Property 5: Descoberta e Classificação de Documentos

*Para qualquer* árvore de arquivos, o Descobridor de Documentos SHALL classificar cada arquivo `.md` encontrado em exatamente uma categoria — "README" se o nome contém "readme" (case-insensitive), "PRD" se contém "prd"/"product"/"requirements" (case-insensitive), ou "documentação geral" para os demais — excluindo diretórios `node_modules/`, `vendor/`, `.git/`, respeitando profundidade máxima de 2 níveis para documentação geral, e limitando a 50 documentos no total.

**Validates: Requirements 4.1, 4.2, 4.3, 4.4**

### Property 6: Conformidade de Schema de Achado

*Para qualquer* achado (Finding) produzido por qualquer analisador, o achado SHALL conter todos os campos obrigatórios (id, category, severity, title, evidence, explanation, impact, recommendation, priority) com valores não nulos e não vazios, e SHALL passar na validação do schema Pydantic definido.

**Validates: Requirements 5.2, 6.2, 12.3**

### Property 7: Classificação de Lacunas

*Para qualquer* achado produzido pelo Analisador de Lacunas, o campo de classificação SHALL conter exatamente um dos valores: "ausência de informação" ou "informação incorreta".

**Validates: Requirements 6.3**

### Property 8: Evidência Multi-Documento em Consistência

*Para qualquer* achado de inconsistência entre documentos produzido pelo Analisador de Consistência, o campo evidence SHALL referenciar ao menos 2 documentos distintos com trechos relevantes de cada um.

**Validates: Requirements 7.3**

### Property 9: Resiliência a Falhas Parciais

*Para qualquer* combinação de resultados dos 3 analisadores paralelos onde ao menos 1 concluiu com sucesso, o Consolidador SHALL executar utilizando os resultados disponíveis dos nodes bem-sucedidos, e os erros dos nodes falhados SHALL ser registrados no estado.

**Validates: Requirements 8.3**

### Property 10: Consolidação Preserva Achados Não-Duplicados

*Para qualquer* conjunto de achados provenientes de múltiplas análises, o Consolidador SHALL produzir uma lista onde todo achado não-duplicado (combinação única de categoria + título + evidência do mesmo documento) está presente com todos os campos preservados.

**Validates: Requirements 9.1**

### Property 11: Deduplicação e Unificação de Achados

*Para qualquer* par de achados com mesma categoria, título e evidência referenciando o mesmo trecho do mesmo documento, o Consolidador SHALL unificá-los em uma única entrada preservando o achado com maior número de evidências distintas, e concatenando evidências adicionais.

**Validates: Requirements 9.2, 9.5**

### Property 12: Cálculo e Classificação de Prioridade

*Para quaisquer* valores de impacto, criticidade e confiança no intervalo [1, 5], o Priorizador SHALL calcular `score = impacto × criticidade × confiança` e classificar como P0 se score > 75, P1 se 51 ≤ score ≤ 75, P2 se 26 ≤ score ≤ 50, P3 se 1 ≤ score ≤ 25, incluindo os valores individuais utilizados no cálculo.

**Validates: Requirements 10.1, 10.2, 10.4**

### Property 13: Ordenação por Prioridade Decrescente

*Para qualquer* lista de achados priorizados, a saída do Priorizador SHALL estar ordenada por score numérico de forma decrescente, de modo que para todo índice `i < j`, `score[i] >= score[j]`.

**Validates: Requirements 10.3**

### Property 14: Validação de Saída com Campos Obrigatórios

*Para qualquer* achado no relatório final, o Validador de Saída SHALL verificar que todos os campos obrigatórios (id, categoria, severidade, título, evidência, explicação, impacto, recomendação, prioridade) são não nulos e não vazios, excluindo achados inválidos e registrando a exclusão.

**Validates: Requirements 11.1, 11.4, 11.5**

### Property 15: Restrições de Estrutura do Relatório

*Para qualquer* relatório produzido, o Resumo Executivo SHALL ter nota geral no intervalo [0, 10], no máximo 5 pontos positivos, no máximo 5 riscos, e total de problemas ≥ 0; e cada avaliação por Dimensão SHALL ter nota no intervalo [0, 10] e justificativa não vazia.

**Validates: Requirements 12.1, 12.2**

### Property 16: Inicialização do Estado

*Para qualquer* nova execução do grafo, o Estado inicial SHALL conter run_id como UUID v4 válido, campos list inicializados como lista vazia, campos dict como dicionário vazio, e source_reference como None.

**Validates: Requirements 14.1, 14.3**

### Property 17: Semântica de Merge Aditivo do Estado

*Para quaisquer* dois estados parciais produzidos por nodes diferentes, o merge SHALL estender campos list por append (sem substituir) e adicionar chaves em campos dict sem sobrescrever chaves existentes de outros nodes.

**Validates: Requirements 14.2**

### Property 18: Preservação de Estado em Falha

*Para qualquer* estado acumulado e qualquer node que falhe durante execução, todos os campos previamente atualizados por nodes anteriores SHALL permanecer inalterados, e um erro com identificação do node e descrição da falha SHALL ser adicionado ao campo errors.

**Validates: Requirements 14.4**

### Property 19: Estrutura de Logs

*Para qualquer* registro de log emitido, o log SHALL conter os campos run_id (UUID v4), node (string não vazia), timestamp (ISO 8601 com timezone), duration_ms (inteiro ≥ 0) e status (um de "success", "error", "skipped"); e logs de resumo SHALL conter run_id, document_count (≥ 0), finding_count (≥ 0) e model (string não vazia).

**Validates: Requirements 15.1, 15.3**

### Property 20: Correlação de run_id nos Logs

*Para qualquer* conjunto de logs emitidos durante uma mesma execução, todos SHALL compartilhar o mesmo valor de run_id, permitindo filtrar todos os eventos de uma execução por esse identificador.

**Validates: Requirements 15.4**

### Property 21: Segurança de Delimitadores no Prompt

*Para qualquer* conteúdo de documento (incluindo conteúdo que contenha strings imitando delimitadores do sistema), o prompt construído SHALL encapsular todo o conteúdo do documento entre marcadores explícitos de início e fim de dados não confiáveis, tratando delimitadores internos como dados e não como estrutura.

**Validates: Requirements 16.1, 16.4**

### Property 22: Prevenção de Ciclos Infinitos

*Para qualquer* execução do grafo, o sistema SHALL terminar ao atingir o limite de 3 retries por node OU 50 transições globais entre nodes, o que ocorrer primeiro, encerrando com erro reportado.

**Validates: Requirements 17.4**

### Property 23: Validação de Configuração na Inicialização

*Para qualquer* subconjunto de variáveis de ambiente ausentes ou vazias dentre {MODEL_PROVIDER, MODEL_NAME, MODEL_API_KEY}, o sistema SHALL falhar na inicialização com mensagem listando exatamente as variáveis que estão faltando.

**Validates: Requirements 18.3**

## Error Handling

### Estratégia Geral

O sistema utiliza uma abordagem em camadas para tratamento de erros:

1. **Validação preventiva**: Erros de entrada são detectados cedo pelo Validador de Entrada antes de qualquer processamento
2. **Isolamento por node**: Cada node captura suas próprias exceções e registra no campo `errors` do Estado
3. **Degradação graciosa**: O sistema entrega resultados parciais quando possível (ex: 2 de 3 analisadores falham, o resultado do terceiro ainda é entregue)
4. **Retry limitado**: Chamadas ao modelo têm max 3 tentativas com backoff; validação de saída tem max 3 retries de correção
5. **Limites absolutos**: Max 50 transições no grafo, max 3 retries por node, timeout configurável por operação

### Categorias de Erro

| Categoria | Exemplo | Ação |
|-----------|---------|------|
| Entrada inválida | URL malformada, arquivo > 5MB | Rejeitar com mensagem clara, não processar |
| Fonte inacessível | Repo privado, timeout Git | Registrar causa, interromper fluxo |
| Falha de modelo | API timeout, resposta malformada | Retry com backoff (max 3), depois falhar graciosamente |
| Schema inválido | Achado sem campo obrigatório | Descartar achado, registrar erro, continuar |
| Falha parcial | 1 analisador falha | Consolidar resultados disponíveis, reportar falha |
| Falha total | Todos analisadores falham | Interromper, reportar ao usuário com run_id |
| Ciclo detectado | Max transições atingido | Interromper imediatamente, reportar |

### Mensagens de Erro

- **Para o usuário**: Linguagem não-técnica, descrevendo o que aconteceu e o que fazer. Inclui run_id para referência.
- **Para diagnóstico**: Node de origem, tipo de exceção, mensagem original, timestamp — disponíveis em seção expansível na UI e nos logs JSON.

### Timeouts Configuráveis

| Operação | Timeout Padrão | Configurável |
|----------|---------------|--------------|
| Clone Git | 60s | Sim (env var) |
| Chamada ao modelo | 30s | Sim (env var) |
| Validação de URL | 10s | Não |
| Validação de arquivos | 3s | Não |

## Testing Strategy

### Abordagem Dual

O projeto utiliza duas estratégias complementares de testes:

- **Testes unitários (pytest)**: Verificam exemplos específicos, edge cases e condições de erro com valores concretos
- **Testes baseados em propriedades (Hypothesis)**: Verificam propriedades universais que devem valer para qualquer entrada válida

### Biblioteca PBT

**Hypothesis** (Python) — biblioteca madura de property-based testing para Python, integrada com pytest.

### Configuração PBT

- Mínimo **100 iterações** por teste de propriedade
- Cada teste de propriedade referencia a propriedade do documento de design
- Formato de tag: `# Feature: doc-review-agent, Property {N}: {descrição}`

### Matriz de Testes

| Componente | Testes Unitários | Testes de Propriedade | Testes de Integração |
|------------|-----------------|----------------------|---------------------|
| Validador de Entrada | URLs específicas, edge cases | Props 1, 2, 3 | Timeout, acessibilidade |
| Carregador de Fonte | Cenários Git/Local | Prop 4 | Clone real, normalização |
| Descobridor de Documentos | Árvores conhecidas | Prop 5 | Repos reais |
| Analisadores (Q/L/C) | Docs de exemplo | Props 6, 7, 8 | Chamadas ao modelo |
| Consolidador | Duplicatas conhecidas | Props 9, 10, 11 | — |
| Priorizador | Scores calculados | Props 12, 13 | — |
| Validador de Saída | Relatórios de exemplo | Props 14, 15 | — |
| Estado/Grafo | Transições específicas | Props 16, 17, 18 | Fluxo completo |
| Observabilidade | Logs de exemplo | Props 19, 20 | Correlação em execução real |
| Segurança | Payloads adversariais | Prop 21 | Modelo com injection |
| Resiliência | Falhas simuladas | Prop 22 | Timeouts reais |
| Configuração | Vars de exemplo | Prop 23 | Startup real |

### Testes de Segurança

- Documentos com prompt injection (tentativa de redefinição de persona, escape de delimitadores)
- URLs maliciosas (SSRF, redirect loops)
- Arquivos com conteúdo binário disfarçado de .md
- Documentos excessivamente grandes (DoS)

### Testes E2E

- Cenário principal: repo Git → relatório completo
- Cenário local: upload de .md → relatório completo
- Cenário de erro: repo inacessível → mensagem amigável + run_id

### Ferramentas

- **pytest**: Runner de testes
- **hypothesis**: Property-based testing
- **pytest-cov**: Cobertura
- **ruff**: Lint e formatação
- **pytest-timeout**: Timeout em testes

