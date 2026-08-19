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
