# Implementation Plan: Doc Review Agent

## Overview

Implementação do Doc Review Agent — agente de IA para avaliação de documentação técnica de software, utilizando LangGraph para orquestração, Pydantic para schemas tipados, Gradio como interface web e Hypothesis para testes baseados em propriedades. A implementação segue a estrutura de diretórios definida no design, com cada node como módulo isolado e testável.

## Tasks

- [ ] 1. Configuração do projeto e estrutura base
  - [ ] 1.1 Criar pyproject.toml com dependências e configuração de ferramentas
    - Definir projeto Python 3.11+ com dependências: langgraph, langchain, langchain-openai, pydantic, gradio, gitpython, python-dotenv
    - Dependências de desenvolvimento: pytest, hypothesis, pytest-cov, pytest-timeout, ruff
    - Configurar ruff (lint + format), pytest (paths, timeout), e scripts de projeto
    - _Requisitos: 18.1, 18.2_

  - [ ] 1.2 Criar estrutura de diretórios e arquivos __init__.py
    - Criar: app/, app/graph/, app/nodes/, app/tools/, app/models/, app/services/, app/ui/
    - Criar: tests/, tests/unit/, tests/integration/, tests/property/, tests/e2e/
    - Criar: docs/prompts/, docs/architecture/, docs/qa/
    - Adicionar __init__.py em cada pacote Python
    - _Requisitos: 14.1_

  - [ ] 1.3 Criar .env.example, .gitignore e configuração de ambiente
    - .env.example com MODEL_PROVIDER, MODEL_NAME, MODEL_API_KEY (valores placeholder)
    - .gitignore incluindo .env, __pycache__, .venv, dist/, *.egg-info
    - _Requisitos: 18.2, 18.4_

- [ ] 2. Modelos de dados Pydantic
  - [ ] 2.1 Implementar schemas base em app/models/
    - Criar app/models/finding.py com Finding (id, category, severity, title, evidence, explanation, impact, recommendation, priority)
    - Criar app/models/prioritized_finding.py com PrioritizedFinding (herda Finding, adiciona score, impact_value, criticality_value, confidence_value, estimated_factors)
    - Criar app/models/document.py com DiscoveredDocument (path, doc_type, size_bytes)
    - Criar app/models/errors.py com ExecutionError (node, error_type, message, timestamp) e RejectedFile (filename, reason)
    - _Requisitos: 5.2, 10.4, 4.6, 14.4_

  - [ ] 2.2 Implementar schemas de validação e relatório
    - Criar app/models/validation.py com InputValidationResult (is_valid, source_type, source_reference, valid_files, rejected_files, errors)
    - Criar app/models/report.py com ExecutiveSummary, DimensionEvaluation, ExecutionMetadata e StructuredReport
    - Criar app/models/logs.py com NodeLog e ExecutionSummaryLog
    - Criar app/models/config.py com ModelConfig (provider, name, api_key, timeout, max_retries)
    - _Requisitos: 12.1, 12.2, 12.3, 15.1, 15.3, 18.1_

  - [ ]* 2.3 Escrever testes de propriedade para schemas de dados
    - **Propriedade 6: Conformidade de Schema de Achado** — Verificar que qualquer Finding gerado com campos válidos passa na validação Pydantic
    - **Propriedade 15: Restrições de Estrutura do Relatório** — Verificar limites de nota [0,10], max 5 pontos positivos/riscos
    - **Valida: Requisitos 5.2, 12.1, 12.2**

- [ ] 3. Serviços de suporte
  - [ ] 3.1 Implementar serviço de configuração em app/services/config.py
    - Carregar variáveis MODEL_PROVIDER, MODEL_NAME, MODEL_API_KEY via python-dotenv
    - Validar que todas as variáveis obrigatórias estão presentes e não vazias
    - Falhar na inicialização com mensagem listando variáveis ausentes
    - _Requisitos: 18.1, 18.3_

  - [ ] 3.2 Implementar cliente LLM em app/services/llm_client.py
    - Criar wrapper para LangChain ChatModel com timeout e retry configuráveis
    - Timeout padrão de 30s por chamada, max 3 retries com backoff exponencial
    - Construção de prompts com delimitadores de segurança (UNTRUSTED DOCUMENT CONTENT)
    - _Requisitos: 16.1, 16.3, 16.4, 17.1, 18.1_

  - [ ] 3.3 Implementar serviço de observabilidade em app/services/logger.py
    - Logger estruturado em JSON com campos: run_id, node, timestamp (ISO 8601 + timezone), duration_ms, status
    - Função para log de resumo de execução (run_id, document_count, finding_count, model)
    - Campo error incluído quando status == "error"
    - Garantir correlação via run_id em todos os registros
    - _Requisitos: 15.1, 15.2, 15.3, 15.4, 15.5_

  - [ ] 3.4 Implementar ferramentas Git em app/tools/git_tools.py
    - Clone shallow (somente leitura) com timeout configurável (padrão 60s)
    - Seleção de branch/referência (padrão: HEAD)
    - Limite de 500MB para repositório
    - Listagem e leitura de arquivos textuais
    - _Requisitos: 2.1, 2.2, 2.5, 2.6_

  - [ ] 3.5 Implementar ferramentas de arquivo em app/tools/file_tools.py
    - Leitura e normalização de arquivos locais (UTF-8, LF)
    - Validação de extensão (.md, .markdown) e tamanho (max 2MB)
    - Preservação de nome original
    - Limite de 20 arquivos por submissão
    - _Requisitos: 3.1, 3.2, 3.3, 3.4_

  - [ ]* 3.6 Escrever testes de propriedade para configuração e logs
    - **Propriedade 23: Validação de Configuração na Inicialização** — Para qualquer subconjunto de variáveis ausentes, o sistema falha listando exatamente as ausentes
    - **Propriedade 19: Estrutura de Logs** — Para qualquer log emitido, verificar campos obrigatórios e formatos
    - **Propriedade 20: Correlação de run_id nos Logs** — Todos os logs de uma execução compartilham o mesmo run_id
    - **Valida: Requisitos 15.1, 15.3, 15.4, 18.3**

- [ ] 4. Checkpoint — Verificar estrutura base
  - Garantir que todos os testes passam, perguntar ao usuário se houver dúvidas.

- [ ] 5. Estado do LangGraph e definição do grafo
  - [ ] 5.1 Implementar estado tipado em app/graph/state.py
    - Definir AnalysisState como TypedDict com todos os campos (run_id, source_type, source_reference, documents, analysis_results, findings, prioritized_findings, errors, metadata)
    - Implementar reducer de merge aditivo: list → append, dict → merge sem sobrescrever
    - Geração de run_id UUID v4 na inicialização
    - _Requisitos: 14.1, 14.2, 14.3_

  - [ ] 5.2 Implementar definição do grafo em app/graph/builder.py
    - Criar função build_graph() com StateGraph
    - Registrar todos os 9 nodes
    - Definir edges sequenciais (validate_input → load_source → discover_documents)
    - Definir fork paralelo (discover_documents → analyze_quality, analyze_gaps, analyze_consistency)
    - Definir join (analisadores → consolidate_findings)
    - Definir sequencial final (consolidate → prioritize → validate_output → END)
    - Implementar limite de 50 transições globais e controle de ciclos
    - _Requisitos: 8.1, 8.2, 8.4, 17.4_

  - [ ]* 5.3 Escrever testes de propriedade para estado e grafo
    - **Propriedade 16: Inicialização do Estado** — run_id UUID v4 válido, listas vazias, dicts vazios, source_reference None
    - **Propriedade 17: Semântica de Merge Aditivo** — append em listas, merge sem sobrescrever em dicts
    - **Propriedade 18: Preservação de Estado em Falha** — campos previamente definidos permanecem inalterados após falha
    - **Propriedade 22: Prevenção de Ciclos Infinitos** — sistema termina ao atingir limite de retries ou transições
    - **Valida: Requisitos 14.1, 14.2, 14.3, 14.4, 17.4**

- [ ] 6. Implementação dos nodes sequenciais iniciais
  - [ ] 6.1 Implementar validate_input em app/nodes/validate_input.py
    - Validar URL Git (HTTPS ou git://, formato válido de repositório)
    - Validar arquivos locais (extensão .md/.markdown, max 2MB, max 20 arquivos)
    - Rejeição parcial: aceitar válidos, rejeitar inválidos com motivo individual
    - Timeout: 10s para URLs, 3s para arquivos
    - Retornar InputValidationResult no estado
    - _Requisitos: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9_

  - [ ] 6.2 Implementar load_source em app/nodes/load_source.py
    - Carregar repo Git via git_tools (shallow clone, read-only, timeout 60s)
    - Carregar arquivos locais via file_tools (normalização UTF-8/LF)
    - Atualizar status no estado (iniciando, obtendo_arquivos, concluido)
    - Registrar erro com causa em caso de falha (rede, auth, timeout, URL)
    - _Requisitos: 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 3.1, 3.2, 3.3, 3.4, 3.5_

  - [ ] 6.3 Implementar discover_documents em app/nodes/discover_documents.py
    - Localizar README (nome contém "readme", case-insensitive, qualquer nível)
    - Localizar PRD (nome contém "prd", "product", "requirements", qualquer nível)
    - Localizar demais .md (raiz + 2 níveis de profundidade)
    - Excluir node_modules/, vendor/, .git/
    - Classificar tipo, registrar caminho e tamanho_bytes
    - Limitar a 50 documentos no total
    - Interromper se nenhum .md encontrado
    - _Requisitos: 4.1, 4.2, 4.3, 4.4, 4.5, 4.6_

  - [ ]* 6.4 Escrever testes de propriedade para nodes de entrada
    - **Propriedade 1: Validação de URL Git** — aceitar padrões HTTPS/git://, rejeitar formatos inválidos com mensagem específica
    - **Propriedade 2: Validação de Metadados de Arquivo** — aceitar sse extensão .md E tamanho ≤ 5MB
    - **Propriedade 3: Aceitação Parcial de Arquivos** — |válidos| + |rejeitados| = |total|, processamento com válidos
    - **Propriedade 4: Carregamento com Normalização** — conteúdo UTF-8 + LF, nome original preservado
    - **Propriedade 5: Descoberta e Classificação** — classificação única por arquivo, exclusão de dirs, limite 50
    - **Valida: Requisitos 1.1-1.9, 2.1-2.6, 3.1-3.5, 4.1-4.6**

- [ ] 7. Implementação dos analisadores paralelos
  - [ ] 7.1 Implementar analyze_quality em app/nodes/analyze_quality.py
    - Avaliar dimensões: clareza, estrutura, completude, qualidade de instruções, presença de exemplos
    - Produzir achados com todos os campos obrigatórios do schema Finding
    - Incluir evidência literal extraída do documento com referência de origem
    - Registrar pontos positivos com severity P3 e category "ponto_forte"
    - Se dimensão não avaliável: achado com evidence="insuficiente", sem conteúdo fictício
    - _Requisitos: 5.1, 5.2, 5.3, 5.4, 5.5_

  - [ ] 7.2 Implementar analyze_gaps em app/nodes/analyze_gaps.py
    - Identificar informações ausentes, seções incompletas, instruções irreproduziveis
    - Classificar como "ausência de informação" ou "informação incorreta"
    - Identificar requisitos sem critérios verificáveis
    - Reportar somente lacunas baseadas em evidências observáveis (sem inventar)
    - Retornar resultado vazio estruturado se nenhuma lacuna
    - _Requisitos: 6.1, 6.2, 6.3, 6.4, 6.5, 6.6_

  - [ ] 7.3 Implementar analyze_consistency em app/nodes/analyze_consistency.py
    - Comparar documentos: nomes divergentes, objetivos conflitantes, tecnologias inconsistentes
    - Identificar funcionalidades citadas em um doc e ausentes em outro
    - Evidência com referência a ambos documentos (nome do arquivo + trecho)
    - Se apenas 1 documento: verificar consistência interna
    - Retornar resultado vazio estruturado se nenhuma inconsistência
    - _Requisitos: 7.1, 7.2, 7.3, 7.4, 7.5_

  - [ ]* 7.4 Escrever testes de propriedade para analisadores
    - **Propriedade 7: Classificação de Lacunas** — campo SHALL conter exatamente "ausência de informação" ou "informação incorreta"
    - **Propriedade 8: Evidência Multi-Documento em Consistência** — achados de inconsistência referenciam ≥ 2 documentos
    - **Valida: Requisitos 6.3, 7.3**

- [ ] 8. Implementação dos nodes de consolidação e priorização
  - [ ] 8.1 Implementar consolidate_findings em app/nodes/consolidate_findings.py
    - Combinar achados das 3 análises em lista unificada
    - Detectar duplicatas (mesma categoria + título + evidência do mesmo doc)
    - Preservar achado com mais evidências distintas na deduplicação
    - Unificar achados duplicados concatenando evidências distintas
    - Normalizar categorias para conjunto fixo definido no schema
    - Descartar achados que falham validação Pydantic e registrar erro
    - _Requisitos: 9.1, 9.2, 9.3, 9.4, 9.5_

  - [ ] 8.2 Implementar prioritize_findings em app/nodes/prioritize_findings.py
    - Calcular score = impacto × criticidade × confiança (escala 1-5 cada fator)
    - Classificar: P0 (>75), P1 (51-75), P2 (26-50), P3 (1-25)
    - Ordenar por score decrescente (desempate numérico)
    - Incluir score, classificação e valores individuais em cada achado
    - Valor padrão 3 para fatores indeterminados, registrar fator estimado
    - _Requisitos: 10.1, 10.2, 10.3, 10.4, 10.5_

  - [ ] 8.3 Implementar validate_output em app/nodes/validate_output.py
    - Validar relatório contra schema Pydantic StructuredReport
    - Retry max 3 tentativas se inválido
    - Excluir achados com campos obrigatórios nulos/vazios
    - Se retry falha: resultado parcial + mensagem sobre campos/seções falhas
    - _Requisitos: 11.1, 11.2, 11.3, 11.4, 11.5_

  - [ ]* 8.4 Escrever testes de propriedade para consolidação e priorização
    - **Propriedade 9: Resiliência a Falhas Parciais** — consolidar resultados de nodes bem-sucedidos, registrar erros dos falhados
    - **Propriedade 10: Consolidação Preserva Achados Não-Duplicados** — achados únicos presentes com todos os campos
    - **Propriedade 11: Deduplicação e Unificação** — duplicatas unificadas preservando maior nº de evidências
    - **Propriedade 12: Cálculo e Classificação de Prioridade** — score = i×c×c, faixas P0-P3 corretas
    - **Propriedade 13: Ordenação por Prioridade Decrescente** — score[i] >= score[j] para i < j
    - **Propriedade 14: Validação de Saída com Campos Obrigatórios** — achados inválidos excluídos e registrados
    - **Valida: Requisitos 8.3, 9.1, 9.2, 9.5, 10.1, 10.2, 10.3, 10.4, 11.1, 11.4, 11.5**

- [ ] 9. Checkpoint — Verificar pipeline completo
  - Garantir que todos os testes passam, perguntar ao usuário se houver dúvidas.

- [ ] 10. Engenharia de Prompts
  - [ ] 10.1 Criar prompts documentados em docs/prompts/
    - Criar prompt de análise de qualidade (docs/prompts/quality_analysis.md)
    - Criar prompt de análise de lacunas (docs/prompts/gap_analysis.md)
    - Criar prompt de análise de consistência (docs/prompts/consistency_analysis.md)
    - Cada prompt com: objetivo, contexto, regras, restrições, formato de saída, exemplos
    - Delimitadores de segurança: SYSTEM RULES / UNTRUSTED DOCUMENT CONTENT / END UNTRUSTED DOCUMENT CONTENT
    - _Requisitos: 16.1, 16.2, 16.3, 16.4_

  - [ ]* 10.2 Escrever testes de segurança contra prompt injection
    - **Propriedade 21: Segurança de Delimitadores no Prompt** — conteúdo do documento encapsulado entre marcadores, delimitadores internos tratados como dados
    - Testar: redefinição de persona, escape de delimitadores, comandos ao modelo
    - Testar: documentos com strings imitando delimitadores do sistema
    - **Valida: Requisitos 16.1, 16.4**

- [ ] 11. Interface Gradio
  - [ ] 11.1 Implementar interface em app/ui/gradio_app.py
    - Seletor de tipo de fonte (Git / Arquivos Locais)
    - Campo URL (max 2048 caracteres) + campo branch opcional (quando Git selecionado)
    - Upload de arquivos (.md, max 20 arquivos, max 10 MB/arquivo) (quando Local selecionado)
    - Botão de análise (desabilitar durante execução)
    - Indicador de progresso com etapa atual
    - _Requisitos: 13.1, 13.2, 13.3, 13.4, 13.5_

  - [ ] 11.2 Implementar exibição de resultados na interface Gradio
    - Painel de resumo executivo (nota geral, pontos positivos, riscos, total de problemas)
    - Tabela de achados com filtros por severidade e prioridade
    - Seção de evidências e recomendações
    - Metadados da execução (run_id, duração, documentos analisados)
    - Mensagem de erro amigável com run_id e etapa (sem stack traces)
    - _Requisitos: 13.6, 13.7, 13.8, 12.4, 12.5_

  - [ ] 11.3 Integrar interface com o grafo LangGraph
    - Conectar botão de análise à execução do grafo via build_graph()
    - Atualizar progresso durante execução via callbacks
    - Tratar erros e exibir resultado parcial quando aplicável
    - _Requisitos: 13.4, 13.5, 13.6, 13.7, 17.2, 17.3_

- [ ] 12. Checkpoint — Verificar integração completa
  - Garantir que todos os testes passam, perguntar ao usuário se houver dúvidas.

- [ ] 13. Testes de integração e E2E
  - [ ]* 13.1 Escrever testes de integração para o fluxo LangGraph
    - Testar fluxo completo com mocks do modelo
    - Testar execução paralela dos 3 analisadores
    - Testar resiliência: 1 analisador falha, outros 2 produzem resultado
    - Testar limite de transições (max 50)
    - _Requisitos: 8.1, 8.2, 8.3, 8.4, 17.4_

  - [ ]* 13.2 Escrever testes E2E e de segurança
    - Testar cenário completo: arquivos locais .md → relatório estruturado
    - Testar cenário de erro: entrada inválida → mensagem amigável + run_id
    - Testes de segurança: URL inválida, arquivo > limite, prompt injection, documento malformado
    - _Requisitos: 1.2, 1.4, 16.2, 17.2_

- [ ] 14. CI Pipeline
  - [ ] 14.1 Criar configuração de CI (.github/workflows/ci.yml)
    - Etapas: checkout → instalar dependências → lint (ruff) → testes (pytest) → build/validação
    - Python 3.11+
    - Cobertura de testes com pytest-cov
    - Fail no pipeline se lint ou testes falharem
    - _Requisitos: 18.2, 18.4_

- [ ] 15. Checkpoint final — Validação completa
  - Garantir que todos os testes passam, perguntar ao usuário se houver dúvidas.

## Notes

- Tarefas marcadas com `*` são opcionais e podem ser puladas para um MVP mais rápido
- Cada tarefa referencia requisitos específicos para rastreabilidade
- Checkpoints garantem validação incremental
- Testes de propriedade validam propriedades universais de corretude definidas no design
- Testes unitários validam exemplos específicos e edge cases
- A linguagem de implementação é **Python 3.11+** conforme definido no design

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "1.2", "1.3"] },
    { "id": 1, "tasks": ["2.1", "2.2"] },
    { "id": 2, "tasks": ["2.3", "3.1", "3.3"] },
    { "id": 3, "tasks": ["3.2", "3.4", "3.5"] },
    { "id": 4, "tasks": ["3.6", "5.1"] },
    { "id": 5, "tasks": ["5.2", "5.3"] },
    { "id": 6, "tasks": ["6.1", "6.2", "6.3"] },
    { "id": 7, "tasks": ["6.4", "7.1", "7.2", "7.3"] },
    { "id": 8, "tasks": ["7.4", "8.1", "8.2", "8.3"] },
    { "id": 9, "tasks": ["8.4", "10.1"] },
    { "id": 10, "tasks": ["10.2", "11.1"] },
    { "id": 11, "tasks": ["11.2", "11.3"] },
    { "id": 12, "tasks": ["13.1", "13.2"] },
    { "id": 13, "tasks": ["14.1"] }
  ]
}
```
