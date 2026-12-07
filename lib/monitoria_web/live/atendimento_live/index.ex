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
        <.table id="atendimentos" rows={@streams.atendimentos}>
          <:col :let={{_id, atendimento}} label="Nome">
            <span class="font-semibold">{atendimento.nome}</span>
          </:col>
          <:col :let={{_id, atendimento}} label="Dúvida">
            <span class="block min-w-32 max-w-lg wrap-break-word">{atendimento.duvida}</span>
          </:col>
          <:col :let={{_id, atendimento}} label="Status">
            <.status_atendimento status={atendimento.status} />
          </:col>
          <:action :let={{_id, atendimento}}>
            <.link class="text-primary hover:underline" navigate={~p"/atendimentos/#{atendimento}"}>
              Ver
            </.link>
          </:action>
          <:action :let={{_id, atendimento}}>
            <.link
              class="text-primary hover:underline"
              navigate={~p"/atendimentos/#{atendimento}/edit"}
            >
              Editar
            </.link>
          </:action>
          <:action :let={{_id, atendimento}}>
            <button
              type="button"
              class="cursor-pointer text-red-700 hover:underline"
              phx-click="excluir"
              phx-value-id={atendimento.id}
              data-confirm="Excluir este atendimento?"
            >
              Excluir
            </button>
          </:action>
        </.table>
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
    resultado =
      with {:ok, atendimento} <- Fila.buscar_atendimento(id) do
        Fila.excluir_atendimento(atendimento)
      end

    case resultado do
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
