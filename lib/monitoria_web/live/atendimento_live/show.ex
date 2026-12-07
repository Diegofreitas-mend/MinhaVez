defmodule MonitoriaWeb.AtendimentoLive.Show do
  use MonitoriaWeb, :live_view

  alias Monitoria.Fila

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} pagina={:atendimentos}>
      <section class="mx-auto max-w-2xl">
        <.header>
          <span class="titulo-pagina">Detalhes do atendimento</span>
          <:actions>
            <.button
              variant="primary"
              navigate={~p"/atendimentos/#{@atendimento}/edit?voltar=detalhes"}
            >
              Editar atendimento
            </.button>
          </:actions>
        </.header>

        <div class="painel mt-6">
          <.list>
            <:item title="Nome">{@atendimento.nome}</:item>
            <:item title="Dúvida">
              <span class="wrap-break-word whitespace-pre-wrap">{@atendimento.duvida}</span>
            </:item>
            <:item title="Status">
              <.status_atendimento status={@atendimento.status} />
            </:item>
          </.list>
        </div>
        <.button navigate={~p"/atendimentos"} class="btn btn-primary btn-soft mt-6">
          Voltar aos atendimentos
        </.button>
      </section>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Fila.buscar_atendimento(id) do
      {:ok, atendimento} ->
        {:ok,
         socket
         |> assign(:page_title, "Detalhes do atendimento")
         |> assign(:atendimento, atendimento)}

      {:error, :nao_encontrado} ->
        {:ok,
         socket
         |> put_flash(:error, "Atendimento não encontrado.")
         |> redirect(to: ~p"/atendimentos")}
    end
  end
end
