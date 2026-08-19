# Registro de Prompts

## Data

2025-08-19

## Contexto

Execução da Issue #1 — Criar pyproject.toml com dependências e configuração do projeto docreview-agent.

## Objetivo do Prompt

Implementar o pyproject.toml seguindo PEP 621, com todas as dependências de produção e desenvolvimento, configuração de ruff (lint + format) e pytest (paths, timeout), validando com `pip install -e ".[dev]"`.

## Prompt utilizado

Prompt de execução de Issue com papel de Desenvolvedor Sênior, seguindo GitFlow, escopo mínimo e rastreabilidade completa (Issue → Card → Branch → Commit → PR). Instruções detalhadas para cada etapa: sincronização, leitura da issue, movimentação no kanban, criação de branch, planejamento, implementação, validação, commit semântico, push e PR.

## Resultado obtido

- pyproject.toml criado com formato PEP 621
- Python >=3.11 definido
- Dependências de produção: langgraph, langchain, langchain-openai, pydantic, gradio, gitpython, python-dotenv
- Dependências de desenvolvimento: pytest, hypothesis, pytest-cov, pytest-timeout, ruff
- Configuração ruff: lint (E/W/F/I/N/UP/B/SIM/TCH) + format (double quotes, spaces, line-length 88)
- Configuração pytest: testpaths=tests, timeout=30s
- Validação: `pip install -e ".[dev]"` OK, `ruff check .` OK, `pytest --co` OK
- PR #27 criado: feature/issue-1-pyproject-toml → develop

---

## Data

2025-08-19

## Contexto

Sessão de geração de especificações (requirements, design, tasks) e criação de issues no GitHub para o projeto Doc Review Agent.

## Objetivo do Prompt

Gerar specs completas a partir dos arquivos de steering e transformá-las em issues rastreáveis no GitHub Project.

## Prompt utilizado — Geração de Requisitos

```
Gerar as specs com base nos arquivos sterring.
```

Contexto fornecido ao subagente: criação do requirements.md para feature "doc-review-agent" com base nas specs de produto (product.md), técnica (tech.md) e diretrizes (steering.md). Requisitos em pt-BR, formato EARS para critérios de aceitação.

## Prompt utilizado — Geração do Design Técnico

```
Create the design for doc-review-agent
```

Contexto fornecido: 18 requisitos existentes, stack técnica (Python 3.11+, LangGraph, LangChain, Pydantic, Gradio), arquitetura definida nos steering files, diretrizes de segurança e observabilidade.

## Prompt utilizado — Geração de Tarefas

```
Create the tasks for doc-review-agent
```

Contexto fornecido: requirements.md e design.md existentes, cobertura completa de setup, modelos, serviços, grafo, nodes, UI, prompts, testes e CI.

## Prompt utilizado — Criação de Issues no GitHub

```
Criar issues no kanban a partir do tasks.md relacionando com requirements.md utilizando GitHub CLI.
```

Instruções detalhadas: papel de agente técnico de planejamento ágil, correlação tarefa→requisito, estrutura padronizada (Contexto, Requisito Relacionado, Objetivo, Critérios de Aceite, Observações Técnicas), labels por categoria, GitHub CLI exclusivamente.

## Resultado obtido

- 18 requisitos com critérios EARS em `.kiro/specs/doc-review-agent/requirements.md`
- Design técnico com 23 propriedades de corretude em `.kiro/specs/doc-review-agent/design.md`
- 15 épicos e 30+ sub-tarefas em `.kiro/specs/doc-review-agent/tasks.md`
- 26 issues criadas no GitHub com labels, critérios de aceite e vinculação ao kanban
- 11 labels criadas para categorização

---

## Data

2025-08-19

## Contexto

Execução da Issue #1 — sessão de implementação controlada seguindo GitFlow.

## Objetivo do Prompt

Executar a Issue #1 (criar pyproject.toml) de forma controlada, garantindo aderência ao escopo, rastreabilidade completa e GitFlow.

## Prompt utilizado

```
PAPEL: Desenvolvedor de Software Sênior responsável por executar exatamente o escopo de uma Issue do GitHub, utilizando GitHub CLI, seguindo o GitFlow do projeto e preservando a arquitetura existente.

FLUXO DE EXECUÇÃO:
1. Sincronizar repositório (checkout develop + pull)
2. Ler e compreender a Issue via gh issue view
3. Mover card para In Progress no GitHub Project
4. Criar branch feature/issue-1-* a partir de develop
5. Planejamento rápido (máx 5 itens)
6. Implementação (escopo mínimo)
7. Validação (testes relevantes)
8. Commit semântico (Conventional Commits)
9. Push + PR com checklist

PRINCÍPIOS: Issue como fonte única da verdade, menor alteração possível, sem requisitos implícitos, consistência com arquitetura existente, toda alteração justificável pela Issue.

REGRAS DE ESCOPO: Proibido criar README adicional, documentação extra, diagramas, refatorar módulos não relacionados, atualizar dependências sem necessidade, implementar melhorias oportunistas.
```

## Resultado obtido

- Branch `feature/issue-1-pyproject-toml` criada a partir de develop
- Card movido para "In Progress" no kanban
- `pyproject.toml` implementado com todos os critérios de aceite atendidos
- Validação: `pip install -e ".[dev]"` OK, `ruff check .` OK, `pytest --co` OK
- Commits semânticos: `feat(setup)` e `docs(prompts)`
- PR #27 criado: feature/issue-1-pyproject-toml → develop
