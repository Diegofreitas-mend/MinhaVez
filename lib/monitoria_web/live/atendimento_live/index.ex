defmodule MonitoriaWeb.AtendimentoLive.Index do
  use MonitoriaWeb, :live_view

  alias Monitoria.Fila

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} pagina={:atendimentos}>
      <.header>
        <span class="titulo-pagina">Atendimentos</span>
        <:actions>
          <.button variant="primary" navigate={~p"/atendimentos/new"}>
            <.icon name="hero-plus" /> Novo atendimento
          </.button>
        </:actions>
      </.header>

      <section class="painel mt-6 overflow-x-auto" aria-label="Lista de atendimentos">
        <.tabela_atendimentos atendimentos={@streams.atendimentos} />
      </section>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Atendimentos")
     |> stream(:atendimentos, Fila.listar_atendimentos())}
  end

  @impl true
  def handle_event("excluir", %{"id" => id}, socket) do
    case Fila.excluir_atendimento(id) do
      {:ok, atendimento} ->
        {:noreply,
         socket
         |> clear_flash()
         |> put_flash(:info, "Atendimento excluído.")
         |> stream_delete(:atendimentos, atendimento)}

      {:error, :nao_encontrado} ->
        {:noreply,
         socket
         |> clear_flash()
         |> put_flash(:error, "Atendimento não encontrado.")
         |> stream(:atendimentos, Fila.listar_atendimentos(), reset: true)}
    end
  end
end
