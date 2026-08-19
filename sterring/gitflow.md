# GitFlow Steering

## Objetivo

Garantir consistência no fluxo de versionamento do projeto utilizando uma estratégia baseada em GitFlow, mantendo coerência entre branches, commits, Pull Requests, GitHub Project, testes e evidências do desenvolvimento.

O fluxo principal do projeto é:

```text
develop → feature/* → develop → main
```

Fluxos excepcionais de `release/*` e `hotfix/*` podem ser utilizados quando houver necessidade.

---

## Estrutura de Branches

### Main

- Contém apenas código estável e validado.
- Representa a versão oficial do projeto.
- Alterações devem chegar à `main` somente após validação em `develop`.
- A versão final e funcional do projeto deve permanecer na `main`.
- Após o prazo de entrega do projeto, o repositório não deve ser alterado.

### Develop

- Branch principal de desenvolvimento.
- Integra as features antes da promoção para `main`.
- Deve permanecer funcional sempre que possível.
- É a origem padrão das branches de feature.

### Feature

Padrão:

```text
feature/nome-da-feature
```

Exemplos específicos do projeto:

```text
feature/langgraph-agent
feature/document-loader
feature/readme-analysis
feature/prd-analysis
feature/consistency-analysis
feature/quality-score
feature/priority-analysis
feature/gradio-interface
feature/n8n-integration
feature/observability
feature/security
```

Regras:

- Criar sempre a partir de `develop`.
- Implementar uma alteração ou capacidade específica.
- Utilizar Pull Request para integração em `develop`.
- Relacionar a branch ao card correspondente do GitHub Project quando aplicável.
- Após a validação, realizar merge de volta para `develop`.

### Release

Padrão:

```text
release/x.y.z
```

Exemplo:

```text
release/1.0.0
```

Regras:

- É um fluxo opcional e excepcional.
- Deve ser criada a partir de `develop`.
- Destina-se exclusivamente à preparação, validação e ajustes finais de uma versão.
- Não deve receber novas funcionalidades.
- Após validação, pode ser integrada em `main` e sincronizada com `develop`.

O fluxo mínimo obrigatório do projeto permanece:

```text
develop → feature/* → develop → main
```

### Hotfix

Padrão:

```text
hotfix/descricao
```

Exemplo:

```text
hotfix/correcao-token-expirado
```

Regras:

- Utilizada somente para correções críticas na versão existente em `main`.
- Criada a partir de `main`.
- Deve possuir Pull Request e evidências de validação.
- Após validação, deve ser integrada em `main` e sincronizada com `develop`.

### Correções de bugs em desenvolvimento

Correções realizadas antes da versão final não devem criar uma categoria `bugfix/*` separada na v1.

Quando a correção estiver relacionada a uma feature em desenvolvimento, utilizar a própria branch de feature.

Exemplo:

```text
feature/quality-analysis
```

Commit:

```text
fix(analyzer): corrige detecção de lacunas
```

Regras:

- A branch deve ser criada a partir de `develop`.
- A correção deve retornar para `develop` por Pull Request.
- O tipo `fix` deve ser utilizado no Conventional Commit.
- Bugs críticos na versão presente em `main` devem utilizar `hotfix/*`.

---

## Convenção de Commits

Utilizar Conventional Commits.

Formato:

```text
tipo(escopo): descrição
```

Tipos permitidos:

- `feat`
- `fix`
- `refactor`
- `docs`
- `test`
- `chore`
- `perf`

Exemplos gerais:

```text
feat(auth): adiciona login com Google
fix(api): corrige timeout na autenticação
refactor(ui): simplifica componente de botão
docs(readme): atualiza instruções
```

Exemplos específicos do projeto:

```text
feat(agent): implementa fluxo de análise documental
feat(graph): adiciona análise de consistência
feat(gradio): adiciona interface de análise
feat(n8n): adiciona webhook de quality gate
feat(github): adiciona carregamento de repositório
fix(analyzer): corrige priorização de achados
test(agent): adiciona cenário de prompt injection
docs(readme): documenta arquitetura LangGraph
chore(ci): configura pipeline de testes
```

Regras:

- Mensagens devem ser claras, objetivas e representar a alteração realizada.
- Evitar commits genéricos como `update`, `changes`, `fixes` ou `ajustes`.
- Cada commit deve representar uma unidade coerente de trabalho.
- Não versionar credenciais, tokens, senhas, `.env` ou informações sensíveis.

---

## Pull Requests

Todo PR deve conter:

1. Objetivo da alteração.
2. Problema que está sendo resolvido.
3. Branch de origem.
4. Branch de destino.
5. Card do GitHub Project relacionado, quando aplicável.
6. Evidências da implementação.
7. Testes realizados.
8. Checklist de validação.

Checklist mínimo:

```text
- [ ] Testado localmente
- [ ] Testes automatizados passando
- [ ] Sem conflitos
- [ ] Segue Conventional Commits
- [ ] Documentação atualizada quando necessário
- [ ] Card do GitHub Project relacionado
- [ ] Evidências adicionadas quando aplicável
```

Regras:

- Features devem ter como destino `develop`.
- `main` não deve ser utilizada como destino direto de features.
- Releases e hotfixes são exceções previstas neste documento.
- O PR deve permitir compreender o motivo da alteração e como ela foi validada.
- Quando a alteração modificar comportamento, configuração ou arquitetura, a documentação correspondente deve ser avaliada e atualizada.

---

## Relação entre GitHub Project, Branches e PRs

O desenvolvimento deve manter coerência entre:

```text
GitHub Project
      ↓
Card
      ↓
Branch
      ↓
Commits
      ↓
Pull Request
      ↓
Testes / Evidências
      ↓
Merge
```

Cada alteração relevante deve estar associada a um card do GitHub Project.

Quando aplicável, o card deve estar relacionado a:

- branch;
- Pull Request;
- commits;
- testes;
- evidências;
- documentação.

O card deve refletir o estado real da atividade.

Fluxo recomendado:

```text
Backlog → A Fazer → Em Andamento → Em Revisão → Concluído
```

Quando houver impedimento:

```text
Em Andamento → Bloqueado → Em Andamento
```

O card não deve ser criado ou movimentado apenas ao final do desenvolvimento.

---

## GitHub Project

O quadro Kanban deve utilizar as seguintes colunas:

- Backlog
- A Fazer
- Em Andamento
- Bloqueado
- Em Revisão
- Concluído

As atividades devem representar o trabalho real do projeto.

Exemplos de cards:

- Definir problema e escopo.
- Definir arquitetura LangGraph.
- Implementar carregamento Git.
- Implementar upload de arquivos locais.
- Implementar análise de qualidade.
- Implementar análise de lacunas.
- Implementar análise de coerência.
- Implementar priorização.
- Implementar interface Gradio.
- Implementar integração n8n.
- Implementar segurança e prompt injection.
- Implementar observabilidade.
- Implementar testes.
- Configurar pipeline.
- Documentar prompts.
- Preparar evidências.
- Atualizar README.
- Preparar vídeo de demonstração.

---

## Regras para IA / Automação

Ao sugerir branches:

- Sempre respeitar a nomenclatura definida neste documento.
- Features devem partir de `develop`.
- Hotfixes devem partir de `main`.
- Não criar uma branch `bugfix/*` na v1.

Ao gerar commits:

- Utilizar Conventional Commits.
- O tipo do commit deve representar corretamente a natureza da alteração.
- Evitar mensagens genéricas.

Ao sugerir merges:

- Não sugerir merge direto de uma feature para `main`.
- Features devem seguir `feature/* → develop`.
- A promoção para `main` deve ocorrer após validação de `develop`.
- `release/*` e `hotfix/*` são exceções previstas neste documento.

Ao sugerir correções:

- Se o problema estiver em desenvolvimento, utilizar a feature branch correspondente e um commit `fix`.
- Se o problema for crítico na versão presente em `main`, utilizar `hotfix/*`.

Ao sugerir alterações no projeto:

- Relacionar a alteração a um card do GitHub Project quando aplicável.
- Sugerir testes para alterações de código.
- Sugerir atualização da documentação quando a alteração afetar comportamento, configuração ou arquitetura.
- Não sugerir versionamento de credenciais, tokens, senhas ou `.env`.

---

## Qualidade e Validação

Antes de integrar uma alteração em `develop`, verificar:

- Código executa corretamente.
- Testes relevantes foram executados.
- Não existem conflitos.
- Não foram adicionados segredos.
- Documentação foi atualizada quando necessário.
- Evidências foram registradas quando aplicável.
- O Pull Request está relacionado ao card correspondente.

Antes de promover `develop` para `main`, verificar:

- Fluxo principal da aplicação funcional.
- Cenários de uso validados.
- Testes relevantes passando.
- README atualizado.
- Evidências técnicas organizadas.
- Configuração de execução documentada.
- Pipeline validado.
- Observabilidade e segurança verificadas.
- Integração low-code/no-code validada quando aplicável.

---

## Entrega e Freeze do Repositório

Antes da entrega:

- A versão final deve estar integrada na `main`.
- A `main` deve conter uma versão funcional e validada.
- O README deve estar atualizado.
- Os testes devem estar executados.
- As evidências devem estar organizadas.
- Nenhuma credencial ou segredo deve estar versionado.
- O GitHub Project deve refletir a evolução real do projeto.
- Branches, commits e Pull Requests devem possuir histórico coerente.

Após o prazo oficial de entrega:

- Não realizar alterações no repositório.
- Não alterar a versão final da `main`.
- Preservar o histórico, evidências e artefatos utilizados na avaliação.

---

## Fluxo Resumido

### Desenvolvimento de uma funcionalidade

```text
develop
   ↓
feature/nome-da-feature
   ↓
desenvolvimento + commits
   ↓
testes
   ↓
Pull Request
   ↓
GitHub Project / Em Revisão
   ↓
review + evidências
   ↓
develop
```

### Promoção da versão final

```text
develop
   ↓
validação
   ↓
main
```

### Correção crítica em produção

```text
main
   ↓
hotfix/descricao
   ↓
testes + Pull Request
   ↓
main
   ↓
develop
```

### Release opcional

```text
develop
   ↓
release/x.y.z
   ↓
validação final
   ↓
main
   ↓
develop
```
