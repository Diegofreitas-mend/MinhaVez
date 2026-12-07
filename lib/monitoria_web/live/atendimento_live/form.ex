defmodule MonitoriaWeb.AtendimentoLive.Form do
  use MonitoriaWeb, :live_view

  alias Monitoria.Fila
  alias Monitoria.Fila.Atendimento

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} pagina={:atendimentos}>
      <section class="mx-auto max-w-2xl">
        <h1 class="titulo-pagina">{@page_title}</h1>
        <.form
          for={@formulario}
          id="atendimento-form"
          phx-change="validar"
          phx-submit="salvar"
          class="painel mt-6"
        >
          <.input field={@formulario[:nome]} type="text" label="Nome" autocomplete="name" />
          <.input field={@formulario[:duvida]} type="textarea" label="Dúvida" rows="4" />
          <p class="-mt-1 mb-4 text-xs text-slate-600">Até 280 caracteres.</p>
          <footer class="flex flex-wrap gap-2">
            <.button phx-disable-with="Salvando…" variant="primary">Salvar atendimento</.button>
            <.button navigate={@destino}>Cancelar</.button>
          </footer>
        </.form>
      </section>
    </Layouts.app>
    """
  end

  @impl true
  def mount(params, _session, socket) do
    {:ok, preparar_formulario(socket, socket.assigns.live_action, params)}
  end

  defp preparar_formulario(socket, :edit, %{"id" => id} = parametros) do
    case Fila.buscar_atendimento(id) do
      {:ok, atendimento} ->
        socket
        |> assign(:page_title, "Editar atendimento")
        |> assign(:destino, caminho_volta(parametros["voltar"], atendimento))
        |> preencher_formulario(atendimento)

      {:error, :nao_encontrado} ->
        socket
        |> put_flash(:error, "Atendimento não encontrado.")
        |> redirect(to: ~p"/atendimentos")
    end
  end

  defp preparar_formulario(socket, :new, _params) do
    socket
    |> assign(:page_title, "Novo atendimento")
    |> assign(:destino, ~p"/atendimentos")
    |> preencher_formulario(%Atendimento{})
  end

  defp preencher_formulario(socket, atendimento) do
    formulario = atendimento |> Fila.validar_atendimento() |> to_form()
    assign(socket, atendimento: atendimento, formulario: formulario)
  end

  @impl true
  def handle_event("validar", %{"atendimento" => parametros}, socket) do
    formulario =
      socket.assigns.atendimento
      |> Fila.validar_atendimento(parametros)
      |> to_form(action: :validate)

    {:noreply, assign(socket, :formulario, formulario)}
  end

  def handle_event("salvar", %{"atendimento" => parametros}, socket) do
    case socket.assigns.live_action do
      :new ->
        informar_resultado(socket, Fila.criar_atendimento(parametros), "Atendimento cadastrado.")

      :edit ->
        resultado = Fila.atualizar_atendimento(socket.assigns.atendimento, parametros)
        informar_resultado(socket, resultado, "Atendimento atualizado.")
    end
  end

  defp informar_resultado(socket, {:ok, _atendimento}, mensagem) do
    {:noreply,
     socket
     |> put_flash(:info, mensagem)
     |> push_navigate(to: socket.assigns.destino)}
  end

  defp informar_resultado(socket, {:error, %Ecto.Changeset{} = changeset}, _mensagem) do
    {:noreply, assign(socket, :formulario, to_form(changeset))}
  end

  defp informar_resultado(socket, {:error, :nao_encontrado}, _mensagem) do
    {:noreply,
     socket
     |> put_flash(:error, "Atendimento não encontrado.")
     |> push_navigate(to: ~p"/atendimentos")}
  end

  defp caminho_volta("detalhes", atendimento), do: ~p"/atendimentos/#{atendimento}"
  defp caminho_volta(_origem, _atendimento), do: ~p"/atendimentos"
end
