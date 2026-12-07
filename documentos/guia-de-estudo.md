# Guia de estudo do Minha Vez

## Localize cada responsabilidade

| Arquivo | O que estudar |
|---|---|
| `lib/monitoria/application.ex` | Inicialização do Repo, do PubSub e do Endpoint na supervisão. |
| `lib/monitoria/repo.ex` | Repo Ecto configurado com o adaptador MyXQL. |
| `lib/monitoria/fila.ex` | CRUD, leitura da fila, transações e notificações. |
| `lib/monitoria/fila/atendimento.ex` | Schema, valores padrão, filtragem dos parâmetros e validações. |
| `lib/monitoria_web/router.ex` | Rotas do controller e das LiveViews. |
| `lib/monitoria_web/controllers/page_controller.ex` | Assigns enviados pelo controller ao template HEEx de regras. |
| `lib/monitoria_web/live/fila_live.ex` | Carrega os dados e recebe os eventos do navegador e do PubSub. |
| `lib/monitoria_web/live/fila_live.html.heex` | Mostra os dados e liga os botões aos eventos da LiveView. |
| `lib/monitoria_web/live/atendimento_live/` | Listagem, formulário e detalhes gerados para o CRUD. |
| `priv/repo/migrations/` | Criação de `atendimentos`, adição de `status` e criação da linha de controle. |
| `test/` | Testes de navegação, domínio, duas LiveViews e operações concorrentes. |

## Da requisição ao HTML

Quando o navegador faz `GET /regras`, o Endpoint recebe a requisição. O Router a envia ao pipeline `:browser`, que prepara a conexão e o layout. Depois chama `PageController.regras/2`. O controller passa `regras` para `render/3`. O Phoenix encontra o template incorporado por `PageHTML`, que lê `@regras`. O atributo `:for` gera um elemento `li` para cada item.

A primeira visita a `/fila` também passa pelo pipeline e produz HTML. O JavaScript padrão do LiveView abre a conexão com o servidor. A montagem conectada inicia o processo que mantém os assigns daquela aba e troca eventos e diferenças de HTML com ela. Cada aba tem uma conexão e um processo próprios, por isso pode manter o texto do seu formulário enquanto os dados compartilhados mudam.

## Ecto e o contexto

**Schema.** A struct `%Atendimento{}` representa um registro de `atendimentos`. Em Elixir, `duvida` é uma string. A migration define a coluna como `TEXT` no MySQL.

**Migrations.** São alterações de estrutura versionadas. O gerador criou a primeira migration e depois `mix ecto.gen.migration` criou os arquivos complementares. O MySQL registra quais versões já foram aplicadas. O padrão da coluna `status` atende registros existentes na hora da migração. A linha de `controle_fila` pertence à estrutura do banco e é incluída pela migration.

**Changesets.** `Atendimento.changeset/2` filtra os parâmetros com `cast/3`, limpa espaços nas extremidades e valida nome, dúvida e presença de status. A lista de campos permitidos por `cast/3` é a proteção contra o envio de `status` ou `id` pelo formulário. O contexto chama `changeset_status/2` para gravar uma transição, com validação dos estados aceitos.

| Função do contexto | Papel |
|---|---|
| `listar_atendimentos/0` | Carrega os registros para o CRUD. |
| `buscar_atendimento/1` | Aceita o identificador numérico ou o texto da rota. Retorna o registro ou um erro tratável. |
| `validar_atendimento/2` | Produz o changeset usado como formulário, com parâmetros opcionais. |
| `criar_atendimento/1` | Valida e cadastra um atendimento em espera. |
| `atualizar_atendimento/2` e `excluir_atendimento/1` | Buscam o estado atual dentro da transação e alteram o registro existente. |
| `consultar_fila/0` e `consultar_fila/1` | Separam os registros por status e calculam os indicadores. A tela passa a lista que já buscou para a tabela. |
| `chamar_proximo/0` e `concluir_atendimento/1` | Controlam as transições permitidas e retornam erros quando o estado mudou ou a ação é inválida. |
| `inscrever/0` | Inscreve o processo chamador no tópico `fila`. |
| `gravar_status/2` | Valida e grava o novo status escolhido pelo contexto. |
| `alterar_fila/1` e `transmitir/1` | Executam a escrita com o bloqueio e publicam depois do sucesso da transação. |

A LiveView chama `Monitoria.Fila` como API da aplicação. Isso permite compartilhar as regras com o CRUD e testá-las diretamente, usando o mesmo acesso ao banco em todos os fluxos.

## LiveView e PubSub

| Função | Quando é chamada | O que faz em `FilaLive` |
|---|---|---|
| `mount/3` | Na renderização HTTP e na montagem conectada. | Prepara o formulário, consulta a fila e inscreve o processo conectado no tópico. |
| `handle_event/3` | Quando o navegador envia um evento. | Valida o formulário ou solicita ao contexto a inscrição, chamada ou conclusão. |
| `handle_info/2` | Quando chega uma mensagem Elixir ao processo. | Ao receber `:fila_atualizada`, chama `atualizar_fila/1` para recarregar os assigns. |
| `render/1` | Na renderização inicial e conforme os assigns mudam. | O Phoenix usa o arquivo `fila_live.html.heex` para desenhar o formulário, a lista e os botões. |

`connected?/1` distingue a montagem do processo conectado da renderização inicial HTTP. Depois de confirmar a escrita, o contexto usa `Phoenix.PubSub.broadcast/3`. A mesma mensagem chega a todas as abas assinantes, inclusive à aba de origem. Os eventos tratam o formulário e as mensagens da interface. A atualização compartilhada ocorre em `handle_info/2`, por consulta ao banco. Assim, uma inscrição gera um único registro visível por aba.

`formulario_vazio/0` prepara um changeset novo e o converte com `to_form/1`. `informar_resultado/3` e `mensagem_erro/1` exibem mensagens a partir dos retornos do contexto. No CRUD, os eventos de validar, salvar e excluir também usam a API do contexto.

## Ordem, transições e concorrência

O MySQL ordena por data de criação e, dentro do mesmo horário, por `id`. `Enum.with_index/2` transforma a ordem da lista nas posições renderizadas pela LiveView. Ao chamar, o contexto confirma que a vaga está livre e seleciona o primeiro registro em espera. Ao concluir, o contexto só aceita um registro em andamento.

Se duas abas enviarem o mesmo comando quase juntas, as transações disputam a mesma linha da tabela `controle_fila`. Quem obtém o bloqueio primeiro lê e atualiza o estado. Quem espera só lê depois da liberação do bloqueio e vê a alteração confirmada. Para testar, `FilaConcorrenciaTest` sincroniza duas tarefas com conexões MySQL distintas e verifica o banco após os retornos.

O bloqueio vale para as escritas feitas pelo contexto. Se for necessário corrigir dados manualmente no banco, a manutenção precisa respeitar a mesma regra de um atendimento em andamento.

## Pipes e pattern matching

No schema, `atendimento |> cast(parametros, [:nome, :duvida]) |> validate_required(...)` passa o resultado de uma função como o primeiro argumento da próxima. Cada passo devolve um novo changeset.

Na conclusão, `{:ok, %Atendimento{status: "em_atendimento"} = atendimento}` casa apenas com um atendimento ativo. As outras cláusulas distinguem registro em estado diferente e erro de busca. Em `transmitir/1`, a cláusula de sucesso publica a mensagem, e a de erro devolve o retorno original.

## Perguntas para praticar

**O usuário pode enviar `status=concluido` manualmente?**

Ele pode incluir o parâmetro. O changeset recebe o mapa e filtra as chaves pelo `cast/3`, que só permite nome e dúvida.

**Por que usar `id` para concluir?**

O clique se refere ao registro que aquela aba mostrava. Se outro monitor concluir esse registro e chamar outra pessoa, o clique atrasado continua apontando para o registro anterior.

**O que garante a posição em caso de empate?**

O SQL ordena por `inserted_at` e por `id`, ambos crescentes. A enumeração visual segue essa ordem.

**Por que o PubSub fica no contexto?**

A mudança pode vir da fila ou do CRUD. Ambos usam as mesmas funções de escrita e obtêm a mesma publicação após a confirmação.

**Qual o papel do bloqueio e do PubSub?**

O MySQL mantém as escritas consistentes por meio da transação e da trava. O PubSub avisa as abas para consultarem o estado persistido.

**Onde entram as aulas?**

A Aula 1 orienta página de regras, rota, controller e HEEx. A Aula 2 orienta o gerador do CRUD, Ecto e consultas. A Aula 3 orienta a migration complementar e a LiveView escrita à mão. A Aula 4 orienta inscrição, transmissão e mensagens por aba. A transação com bloqueio de linha foi acrescentada para garantir a concorrência exigida pelo projeto.
