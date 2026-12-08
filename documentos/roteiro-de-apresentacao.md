# Roteiro de apresentação do Minha Vez

Duração prevista de **9 minutos e 30 segundos**. Ligue o MySQL, rode `mix iniciar`, use registros de demonstração e prepare duas abas em `/fila`.

| Tempo | Demonstração |
|---|---|
| 0:00 a 0:50 | Explique o objetivo. Estudantes registram a dúvida e acompanham a espera. Monitores chamam e concluem. |
| 0:50 a 1:35 | Mostre **Regras** na tela inicial. Abra `/regras` para demonstrar a rota e aponte `PageController.regras/2`, o assign `@regras` e o `:for` do HEEx. |
| 1:35 a 3:15 | Em **Atendimentos**, crie um registro fictício, abra os detalhes, edite a dúvida e exclua o registro. Mostre que o status aparece como informação. |
| 3:15 a 4:10 | Envie o formulário com nome de uma letra e dúvida vazia. Mostre as mensagens. Explique que o `cast/3` permite só nome e dúvida. |
| 4:10 a 5:50 | Coloque as duas abas lado a lado. Cadastre duas pessoas. Aponte as posições e o contador nas duas telas sem recarregá-las. |
| 5:50 a 7:00 | Chame a primeira pessoa na aba A. Mostre o atendimento ativo na B e o botão de chamada desabilitado. Conclua na B e verifique a atualização na A. |
| 7:00 a 8:30 | Abra `fila.ex` e `fila_live.ex`. Mostre onde a LiveView chama o contexto, a função pura `resumir_fila/1`, onde `alterar_fila/1` publica no PubSub e o que `handle_info/2` faz. Aponte `connected?/1` e o processo próprio de cada aba. |
| 8:30 a 9:30 | Explique o bloqueio de uma linha no MySQL e o teste com conexões distintas. Mostre a migration de controle e relembre a ordem `aguardando → em_atendimento → concluido`. |

## Perguntas de arguição

| Pergunta | Resposta |
|---|---|
| Por que a página de regras usa controller? | O Router envia `GET /regras` para `PageController.regras/2`, que prepara a lista para o template HEEx. A página exibe conteúdo estático. |
| Como o formulário impede a alteração de status? | Os changesets de cadastro e edição usam `cast/3` com `[:nome, :duvida]`. O contexto tem um caminho interno para mudar status, com as transições validadas. |
| Como o PubSub evita registros repetidos? | O evento de sucesso não acrescenta registros aos assigns. O PubSub sinaliza a mudança e cada aba consulta os dados confirmados uma vez por notificação. |
| Por que um clique simultâneo dá erro em uma das abas? | As transações usam o mesmo bloqueio. A segunda só lê após a primeira confirmar e encontra a vaga ocupada. |
| O que acontece se uma pessoa clicar em **Concluir** depois que outra já concluiu? | O `id` continua associado ao registro original. O contexto encontra um estado diferente de `em_atendimento` ou um registro removido e retorna um erro. |
| Onde está a prova de que duas chamadas funcionam com conexões distintas? | `FilaConcorrenciaTest` consulta `CONNECTION_ID()` nas duas tarefas, compara os identificadores e verifica o resultado persistido após a disputa. |
| Como o banco evoluiu? | A primeira migration veio do gerador do CRUD, a segunda acrescentou o status e a terceira preparou a linha de controle de concorrência. |
