import Config

# Dados de acesso ao MySQL da SUA máquina.
#
# 1. Copie este arquivo para config/banco_local.exs
#    (o `mix iniciar` faz essa cópia sozinho na primeira vez).
# 2. Troque a senha abaixo pela senha do seu MySQL.
#
# O arquivo config/banco_local.exs está no .gitignore,
# então a sua senha não vai para o GitHub.
config :monitoria, Monitoria.Repo,
  username: "root",
  password: "coloque_sua_senha_aqui",
  hostname: "localhost",
  port: 3306
