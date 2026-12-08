# Auditoria do Minha Vez

Esta auditoria registra as verificações executadas depois da revisão e simplificação do código (etapa 2 do [registro de uso de IA](registro-de-uso-de-ia.md)).

## Ambiente usado na verificação

Linux (Ubuntu 24.04), Elixir 1.19.5, Erlang/OTP 27, MySQL 8.0.46, Phoenix 1.8, LiveView 1.2 e Chromium (Playwright). As versões exatas das bibliotecas estão em `mix.lock`.

A execução no **Windows com PowerShell não foi verificada** nesta etapa. Os comandos do README são os mesmos em qualquer sistema (`mix iniciar` e `mix test`).

## Resultados

| Verificação | Resultado |
|---|---|
| `mix deps.get` | Dependências resolvidas. |
| `mix format --check-formatted` | Sem pendências. |
| `mix compile --warnings-as-errors` | Compilou sem avisos. |
| `mix phx.routes` | `/`, `/regras`, `/fila` e as quatro rotas do CRUD. |
| `mix assets.build` | CSS e JavaScript gerados. |
| `mix test` | **36 testes, 0 falhas** (repetido 4 vezes, com sementes diferentes). |
| `mix precommit` | Concluído sem erros. |
| `git diff --check` | Sem problemas de espaços. |
| `mix iniciar` sem `config/banco_local.exs` | Criou o arquivo a partir do exemplo e parou com a instrução para preencher a senha. |
| `mix iniciar` com banco vazio | Criou `monitoria_dev`, executou as três migrations, gerou os assets e iniciou o servidor na porta 4000. |
| Navegador com duas sessões | Validação, entrada na fila, posições, contador, chamada, conclusão, cadastro/visualização/edição/exclusão pelo CRUD e status forjado no formulário verificados. Cada ação apareceu na outra aba sem recarregar. |
| Telas | Página da fila conferida em largura de computador (1280 px) e de celular (390 px). |

## Requisitos funcionais

| Requisito | Situação | Onde está |
|---|---|---|
| RF01 — Página de regras | Atendido e testado | `PageController.regras/2` e `regras.html.heex` (com `:for`). Teste em `page_controller_test.exs`. |
| RF02 — CRUD | Atendido e testado | `atendimento_live/` (gerado por `mix phx.gen.live`). Testes em `atendimento_live_test.exs`. |
| RF03 — Validações | Atendido e testado | `Atendimento.changeset/2` e `changeset_status/2`. O `cast/3` ignora `status`. Testes em `fila_dominio_test.exs` e no navegador. |
| RF04 — Entrar na fila | Atendido e testado | Evento `"entrar_na_fila"` em `FilaLive`. Novo registro sempre começa `aguardando`. |
| RF05 — Exibir a fila | Atendido e testado | `Fila.resumir_fila/1` e `Enum.with_index/2` no template. Ordem por `inserted_at` e `id`. |
| RF06 — Chamar e concluir | Atendido e testado | `Fila.chamar_proximo/0` e `Fila.concluir_atendimento/1`, com trava `FOR UPDATE`. Teste de concorrência com duas conexões MySQL. |
| RF07 — Tempo real | Atendido e testado | `Fila.inscrever/0` no `mount/3`, `avisar_abas/1` no contexto e `handle_info/2` na `FilaLive`. Testado com duas LiveViews e duas sessões no navegador. |

## Observações

- A proteção contra operações simultâneas usa uma transação com `SELECT ... FOR UPDATE` na linha única da tabela `controle_fila`. Ela vale para as alterações feitas pelo contexto. Alterações feitas direto no banco (fora da aplicação) não passam por essa trava.
- O live reload (atualização automática do navegador ao salvar arquivos) depende de ferramentas do sistema operacional. Se não estiver disponível, a aplicação funciona normalmente; basta recarregar a página manualmente.
