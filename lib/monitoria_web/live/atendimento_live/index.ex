defmodule MonitoriaWeb.AtendimentoLive.Index do
  use MonitoriaWeb, :live_view

  alias Monitoria.Fila

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        Listing Atendimentos
        <:actions>
          <.button variant="primary" navigate={~p"/atendimentos/new"}>
            <.icon name="hero-plus" /> New Atendimento
          </.button>
        </:actions>
      </.header>

      <.table
        id="atendimentos"
        rows={@streams.atendimentos}
        row_click={fn {_id, atendimento} -> JS.navigate(~p"/atendimentos/#{atendimento}") end}
      >
        <:col :let={{_id, atendimento}} label="Nome">{atendimento.nome}</:col>
        <:col :let={{_id, atendimento}} label="Duvida">{atendimento.duvida}</:col>
        <:action :let={{_id, atendimento}}>
          <div class="sr-only">
            <.link navigate={~p"/atendimentos/#{atendimento}"}>Show</.link>
          </div>
          <.link navigate={~p"/atendimentos/#{atendimento}/edit"}>Edit</.link>
        </:action>
        <:action :let={{id, atendimento}}>
          <.link
            phx-click={JS.push("delete", value: %{id: atendimento.id}) |> hide("##{id}")}
            data-confirm="Are you sure?"
          >
            Delete
          </.link>
        </:action>
      </.table>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Listing Atendimentos")
     |> stream(:atendimentos, list_atendimentos())}
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    atendimento = Fila.get_atendimento!(id)
    {:ok, _} = Fila.delete_atendimento(atendimento)

    {:noreply, stream_delete(socket, :atendimentos, atendimento)}
  end

  defp list_atendimentos() do
    Fila.list_atendimentos()
  end
end
