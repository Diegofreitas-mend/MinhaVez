defmodule MonitoriaWeb.AtendimentoComponents do
  @moduledoc """
  Componentes criados para o Minha Vez.

  Os componentes genéricos gerados pelo Phoenix (botão, input, tabela...)
  ficam em `core_components.ex`.
  """
  use Phoenix.Component
  use MonitoriaWeb, :verified_routes

  import MonitoriaWeb.CoreComponents, only: [table: 1]

  @doc "Etiqueta colorida com o status do atendimento."
  attr :status, :string, required: true

  def status_atendimento(assigns) do
    {texto, cor} =
      case assigns.status do
        "aguardando" -> {"Aguardando", "bg-amber-50 text-amber-800"}
        "em_atendimento" -> {"Em atendimento", "bg-blue-50 text-blue-800"}
        "concluido" -> {"Concluído", "bg-emerald-50 text-emerald-800"}
      end

    assigns = assign(assigns, texto: texto, cor: cor)

    ~H"""
    <span class={["inline-flex rounded-full px-2.5 py-1 text-xs font-semibold", @cor]}>
      {@texto}
    </span>
    """
  end

  @doc "Tabela do CRUD, usada na página da fila e em /atendimentos."
  attr :atendimentos, :any, required: true

  def tabela_atendimentos(assigns) do
    ~H"""
    <.table id="atendimentos" rows={@atendimentos}>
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
    """
  end
end
