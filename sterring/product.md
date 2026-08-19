# Product Specification — Agente de Avaliação de Documentação Técnica

## 1. Visão do produto

O projeto consiste em um agente de IA capaz de avaliar documentação técnica de software a partir de um repositório GitHub/Git ou de arquivos locais.

A solução analisa principalmente `README.md` e documentos de requisitos/produto, como `PRD.md`, identificando:

- qualidade e completude;
- lacunas de informação;
- inconsistências e contradições;
- problemas de clareza e estrutura;
- ausência de informações necessárias para execução, manutenção ou entendimento;
- prioridades de melhoria;
- recomendações práticas para evolução da documentação.

A aplicação terá uma interface web em Gradio e utilizará LangGraph para orquestrar o fluxo de análise.

## 2. Problema

Documentações de software frequentemente ficam desatualizadas, incompletas ou inconsistentes com o projeto. Revisões manuais são demoradas e dependem muito da experiência de quem avalia.

O produto busca transformar essa revisão em uma análise estruturada, reproduzível e orientada a evidências, sem substituir a decisão humana.

## 3. Público-alvo

- Desenvolvedores;
- Tech leads;
- Arquitetos de software;
- Product owners;
- Analistas de QA;
- Equipes que mantêm projetos open source ou internos;
- Pessoas responsáveis por revisar README, PRD e documentação técnica.

## 4. Objetivo

Receber uma fonte de documentação, executar uma análise em múltiplas etapas e apresentar um diagnóstico estruturado que permita ao usuário saber:

1. o que está bom;
2. o que está ausente;
3. o que está incoerente;
4. o que deve ser corrigido primeiro;
5. como melhorar cada ponto identificado.

## 5. Entradas

A aplicação deverá aceitar:

### Fonte Git

- URL de um repositório Git/GitHub;
- branch ou referência configurável, quando aplicável.

### Arquivos locais

- `README.md`;
- `PRD.md`;
- arquivos Markdown relacionados;
- outros arquivos textuais suportados pela aplicação.

A aplicação deverá informar claramente quais arquivos foram encontrados e analisados.

## 6. Saída

O resultado deverá ser estruturado e conter, no mínimo:

### Resumo executivo

- nota ou avaliação geral;
- principais pontos positivos;
- principais riscos;
- quantidade de problemas encontrados.

### Avaliação por dimensão

- completude;
- clareza;
- consistência;
- estrutura;
- executabilidade/reprodutibilidade;
- alinhamento entre README e PRD;
- qualidade das instruções;
- riscos e lacunas.

### Achados

Cada achado deve conter:

- identificador;
- categoria;
- severidade;
- evidência;
- explicação;
- impacto;
- recomendação;
- prioridade.

### Priorização

Prioridade sugerida:

- **P0 — Crítico:** impede entendimento, execução ou gera risco elevado;
- **P1 — Alto:** problema importante que deve ser corrigido rapidamente;
- **P2 — Médio:** melhoria relevante;
- **P3 — Baixo:** melhoria de qualidade ou conveniência.

## 7. Fluxo funcional

1. Usuário seleciona Git ou arquivos locais.
2. Aplicação valida a entrada.
3. Fonte é carregada e normalizada.
4. Documentos relevantes são identificados.
5. Conteúdo é dividido em unidades analisáveis.
6. Agente analisa qualidade e completude.
7. Agente identifica lacunas.
8. Agente verifica coerência entre documentos.
9. Agente consolida os achados.
10. Sistema calcula/prioriza os problemas.
11. Resultado estruturado é apresentado no Gradio.
12. Execução gera evidências de observabilidade.

## 8. Cenários obrigatórios

### Cenário 1 — Fluxo principal

Usuário fornece um repositório ou conjunto de documentos válidos.

Resultado esperado:

- documentos encontrados;
- análise concluída;
- avaliação estruturada;
- problemas priorizados;
- recomendações geradas.

### Cenário 2 — Risco/exceção

Usuário fornece documentação incompleta, inconsistente ou uma entrada não confiável.

Resultado esperado:

- sistema identifica a condição;
- não inventa informações ausentes;
- registra a falha ou lacuna;
- informa claramente as evidências utilizadas;
- impede que conteúdo externo altere as regras do sistema.

## 9. Critérios de sucesso

O produto será considerado funcional quando:

- analisar uma fonte Git ou arquivos locais;
- produzir saída estruturada;
- identificar lacunas reais;
- detectar pelo menos uma inconsistência quando existente;
- priorizar melhorias;
- apresentar evidências que sustentem os achados;
- tratar entradas inválidas e falhas;
- permitir reprodução do fluxo.

## 10. Fora de escopo

Na primeira versão:

- correção automática do repositório;
- criação automática de commits;
- alteração automática de README/PRD;
- execução de código arbitrário do repositório;
- execução de comandos destrutivos;
- aprovação automática de mudanças;
- garantia de que a documentação representa integralmente o código-fonte.

## 11. Princípios do produto

- Evidência antes de opinião.
- Não inventar informação ausente.
- Separar fatos, inferências e recomendações.
- Priorizar impacto sobre quantidade de achados.
- Manter o humano no controle.
- Tornar as decisões do agente rastreáveis.
