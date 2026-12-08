# Minha Vez

Aplicação web para organizar a **fila de atendimento da monitoria acadêmica**.

- O aluno entra na fila informando o **nome** e a **dúvida**.
- O monitor clica em **Chamar próximo** e, depois, em **Concluir**.
- Todas as abas abertas em `/fila` se atualizam sozinhas, em tempo real (Phoenix LiveView + Phoenix.PubSub).

Projeto feito com Phoenix 1.8 e MySQL. O projeto Phoenix se chama `monitoria` (módulos `Monitoria` e `MonitoriaWeb`).

## 1. O que instalar

| Programa | Versão | Observação |
|---|---|---|
| Erlang/OTP | 26 ou mais recente | Já vem junto com o instalador do Elixir para Windows. |
| Elixir | 1.19 ou mais recente | Confira com `elixir --version`. |
| MySQL Server | 8.x | Anote a senha do usuário `root` definida na instalação. |
| Git e VS Code | qualquer versão recente | Use o terminal **PowerShell** do VS Code. |

Na primeira vez que usar o Elixir no computador, rode:

```powershell
mix local.hex --force
```

```powershell
mix local.rebar --force
```

## 2. Primeira execução

Abra no VS Code a pasta que contém o arquivo `mix.exs`, verifique se o serviço do MySQL está ligado e rode:

```powershell
mix iniciar
```

Na primeira vez, o comando cria o arquivo `config/banco_local.exs` e para com um aviso. Abra esse arquivo e coloque o usuário e a senha do **seu** MySQL:

```elixir
config :monitoria, Monitoria.Repo,
  username: "root",
  password: "coloque_sua_senha_aqui",
  hostname: "localhost",
  port: 3306
```

Salve e rode `mix iniciar` de novo. Agora ele:

1. baixa as dependências (`deps.get`);
2. cria o banco `monitoria_dev` e executa as migrations (`ecto.create` e `ecto.migrate`);
3. baixa e prepara o Tailwind e o esbuild e gera o CSS e o JavaScript;
4. inicia o servidor.

Quando aparecer `Access MonitoriaWeb.Endpoint at http://localhost:4000`, abra <http://localhost:4000>. Para parar o servidor, pressione **Ctrl+C** no terminal (e confirme, se ele perguntar).

> O arquivo `config/banco_local.exs` está no `.gitignore`: a sua senha fica só no seu computador. O modelo versionado é `config/banco_local.exemplo.exs`.

## 3. Próximas execuções

É o mesmo comando:

```powershell
mix iniciar
```

Como tudo já está pronto, as etapas de preparação terminam rápido e o servidor sobe. Se preferir, `mix phx.server` apenas inicia o servidor.

## 4. Páginas

| Endereço | O que tem |
|---|---|
| <http://localhost:4000/fila> | Página principal: resumo, formulário para entrar na fila, atendimento em andamento, lista de espera, regras e tabela de atendimentos. |
| <http://localhost:4000/regras> | Regras da monitoria (controller + template HEEx). |
| <http://localhost:4000/atendimentos> | CRUD gerado pelo `mix phx.gen.live`: listar, cadastrar, ver, editar e excluir. |

O endereço `/` redireciona para `/fila`.

**Para ver o tempo real:** abra `/fila` em duas abas lado a lado, entre na fila em uma delas e veja a outra se atualizar.

## 5. Testes

```powershell
mix test
```

O comando cria e migra o banco `monitoria_test` (usando o mesmo `config/banco_local.exs`) e roda todos os testes.

## 6. Problemas comuns

| Mensagem ou sintoma | Solução |
|---|---|
| `mix` ou `elixir` não é reconhecido | Reinstale o Elixir marcando a opção de adicionar ao PATH e abra um **novo** terminal. |
| `You're trying to run :monitoria on Elixir v1.x` | Atualize o Elixir para a versão 1.19 ou mais recente. |
| `Access denied for user` | Usuário ou senha errados em `config/banco_local.exs`. Corrija e rode de novo. |
| `connection refused` ou `econnrefused` | O MySQL está desligado. No Windows, abra **Serviços** (`services.msc`) e inicie o serviço **MySQL80**. Confira também a porta em `config/banco_local.exs`. |
| `Unknown database` ou tabela não existe | Rode `mix ecto.create` e depois `mix ecto.migrate`. |
| A página abre sem estilos ou os botões não respondem | Rode `mix assets.setup` e `mix assets.build` e recarregue a página. |
| Porta 4000 ocupada | Feche o outro servidor ou rode `$env:PORT = "4001"` e depois `mix phx.server`, acessando <http://localhost:4001>. |
| Erro ao compilar `lazy_html` (só nos testes) | Essa biblioteca baixa um arquivo pronto da internet. Confira a conexão e rode `mix test` de novo. |

Se quiser usar um usuário próprio em vez do `root`, crie-o no MySQL (como administrador) e coloque os dados em `config/banco_local.exs`:

```sql
CREATE USER 'monitoria'@'localhost' IDENTIFIED BY 'escolha_uma_senha';
GRANT ALL PRIVILEGES ON monitoria_dev.* TO 'monitoria'@'localhost';
GRANT ALL PRIVILEGES ON monitoria_test.* TO 'monitoria'@'localhost';
```

## 7. Por onde começar a ler o código

1. `lib/monitoria_web/router.ex`: quais páginas existem.
2. `lib/monitoria_web/live/fila_live.html.heex`: a tela da fila e os eventos `phx-*`.
3. `lib/monitoria_web/live/fila_live.ex`: `mount/3`, `handle_event/3` e `handle_info/2`.
4. `lib/monitoria/fila.ex`: as regras da fila, o acesso ao banco e o aviso pelo PubSub.
5. `lib/monitoria/fila/atendimento.ex`: o schema e as validações.

O passo a passo completo está no [guia de estudo](documentos/guia-de-estudo.md).

## Documentos

- [Guia de estudo](documentos/guia-de-estudo.md): explicação de cada parte do código.
- [Roteiro de apresentação](documentos/roteiro-de-apresentacao.md): demonstração em cerca de 10 minutos.
- [Registro de uso de IA](documentos/registro-de-uso-de-ia.md).
- [Auditoria](documentos/auditoria.md): verificações executadas e situação dos requisitos.
