defmodule MonitoriaWeb.AtendimentoLive.Form do
  use MonitoriaWeb, :live_view

  alias Monitoria.Fila
  alias Monitoria.Fila.Atendimento

  # A mesma LiveView atende duas rotas:
  #   /atendimentos/new      -> live_action = :new
  #   /atendimentos/:id/edit -> live_action = :edit
  @impl true
  def mount(params, _session, socket) do
    {:ok, preparar_pagina(socket, socket.assigns.live_action, params)}
  end

  defp preparar_pagina(socket, :new, _params) do
    socket
    |> assign(:page_title, "Novo atendimento")
    |> assign(:destino, ~p"/atendimentos")
    |> mostrar_formulario(%Atendimento{})
  end

  defp preparar_pagina(socket, :edit, %{"id" => id} = params) do
    case Fila.buscar_atendimento(id) do
      {:ok, atendimento} ->
        socket
        |> assign(:page_title, "Editar atendimento")
        |> assign(:destino, pagina_de_retorno(params["voltar"], atendimento))
        |> mostrar_formulario(atendimento)

      {:error, :nao_encontrado} ->
        socket
        |> put_flash(:error, "Atendimento não encontrado.")
        |> redirect(to: ~p"/atendimentos")
    end
  end

  defp mostrar_formulario(socket, atendimento) do
    formulario =
      atendimento
      |> Fila.validar_atendimento()
      |> to_form()

    assign(socket, atendimento: atendimento, formulario: formulario)
  end

  # Quem veio da página de detalhes volta para ela depois de salvar.
  defp pagina_de_retorno("detalhes", atendimento), do: ~p"/atendimentos/#{atendimento}"
  defp pagina_de_retorno(_origem, _atendimento), do: ~p"/atendimentos"

  @impl true
  def handle_event("validar", %{"atendimento" => parametros}, socket) do
    formulario =
      socket.assigns.atendimento
      |> Fila.validar_atendimento(parametros)
      |> to_form(action: :validate)

    {:noreply, assign(socket, :formulario, formulario)}
  end

  def handle_event("salvar", %{"atendimento" => parametros}, socket) do
    salvar(socket, socket.assigns.live_action, parametros)
  end

  defp salvar(socket, :new, parametros) do
    Fila.criar_atendimento(parametros)
    |> responder(socket, "Atendimento cadastrado.")
  end

  defp salvar(socket, :edit, parametros) do
    socket.assigns.atendimento
    |> Fila.atualizar_atendimento(parametros)
    |> responder(socket, "Atendimento atualizado.")
  end

  defp responder({:ok, _atendimento}, socket, mensagem) do
    {:noreply,
     socket
     |> put_flash(:info, mensagem)
     |> push_navigate(to: socket.assigns.destino)}
  end

  # Dados inválidos: mostra o formulário de novo com os erros.
  defp responder({:error, %Ecto.Changeset{} = changeset}, socket, _mensagem) do
    {:noreply, assign(socket, :formulario, to_form(changeset))}
  end

  # O registro foi excluído em outra aba enquanto era editado.
  defp responder({:error, :nao_encontrado}, socket, _mensagem) do
    {:noreply,
     socket
     |> put_flash(:error, "Atendimento não encontrado.")
     |> push_navigate(to: ~p"/atendimentos")}
  end
end
