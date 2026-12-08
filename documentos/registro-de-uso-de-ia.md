# Registro de uso de inteligência artificial

O trabalho foi feito com assistência de duas ferramentas de IA, em momentos diferentes. Este registro descreve o que cada uma fez.

## Etapa 1 — Construção inicial (ChatGPT Codex)

| Etapa | Participação registrada |
|---|---|
| Definição do trabalho | Diego forneceu o enunciado e indicou os quatro PDFs de Phoenix como referência. |
| Planejamento | O Codex leu as aulas, consultou a documentação oficial e propôs a arquitetura, o fluxo da fila e a estratégia de concorrência. |
| Identidade | Diego pediu outro nome. O Codex propôs **Minha Vez**. |
| Repositório | Diego criou o repositório e forneceu seu endereço. O Codex utilizou esse repositório para trabalhar a partir do histórico existente. |
| Código e verificação | O Codex executou os geradores exigidos, implementou as páginas, o domínio, o PubSub e os testes, e revisou os resultados da auditoria. |
| Material de apoio | O Codex escreveu o README, o guia de estudo, o roteiro de apresentação, este registro e a auditoria. |

## Etapa 2 — Revisão e simplificação (Claude Code, da Anthropic)

| Etapa | Participação registrada |
|---|---|
| Pedido | Diego pediu uma análise completa e uma refatoração para deixar o código no nível de um estudante do 4º semestre, mantendo os requisitos RF01 a RF07 e a interface. |
| Análise | O Claude Code leu os arquivos versionados, rodou a suíte original (35 testes aprovados) e identificou pontos de simplificação. |
| Código | Reorganizou o contexto `Monitoria.Fila` em funções menores (incluindo a função pura `resumir_fila/1`), simplificou a `FilaLive` e o formulário do CRUD, separou os componentes próprios em `atendimento_components.ex` e removeu recursos sem uso (e-mail/Swoosh, LiveDashboard, DNSCluster e telemetria). |
| Instalação | Trocou as variáveis de ambiente do MySQL pelo arquivo local `config/banco_local.exs` (ignorado pelo Git) e fez o `mix iniciar` criar esse arquivo na primeira execução. |
| Verificação | Executou formatação, compilação, rotas, build dos assets, testes e um roteiro no navegador (Chromium) com duas abas, em Linux com MySQL 8.0. |
| Documentação | Reescreveu o README e o guia de estudo e atualizou o roteiro, a auditoria e este registro. |

Este registro serve de referência para o preenchimento da declaração institucional de acordo com o uso real. A declaração oficial será preenchida pelo estudante.
