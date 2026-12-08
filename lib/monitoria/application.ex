defmodule Monitoria.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      # Conexão com o MySQL
      Monitoria.Repo,
      # Servidor de mensagens usado para avisar as abas da fila
      {Phoenix.PubSub, name: Monitoria.PubSub},
      # Servidor web (deve ser o último)
      MonitoriaWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Monitoria.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    MonitoriaWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
