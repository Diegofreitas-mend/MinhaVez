defmodule MonitoriaWeb.Router do
  use MonitoriaWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {MonitoriaWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  scope "/", MonitoriaWeb do
    pipe_through :browser

    # Páginas comuns (controller + template HEEx)
    get "/", PageController, :inicio
    get "/regras", PageController, :regras

    # Página principal da fila (LiveView escrita à mão)
    live "/fila", FilaLive

    # CRUD gerado por mix phx.gen.live
    live "/atendimentos", AtendimentoLive.Index, :index
    live "/atendimentos/new", AtendimentoLive.Form, :new
    live "/atendimentos/:id", AtendimentoLive.Show, :show
    live "/atendimentos/:id/edit", AtendimentoLive.Form, :edit
  end
end
