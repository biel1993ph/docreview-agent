# Technical Specification — Agente de Avaliação de Documentação

## 1. Stack

### Backend/orquestração

- Python 3.11+
- LangGraph
- LangChain, quando necessário para integração com modelos
- Pydantic para schemas e estado tipado

### Interface

- Gradio

### Fontes

- Git/GitHub
- Sistema de arquivos local

### Qualidade

- pytest
- ruff ou equivalente para lint
- pipeline CI para lint, testes e build/validação

## 2. Arquitetura lógica

```text
                +----------------------+
                |      Gradio UI       |
                +----------+-----------+
                           |
                           v
                +----------------------+
                | Input Validation Node |
                +----------+-----------+
                           |
                           v
                +----------------------+
                | Source Loader Node   |
                | Git / Local Files     |
                +----------+-----------+
                           |
                           v
                +----------------------+
                | Document Discovery    |
                +----------+-----------+
                           |
             +-------------+-------------+
             |             |             |
             v             v             v
      +-------------+ +-------------+ +-------------+
      | Quality     | | Gap         | | Consistency |
      | Analysis    | | Analysis    | | Analysis    |
      +------+------+ +------+------+ +------+------+
             |             |             |
             +-------------+-------------+
                           |
                           v
                +----------------------+
                | Findings Consolidator|
                +----------+-----------+
                           |
                           v
                +----------------------+
                | Risk/Priority Node   |
                +----------+-----------+
                           |
                           v
                +----------------------+
                | Output Validation    |
                +----------+-----------+
                           |
                           v
                +----------------------+
                | Structured Report    |
                +----------------------+
```

## 3. LangGraph State

O estado deve ser tipado e conter, no mínimo, conceitos equivalentes a:

```python
class AnalysisState(TypedDict):
    run_id: str
    source_type: str
    source_reference: str | None
    documents: list
    analysis_results: dict
    findings: list
    prioritized_findings: list
    errors: list
    metadata: dict
```

O estado pode ser expandido conforme a implementação.

## 4. Nodes

### `validate_input`

Responsabilidades:

- validar tipo de entrada;
- validar URL quando houver;
- validar arquivos;
- aplicar limites;
- rejeitar entradas inválidas.

### `load_source`

Responsabilidades:

- carregar repositório Git/GitHub ou arquivos locais;
- não executar código do repositório;
- retornar arquivos disponíveis.

### `discover_documents`

Responsabilidades:

- localizar README;
- localizar PRD;
- localizar documentos Markdown relevantes;
- classificar documentos.

### `quality_analysis`

Avaliar:

- clareza;
- estrutura;
- completude;
- instruções de execução;
- consistência das seções;
- presença de exemplos.

### `gap_analysis`

Identificar:

- informações ausentes;
- seções incompletas;
- instruções não reproduzíveis;
- requisitos sem detalhamento;
- ausência de critérios relevantes.

### `consistency_analysis`

Comparar documentos e identificar:

- nomes divergentes;
- objetivos conflitantes;
- tecnologias inconsistentes;
- funcionalidades citadas em um documento e ausentes em outro;
- instruções incompatíveis.

### `consolidate_findings`

Responsabilidades:

- remover duplicidades;
- consolidar evidências;
- normalizar categorias;
- validar estrutura.

### `prioritize_findings`

Priorizar por:

`prioridade = impacto × criticidade × confiança`

A fórmula exata poderá ser refinada durante a implementação, desde que documentada.

### `validate_output`

Responsabilidades:

- validar schema;
- verificar campos obrigatórios;
- rejeitar saída inválida;
- acionar retry limitado quando apropriado.

## 5. Paralelização

Depois da descoberta dos documentos, as análises de:

- qualidade;
- lacunas;
- coerência

podem ser executadas em paralelo.

O consolidator somente deve executar após a conclusão das análises necessárias.

## 6. Condições de parada

O grafo deve terminar quando:

- a análise final estiver validada; ou
- ocorrer erro não recuperável.

Retries devem ser limitados.

Não permitir ciclos infinitos.

## 7. Modelo e prompts

O modelo deve ser configurável por variável de ambiente.

Exemplo:

```env
MODEL_PROVIDER=...
MODEL_NAME=...
MODEL_API_KEY=...
```

Nenhuma credencial real deve ser versionada.

Prompts principais devem ficar documentados em:

```text
/docs/prompts/
```

Cada prompt deve possuir:

- objetivo;
- contexto;
- regras;
- restrições;
- formato de saída;
- exemplos, quando necessários.

## 8. Schemas

A saída de cada análise deve utilizar modelos Pydantic.

Exemplo conceitual:

```python
class Finding(BaseModel):
    id: str
    category: str
    severity: str
    title: str
    evidence: str
    explanation: str
    impact: str
    recommendation: str
    priority: str
```

O schema final deve permitir gerar uma resposta consistente para a interface.

## 9. Integração Git

A integração Git deve ser somente leitura na primeira versão.

Operações permitidas:

- obter repositório;
- selecionar referência;
- listar arquivos;
- ler arquivos textuais.

Operações não permitidas pelo agente:

- push;
- commit;
- merge;
- criação automática de PR;
- alteração de arquivos.

## 10. Arquivos locais

A aplicação deve:

- aceitar arquivos suportados;
- validar extensão/tamanho;
- evitar processamento de tipos não suportados;
- normalizar conteúdo;
- preservar o nome do arquivo para evidências.

## 11. RAG / contexto

Para a primeira versão, a recuperação contextual pode ser implementada de forma simples:

1. carregar documentos;
2. dividir conteúdo em chunks;
3. associar cada chunk ao arquivo e localização;
4. recuperar trechos relevantes para cada análise;
5. incluir referências na evidência do achado.

Se RAG vetorial for utilizado, documentar:

- estratégia de chunking;
- embeddings;
- índice;
- mecanismo de recuperação;
- fontes;
- limitações.

## 12. Segurança contra prompt injection

Documentos devem ser delimitados como dados.

Exemplo conceitual:

```text
SYSTEM RULES
<regras da aplicação>

UNTRUSTED DOCUMENT CONTENT
<conteúdo do README/PRD>

END UNTRUSTED DOCUMENT CONTENT
```

O conteúdo do documento nunca deve possuir prioridade sobre as instruções do sistema.

## 13. Observabilidade

Cada execução deve gerar:

```text
run_id
node
timestamp
duration_ms
status
error
document_count
finding_count
model
```

Logs devem ser estruturados, preferencialmente em JSON.

Segundo sinal recomendado:

- métricas de duração por node; ou
- trace da execução; ou
- auditoria das decisões.

## 14. Resiliência

Para chamadas ao modelo ou integrações:

- timeout configurável;
- retry limitado;
- tratamento de exceções;
- fallback quando tecnicamente justificável.

Erros devem ser convertidos em mensagens compreensíveis na interface sem esconder o diagnóstico técnico.

## 15. Testes

Cobertura mínima recomendada:

### Unitários

- validação de entrada;
- parsing;
- classificação;
- priorização;
- schemas.

### Integração

- fluxo LangGraph;
- leitura de repositório;
- processamento de documentos;
- chamada do modelo com resposta estruturada.

### Aceitação/E2E

Cenário principal completo pela interface Gradio.

### Segurança

- URL inválida;
- arquivo inválido;
- conteúdo com prompt injection;
- documento malformado;
- erro de integração.

## 16. DevOps

Pipeline mínimo:

```text
checkout
   |
   v
install dependencies
   |
   v
lint
   |
   v
tests
   |
   v
build / validation
```

A IA deverá ser utilizada para analisar logs de pelo menos duas etapas do pipeline, identificar uma anomalia e produzir uma estimativa simples de risco/tendência, conforme os requisitos do projeto avaliativo.

## 17. Low-code/no-code

A automação visual deve funcionar como integração de apoio, não como substituta da lógica principal.

Fluxo sugerido:

```text
Trigger
  -> chama endpoint/serviço do agente
  -> recebe resultado
  -> registra ou notifica resultado
```

A automação deverá possuir:

- trigger;
- integração real;
- saída observável;
- instruções de reprodução.

## 18. Estrutura de diretórios sugerida

```text
.
├── app/
│   ├── graph/
│   ├── nodes/
│   ├── tools/
│   ├── models/
│   ├── services/
│   └── ui/
├── tests/
│   ├── unit/
│   ├── integration/
│   └── e2e/
├── docs/
│   ├── prompts/
│   ├── qa/
│   ├── evidencias/
│   ├── architecture/
│   └── devops/
├── .env.example
├── README.md
├── pyproject.toml
└── ...
```

## 19. Interface Gradio

Componentes sugeridos:

- seleção de fonte;
- campo de URL Git;
- upload de arquivos;
- botão de análise;
- status/progresso;
- resumo executivo;
- tabela de achados;
- filtros por severidade/prioridade;
- recomendações;
- evidências;
- informações da execução.

## 20. Métricas de produto

Indicadores úteis:

- tempo total de análise;
- documentos analisados;
- achados por categoria;
- achados por prioridade;
- erros por execução;
- taxa de execução concluída;
- latência por node;
- quantidade de tokens/custo, quando disponível.

## 21. Limitações técnicas

A análise de documentação depende da qualidade e do contexto fornecidos.

O sistema não deve afirmar que a documentação está correta apenas porque está bem escrita.

Uma análise de README/PRD não substitui:

- revisão humana;
- validação do código;
- testes;
- revisão arquitetural;
- validação de requisitos com stakeholders.
