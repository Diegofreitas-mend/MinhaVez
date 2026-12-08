# Guia de estudo do Minha Vez

Este guia explica o código do projeto na ordem em que vale a pena estudá-lo. Abra cada arquivo citado no VS Code enquanto lê.

## 1. Estrutura do projeto

```text
config/                     configurações (banco, servidor, assets)
  banco_local.exemplo.exs   modelo com usuário e senha do MySQL
lib/
  monitoria/                regras de negócio e banco de dados
    application.ex          processos iniciados com a aplicação (Repo, PubSub, Endpoint)
    repo.ex                 conexão com o MySQL (Ecto)
    fila.ex                 CONTEXTO: todas as operações da fila
    fila/atendimento.ex     SCHEMA e CHANGESETS
  monitoria_web/            parte web
    router.ex               rotas
    controllers/            PageController e template da página de regras
    live/fila_live.ex       LiveView da fila (escrita à mão)
    live/fila_live.html.heex  template da fila
    live/atendimento_live/  CRUD gerado por mix phx.gen.live
    components/             componentes HEEx (core_components é gerado;
                            atendimento_components é nosso)
priv/repo/migrations/       criação e alteração das tabelas
test/                       testes automatizados
```

**Código gerado pelo Phoenix** (não precisa ser decorado): `core_components.ex`, `layouts.ex` (exceto o cabeçalho), `endpoint.ex`, `error_*.ex`, `gettext.ex`, `repo.ex`, a maior parte de `config/` e `test/support/`.

**Código escrito para o projeto** (o que deve ser estudado): `fila.ex`, `atendimento.ex`, `fila_live.ex`, `fila_live.html.heex`, `atendimento_components.ex`, `page_controller.ex`, `regras.html.heex`, as migrations 2 e 3 e as adaptações em `atendimento_live/`.

## 2. Comandos que criaram o projeto

```bash
mix phx.new monitoria --database mysql
mix phx.gen.live Fila Atendimento atendimentos nome:string duvida:text
mix ecto.gen.migration adicionar_status_aos_atendimentos
mix ecto.gen.migration criar_controle_da_fila
```

O CRUD gerado foi traduzido para português. A página da fila (`FilaLive`) foi escrita à mão.

## 3. Fluxo de uma requisição

**Página comum (`GET /regras`):**

1. O navegador pede `/regras`.
2. O `Endpoint` recebe a requisição e entrega ao `Router`.
3. O `Router` passa pelo pipeline `:browser` e chama `PageController.regras/2`.
4. O controller busca as regras com `Fila.regras()` e chama `render(conn, :regras, regras: ...)`.
5. O template `regras.html.heex` recebe `@regras` e usa `:for` para criar um `<li>` por regra.

**Página LiveView (`/fila`):**

1. A primeira visita é uma requisição HTTP normal: `mount/3` roda e o HTML é enviado.
2. O JavaScript do LiveView abre um WebSocket e `mount/3` roda de novo, agora **conectado**.
3. A partir daí, cada aba tem um **processo Elixir** próprio no servidor, que guarda os assigns daquela aba.
4. Cliques e formulários viram eventos (`handle_event/3`). O servidor muda os assigns e envia ao navegador só o pedaço do HTML que mudou.

## 4. Ecto: schema, changeset, migration e contexto

**Migrations** (`priv/repo/migrations/`) criam a estrutura do banco:

| Migration | O que faz |
|---|---|
| `create_atendimentos` | Tabela `atendimentos` com `nome`, `duvida` e datas (gerada pelo `phx.gen.live`). |
| `adicionar_status_aos_atendimentos` | Coluna `status`, obrigatória, com padrão `"aguardando"`. |
| `criar_controle_da_fila` | Tabela `controle_fila` com uma única linha (id 1), usada como trava. Veja a seção 9. |

**Schema** (`atendimento.ex`) diz ao Elixir como é um registro: `%Atendimento{nome: ..., duvida: ..., status: ...}`.

**Changesets** validam os dados antes de ir para o banco:

```elixir
def changeset(atendimento, parametros) do
  atendimento
  |> cast(parametros, [:nome, :duvida])          # só aceita nome e dúvida
  |> update_change(:nome, &remover_espacos/1)    # tira espaços das pontas
  |> update_change(:duvida, &remover_espacos/1)
  |> validate_required([:nome, :duvida], message: "preencha este campo")
  |> validate_length(:nome, min: 2, message: "informe pelo menos 2 caracteres")
  |> validate_length(:nome, max: 60, message: "informe até 60 caracteres")
  |> validate_length(:duvida, max: 280, message: "informe até 280 caracteres")
end
```

- O `cast/3` com `[:nome, :duvida]` é o que **protege o status**: mesmo que alguém envie `status=concluido` pelo navegador, esse campo é descartado.
- `changeset_status/2` é outro changeset, usado **apenas pelo contexto**, que aceita somente `aguardando`, `em_atendimento` e `concluido` (`validate_inclusion`).

**Contexto** (`fila.ex`) é o único módulo que usa o `Repo`. A LiveView e o CRUD só chamam as funções dele.

| Função | O que faz |
|---|---|
| `regras/0` | Lista as três regras da monitoria. |
| `listar_atendimentos/0` | Busca todos os atendimentos em ordem de chegada. |
| `buscar_atendimento/1` | Aceita o id como número ou texto. Retorna `{:ok, atendimento}` ou `{:error, :nao_encontrado}`. |
| `consultar_fila/0` | Busca os atendimentos e chama `resumir_fila/1`. |
| `resumir_fila/1` | **Função pura**: separa quem está aguardando, quem está em atendimento, conta os totais e diz se é possível chamar o próximo. |
| `validar_atendimento/2` | Monta o changeset usado pelos formulários. |
| `criar_atendimento/1`, `atualizar_atendimento/2`, `excluir_atendimento/1` | CRUD. |
| `chamar_proximo/0` | Coloca o primeiro da fila em atendimento. |
| `concluir_atendimento/1` | Conclui o atendimento em andamento. |
| `inscrever/0` | Inscreve a aba no tópico `"fila"` do PubSub. |

Funções privadas (`defp`): `filtrar_por_status/2`, `buscar_em_andamento/0`, `buscar_primeiro_aguardando/0`, `mudar_status/2`, `em_ordem_de_chegada/1`, `alterar_fila/1`, `travar_fila/0` e `avisar_abas/1`.

## 5. Eventos da LiveView (`fila_live.ex`)

| Callback | Quando roda | O que faz |
|---|---|---|
| `mount/3` | Ao abrir a página (HTTP e depois WebSocket). | Se estiver conectado, chama `Fila.inscrever()`. Prepara título, regras, formulário vazio e a fila. |
| `handle_event("validar", ...)` | A cada digitação (`phx-change="validar"`). | Valida o formulário e mostra os erros. |
| `handle_event("entrar_na_fila", ...)` | Envio do formulário (`phx-submit`). | Chama `Fila.criar_atendimento/1`. Sucesso: limpa o formulário. Erro: mostra os erros. |
| `handle_event("chamar_proximo", ...)` | Botão **Chamar próximo** (`phx-click`). | Chama `Fila.chamar_proximo/0`. |
| `handle_event("concluir", %{"id" => id}, ...)` | Botão **Concluir** (`phx-click` + `phx-value-id`). | Chama `Fila.concluir_atendimento/1`. |
| `handle_event("excluir", %{"id" => id}, ...)` | Botão **Excluir** na tabela. | Chama `Fila.excluir_atendimento/1`. |
| `handle_info(:fila_atualizada, ...)` | Quando chega o aviso do PubSub. | Chama `carregar_fila/1`, que busca tudo de novo no banco. |
| `render/1` | Sempre que os assigns mudam. | Usa automaticamente o arquivo `fila_live.html.heex`. |

Repare que os eventos **não alteram a lista** da tela diretamente. Eles só chamam o contexto e mostram uma mensagem. Quem atualiza a lista é o `handle_info/2`, que roda em **todas** as abas, inclusive na que clicou.

`responder/3` transforma o resultado do contexto (`{:ok, _}` ou `{:error, motivo}`) em uma mensagem na tela, e `mensagem_de_erro/1` traduz cada motivo de erro para um texto.

## 6. Comunicação pelo PubSub

```text
Aba 1 clica "Chamar próximo"
   -> handle_event (processo da aba 1)
   -> Fila.chamar_proximo()           grava no MySQL
   -> avisar_abas/1                   Phoenix.PubSub.broadcast(..., "fila", :fila_atualizada)
   -> todas as abas inscritas recebem :fila_atualizada
   -> handle_info/2 em cada aba       busca a fila no banco e redesenha
```

- A inscrição acontece em `mount/3`, apenas quando `connected?(socket)` é verdadeiro (na primeira renderização HTTP ainda não existe o processo da aba).
- O aviso é enviado pelo **contexto**, e só depois que a transação deu certo. Assim, qualquer mudança (pela fila ou pelo CRUD) atualiza as abas de `/fila`.

## 7. Transições de status

```text
aguardando  --chamar_proximo-->  em_atendimento  --concluir_atendimento-->  concluido
```

- Todo atendimento novo começa como `aguardando` (padrão do schema e da coluna).
- `chamar_proximo/0` só funciona se **ninguém** estiver em atendimento e houver alguém aguardando.
- `concluir_atendimento/1` só funciona se aquele atendimento estiver `em_atendimento`.
- Qualquer outra tentativa devolve um erro: `:fila_vazia`, `:atendimento_em_andamento`, `:transicao_invalida` ou `:nao_encontrado`.
- O formulário nunca altera o status (veja o `cast/3` na seção 4).

## 8. Ordem de atendimento e posição

```elixir
defp em_ordem_de_chegada(consulta) do
  order_by(consulta, asc: :inserted_at, asc: :id)
end
```

Quem entrou primeiro (`inserted_at` menor) vem primeiro. Se dois entraram no mesmo segundo, o menor `id` desempata. A mesma função é usada na listagem e na escolha do próximo.

A posição é calculada no template com `Enum.with_index(@fila.aguardando, 1)`, que transforma `[ana, bruno]` em `[{ana, 1}, {bruno, 2}]`. O total de pessoas aguardando vem de `length(aguardando)` em `resumir_fila/1`.

## 9. Proteção contra operações simultâneas

Problema: dois monitores clicam em **Chamar próximo** ao mesmo tempo. Sem proteção, os dois poderiam ver "ninguém em atendimento" e chamar duas pessoas.

Solução: toda alteração passa por `alterar_fila/1`:

```elixir
defp alterar_fila(operacao) do
  Repo.transact(fn ->
    travar_fila()
    operacao.()
  end)
  |> avisar_abas()
end
```

1. `Repo.transact/1` abre uma transação no MySQL.
2. `travar_fila/0` executa `SELECT id FROM controle_fila WHERE id = 1 FOR UPDATE`. O `FOR UPDATE` trava essa linha até a transação terminar.
3. Se outra aba tentar alterar a fila nesse momento, ela **espera** a primeira terminar.
4. Quando a segunda finalmente lê o banco, já enxerga a mudança da primeira e recebe o erro `:atendimento_em_andamento`.

A tabela `controle_fila` existe só para ter uma linha fixa para travar, mesmo quando a tabela de atendimentos está vazia. O teste `test/monitoria/fila_concorrencia_test.exs` dispara duas chamadas em paralelo, com duas conexões diferentes ao MySQL, e confere que só uma deu certo.

## 10. Pattern matching e pipes no projeto

**Pipe (`|>`):** o resultado de uma função vira o primeiro argumento da próxima.

```elixir
Atendimento
|> where(status: "aguardando")
|> em_ordem_de_chegada()
|> limit(1)
|> Repo.one()
```

**Pattern matching em `case`** (escolher o próximo):

```elixir
case {buscar_em_andamento(), buscar_primeiro_aguardando()} do
  {nil, nil} -> {:error, :fila_vazia}
  {nil, proximo} -> mudar_status(proximo, "em_atendimento")
  {_atual, _proximo} -> {:error, :atendimento_em_andamento}
end
```

**Pattern matching dentro de uma struct** (concluir):

```elixir
{:ok, %Atendimento{status: "em_atendimento"} = atendimento} -> mudar_status(atendimento, "concluido")
```

**Várias cláusulas da mesma função**, escolhidas pelo formato do argumento:

```elixir
defp avisar_abas({:ok, _atendimento} = resultado), do: ...   # deu certo: avisa
defp avisar_abas({:error, _motivo} = erro), do: erro         # deu errado: não avisa
```

Outros exemplos: `buscar_atendimento/1` (texto ou número), `mensagem_de_erro/1` (um texto por motivo), `preparar_pagina/3` e `salvar/3` em `atendimento_live/form.ex` (uma cláusula para `:new` e outra para `:edit`).

**Imutabilidade:** nenhuma função altera o socket ou o changeset "no lugar". Cada `assign/3`, `put_flash/3` ou `validate_*` devolve um valor **novo**, por isso o resultado é sempre religado a uma variável ou passado adiante no pipe.

## 11. Perguntas para praticar

**O usuário pode mudar o status enviando `status=concluido` no formulário?**
Não. O `cast/3` só aceita `nome` e `duvida`; o resto é ignorado.

**Por que o botão Concluir envia o `id`?**
Para concluir exatamente o atendimento que aquela aba estava mostrando. Se ele já tiver sido concluído por outra aba, o contexto devolve `:transicao_invalida`.

**Por que o PubSub fica no contexto e não na LiveView?**
Porque mudanças podem vir da fila e do CRUD. Como os dois usam o contexto, o aviso sai sempre do mesmo lugar.

**Por que `resumir_fila/1` é uma função pura?**
Ela só recebe uma lista e devolve um mapa, sem acessar o banco. Isso facilita entender e testar (veja o teste "resumir_fila/1 separa os atendimentos sem acessar o banco").

**Qual a diferença entre a trava e o PubSub?**
A trava garante que o banco fique correto quando duas ações chegam juntas. O PubSub apenas avisa as abas para buscarem os dados de novo.

**Onde entram as aulas?**
Aula 1: rota, controller e HEEx (página de regras). Aula 2: gerador do CRUD, Ecto e consultas. Aula 3: migration de status e LiveView escrita à mão. Aula 4: PubSub e atualização entre abas. A trava com `FOR UPDATE` foi acrescentada para garantir que só uma pessoa seja atendida por vez.
