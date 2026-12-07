defmodule MonitoriaWeb.FilaLive do
  use MonitoriaWeb, :live_view

  alias Monitoria.Fila
  alias Monitoria.Fila.Atendimento

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Fila.inscrever()

    socket =
      socket
      |> assign(:page_title, "Fila")
      |> assign(:regras, Fila.regras())
      |> assign(:formulario, formulario_vazio())
      |> atualizar_fila()

    {:ok, socket}
  end

  @impl true
  def handle_event("validar", %{"atendimento" => parametros}, socket) do
    formulario =
      %Atendimento{}
      |> Fila.validar_atendimento(parametros)
      |> to_form(action: :validate)

    {:noreply, assign(socket, :formulario, formulario)}
  end

  def handle_event("entrar_na_fila", %{"atendimento" => parametros}, socket) do
    case Fila.criar_atendimento(parametros) do
      {:ok, _atendimento} ->
        socket =
          socket
          |> assign(:formulario, formulario_vazio())
          |> clear_flash()
          |> put_flash(:info, "Você entrou na fila.")

        {:noreply, socket}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :formulario, to_form(changeset))}
    end
  end

  def handle_event("chamar_proximo", _params, socket) do
    informar_resultado(socket, Fila.chamar_proximo(), "Próximo atendimento chamado.")
  end

  def handle_event("concluir", params, socket) do
    resultado = Fila.concluir_atendimento(params["id"])
    informar_resultado(socket, resultado, "Atendimento concluído.")
  end

  def handle_event("excluir", %{"id" => id}, socket) do
    resultado = Fila.excluir_atendimento(id)
    informar_resultado(socket, resultado, "Atendimento excluído.")
  end

  @impl true
  def handle_info(:fila_atualizada, socket) do
    {:noreply, atualizar_fila(socket)}
  end

  defp formulario_vazio do
    %Atendimento{}
    |> Fila.validar_atendimento()
    |> to_form()
  end

  defp atualizar_fila(socket) do
    atendimentos = Fila.listar_atendimentos()

    socket
    |> assign(:fila, Fila.consultar_fila(atendimentos))
    |> assign(:tem_atendimentos, atendimentos != [])
    |> stream(:atendimentos, atendimentos, reset: true)
  end

  defp informar_resultado(socket, {:ok, _atendimento}, mensagem) do
    {:noreply, socket |> clear_flash() |> put_flash(:info, mensagem)}
  end

  defp informar_resultado(socket, {:error, motivo}, _mensagem) do
    {:noreply, socket |> clear_flash() |> put_flash(:error, mensagem_erro(motivo))}
  end

  defp mensagem_erro(:fila_vazia), do: "A fila está vazia."
  defp mensagem_erro(:atendimento_em_andamento), do: "Já existe um atendimento em andamento."
  defp mensagem_erro(:nao_encontrado), do: "Atendimento não encontrado."
  defp mensagem_erro(:transicao_invalida), do: "Esse atendimento não está mais em andamento."
  defp mensagem_erro(%Ecto.Changeset{}), do: "Não foi possível atualizar o atendimento."
end
