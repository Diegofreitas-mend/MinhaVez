defmodule Monitoria.Repo do
  use Ecto.Repo,
    otp_app: :monitoria,
    adapter: Ecto.Adapters.MyXQL
end
