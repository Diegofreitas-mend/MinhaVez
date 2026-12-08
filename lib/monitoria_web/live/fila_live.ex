defmodule MonitoriaWeb.FilaLive do
  use MonitoriaWeb, :live_view

  alias Monitoria.Fila
  alias Monitoria.Fila.Atendimento

  # Executado quando a aba abre. Na conexão via WebSocket (connected?),
  # a aba se inscreve no PubSub para receber as mudanças da fila.
  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Fila.inscrever()
    end

    socket =
      socket
      |> assign(:page_title, "Fila")
      |> assign(:regras, Fila.regras())
      |> assign(:formulario, formulario_vazio())
      |> carregar_fila()

    {:ok, socket}
  end

  ## Eventos enviados pelo navegador (phx-change, phx-submit e phx-click)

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
          |> mostrar_mensagem(:info, "Você entrou na fila.")

        {:noreply, socket}

      {:error, changeset} ->
        {:noreply, assign(socket, :formulario, to_form(changeset))}
    end
  end

  def handle_event("chamar_proximo", _params, socket) do
    Fila.chamar_proximo()
    |> responder(socket, "Próximo atendimento chamado.")
  end

  def handle_event("concluir", %{"id" => id}, socket) do
    Fila.concluir_atendimento(id)
    |> responder(socket, "Atendimento concluído.")
  end

  def handle_event("excluir", %{"id" => id}, socket) do
    Fila.excluir_atendimento(id)
    |> responder(socket, "Atendimento excluído.")
  end

  ## Mensagens recebidas pelo PubSub

  # O contexto avisa todas as abas depois de cada alteração.
  # Cada aba busca a fila de novo no banco.
  @impl true
  def handle_info(:fila_atualizada, socket) do
    {:noreply, carregar_fila(socket)}
  end

  ## Funções auxiliares

  defp formulario_vazio do
    %Atendimento{}
    |> Fila.validar_atendimento()
    |> to_form()
  end

  defp carregar_fila(socket) do
    atendimentos = Fila.listar_atendimentos()

    socket
    |> assign(:fila, Fila.resumir_fila(atendimentos))
    |> assign(:tem_atendimentos, atendimentos != [])
    |> stream(:atendimentos, atendimentos, reset: true)
  end

  # Transforma o resultado do contexto em uma mensagem na tela.
  defp responder({:ok, _atendimento}, socket, mensagem_sucesso) do
    {:noreply, mostrar_mensagem(socket, :info, mensagem_sucesso)}
  end

  defp responder({:error, motivo}, socket, _mensagem_sucesso) do
    {:noreply, mostrar_mensagem(socket, :error, mensagem_de_erro(motivo))}
  end

  defp mostrar_mensagem(socket, tipo, texto) do
    socket
    |> clear_flash()
    |> put_flash(tipo, texto)
  end

  defp mensagem_de_erro(:fila_vazia), do: "A fila está vazia."
  defp mensagem_de_erro(:atendimento_em_andamento), do: "Já existe um atendimento em andamento."
  defp mensagem_de_erro(:nao_encontrado), do: "Atendimento não encontrado."
  defp mensagem_de_erro(:transicao_invalida), do: "Esse atendimento não está mais em andamento."
  defp mensagem_de_erro(_outro_motivo), do: "Não foi possível atualizar o atendimento."
end
