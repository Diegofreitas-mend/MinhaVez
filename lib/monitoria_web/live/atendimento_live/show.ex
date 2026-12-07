defmodule MonitoriaWeb.AtendimentoLive.Show do
  use MonitoriaWeb, :live_view

  alias Monitoria.Fila

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        Atendimento {@atendimento.id}
        <:subtitle>This is a atendimento record from your database.</:subtitle>
        <:actions>
          <.button navigate={~p"/atendimentos"}>
            <.icon name="hero-arrow-left" />
          </.button>
          <.button variant="primary" navigate={~p"/atendimentos/#{@atendimento}/edit?return_to=show"}>
            <.icon name="hero-pencil-square" /> Edit atendimento
          </.button>
        </:actions>
      </.header>

      <.list>
        <:item title="Nome">{@atendimento.nome}</:item>
        <:item title="Duvida">{@atendimento.duvida}</:item>
      </.list>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Show Atendimento")
     |> assign(:atendimento, Fila.get_atendimento!(id))}
  end
end
