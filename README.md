# Minha Vez

Minha Vez organiza a fila de atendimento de uma monitoria acadêmica. A pessoa registra o nome e a dúvida, acompanha a posição e pode ver quem está em atendimento. O monitor chama a próxima pessoa e conclui o atendimento. A fila se atualiza nas abas abertas por meio de Phoenix LiveView e Phoenix.PubSub.

O projeto Phoenix se chama `monitoria`, com os módulos `Monitoria` e `MonitoriaWeb`.

## Pré-requisitos

- Elixir 1.19 e Erlang/OTP 27 ou 28, com o Mix disponível no terminal.
- MySQL Community Server 8.4 em execução.
- Git e um navegador moderno.
- Acesso ao Hex e ao GitHub para baixar as dependências e os binários dos assets.

No Windows, use o [instalador do Elixir](https://elixir-lang.org/install.html#windows) ou o método indicado na página oficial. Instale o [MySQL Community Server](https://dev.mysql.com/downloads/mysql/) e inicie o serviço. Abra um novo PowerShell e confirme a instalação.

```powershell
elixir --version
mix --version
git --version
```

A aplicação já contém as dependências do Phoenix declaradas em `mix.exs`. Instale Hex e Rebar para compilar o projeto. A instalação global do gerador Phoenix é útil para repetir os comandos de geração, mas é opcional para rodar o código entregue.

```powershell
mix local.hex --force
mix local.rebar --force
mix archive.install hex phx_new 1.8.17
```

## Configurar o MySQL

Os bancos padrão são `monitoria_dev` e `monitoria_test`. Use uma conta local com acesso apenas a esses dois bancos. Como administrador do MySQL, execute os comandos abaixo, substituindo `SENHA_LOCAL_DE_EXEMPLO` por uma senha escolhida por você.

```sql
CREATE USER 'monitoria'@'localhost' IDENTIFIED BY 'SENHA_LOCAL_DE_EXEMPLO';
GRANT ALL PRIVILEGES ON monitoria_dev.* TO 'monitoria'@'localhost';
GRANT ALL PRIVILEGES ON monitoria_test.* TO 'monitoria'@'localhost';
```

Configure a conta no mesmo PowerShell em que executará o Mix. `Read-Host -MaskInput` funciona no PowerShell 7 e permite digitar a senha sem incluí-la no comando.

```powershell
$env:MYSQL_HOST = "127.0.0.1"
$env:MYSQL_PORT = "3306"
$env:MYSQL_USER = "monitoria"
$env:MYSQL_PASSWORD = Read-Host -MaskInput "Senha do MySQL"
```

No Bash, os equivalentes são `export MYSQL_HOST=127.0.0.1 MYSQL_PORT=3306 MYSQL_USER=monitoria` e `read -rs -p "Senha do MySQL: " MYSQL_PASSWORD`, seguido de `export MYSQL_PASSWORD`. Em versões antigas do PowerShell, use PowerShell 7 ou defina a variável de ambiente no sistema para a sua sessão.

## Instalar e executar

Entre na pasta que contém `mix.exs`. Se estiver usando o ZIP, essa pasta é `codigo/`.

```powershell
mix deps.get
mix ecto.create
mix ecto.migrate
mix assets.setup
mix assets.build
mix phx.server
```

| Página | Endereço local | Ações |
|---|---|---|
| Fila | [localhost:4000/fila](http://localhost:4000/fila) | Entrar na fila, chamar e concluir, consultar as regras e gerenciar atendimentos na tela inicial. |
| Regras | [localhost:4000/regras](http://localhost:4000/regras) | Ler as três orientações da monitoria. |
| Atendimentos | [localhost:4000/atendimentos](http://localhost:4000/atendimentos) | Listar, cadastrar, visualizar, editar e excluir atendimentos. |

A raiz redireciona para a fila. Abra duas abas em `/fila` e registre um atendimento em uma delas para observar a atualização na outra. Um cadastro feito pelo CRUD também entra na fila. Uma exclusão do atendimento em andamento libera a vaga para a próxima chamada. A aplicação foi preparada para uso local, com as ações de monitoria disponíveis nas duas páginas, sem autenticação.

## Tecnologia e arquitetura

- **Phoenix 1.8 e HEEx** definem rotas, templates e o layout compartilhado. Tailwind CSS 4 e daisyUI 5 cuidam dos estilos. O servidor HTTP padrão é Bandit.
- **Elixir, BEAM, Mix e ExUnit** executam a aplicação, gerenciam o projeto e rodam os testes.
- **Ecto e MyXQL** conectam o aplicativo ao MySQL. `Monitoria.Fila` concentra as regras e as operações de banco. `Monitoria.Fila.Atendimento` define a tabela e a validação de dados.
- **Phoenix.LiveView** mantém os formulários e a interface. `MonitoriaWeb.FilaLive` consulta o contexto e encaminha os eventos de cada aba. `MonitoriaWeb.PageController` atende a página de regras via HTTP.
- **Phoenix.PubSub** distribui `:fila_atualizada`. Apenas a LiveView conectada se inscreve no tópico `fila`. A notificação é disparada pelo contexto depois do commit. Cada aba lê o estado atual no banco e renderiza com os novos assigns.

As dependências resolvidas ficam no `mix.lock`. Os comandos de origem foram `mix phx.new monitoria --database mysql` e `mix phx.gen.live Fila Atendimento atendimentos nome:string duvida:text`. O CRUD foi adaptado para português e a página da fila foi escrita manualmente.

### Ordenação e transições

A consulta ordena a fila por `inserted_at` e, em caso de empate, por `id`. O status começa em `aguardando`. As transições permitidas são `aguardando → em_atendimento → concluido`. O formulário autoriza apenas `nome` e `duvida` no changeset. Os dados de demonstração podem ser removidos pelo CRUD.

As escritas adquirem `SELECT ... FOR UPDATE` na linha de chave `1` de `controle_fila`. Essa linha, criada na terceira migration, permite iniciar a transação mesmo sem atendimentos cadastrados. Cada operação lê o estado e aplica a alteração enquanto possui o bloqueio. O próximo clique simultâneo espera, relê o estado confirmado e só prossegue se a operação ainda for válida.

## Testes e revisão

```powershell
mix format --check-formatted
mix compile --warnings-as-errors
mix test
mix phx.routes
```

`mix test` cria e migra o banco de teste antes de rodar a suíte. Os testes funcionais usam o SQL Sandbox. Os testes concorrentes rodam em série em relação ao restante da suíte, com duas conexões MySQL independentes e dados confirmados no banco de teste, removidos após cada teste.

## Se algo der errado

| Sintoma | Como resolver |
|---|---|
| `mix` ou `elixir` não encontrado | Confira o PATH e abra um novo terminal após a instalação. |
| MySQL recusa a conexão | Confira se o serviço está em execução e se `MYSQL_HOST` e `MYSQL_PORT` correspondem à configuração do serviço. |
| `Access denied` | Confira a conta, a senha e as permissões para os bancos de desenvolvimento e teste. Redefina as variáveis no terminal usado para executar o Mix. |
| Tabelas ausentes | Rode `mix ecto.create` e `mix ecto.migrate` no diretório do projeto. |
| Falha ao compilar `lazy_html` nos testes | Confira a mensagem de download do binário nativo. Se precisar compilar a partir do fonte, use a cadeia de compilação C/C++ disponível para seu sistema ou execute o projeto em WSL2 com o ambiente Elixir configurado nele. |
| Página sem estilos ou botões sem reação | Rode `mix deps.get`, `mix assets.setup` e `mix assets.build`. Acesse o servidor pelo endereço e porta indicados pelo Mix. |
| Porta 4000 ocupada | Defina `$env:PORT = "4001"` no PowerShell e ajuste a porta no navegador. |

## Material de apoio

O [guia de estudo](documentos/guia-de-estudo.md), o [roteiro de apresentação](documentos/roteiro-de-apresentacao.md), o [registro de uso de IA](documentos/registro-de-uso-de-ia.md) e a [auditoria](documentos/auditoria.md) acompanham o projeto. No ZIP, a pasta `documentos/` fica ao lado de `codigo/`.

## Publicar a partir do ZIP

O arquivo `documentos/historico.bundle` do ZIP contém o histórico Git do projeto, incluindo o commit inicial. Extraia o ZIP, confirme que o repositório do GitHub está privado e abra o PowerShell na pasta extraída.

```powershell
git clone --branch main .\documentos\historico.bundle MinhaVez
git -C MinhaVez remote set-url origin https://github.com/Diegofreitas-mend/MinhaVez.git
git -C MinhaVez fetch origin
git -C MinhaVez log --oneline origin/main..main
git -C MinhaVez push origin main
```

O histórico exibido permite revisar os commits antes do envio. Se o Git informar que a branch remota avançou, revise e integre os novos commits antes de tentar novamente. O Git pode pedir autenticação para acessar o repositório privado.
