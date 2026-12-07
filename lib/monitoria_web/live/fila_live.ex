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
      |> Map.put(:action, :validate)
      |> to_form()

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
    {:noreply, informar_resultado(socket, Fila.chamar_proximo(), "Próximo atendimento chamado.")}
  end

  def handle_event("concluir", params, socket) do
    resultado = Fila.concluir_atendimento(params["id"])
    {:noreply, informar_resultado(socket, resultado, "Atendimento concluído.")}
  end

  def handle_event("excluir", %{"id" => id}, socket) do
    resultado = Fila.excluir_atendimento(id)
    {:noreply, informar_resultado(socket, resultado, "Atendimento excluído.")}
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
    |> assign(:fila, Fila.consultar_fila())
    |> assign(:tem_atendimentos, atendimentos != [])
    |> stream(:atendimentos, atendimentos, reset: true)
  end

  defp informar_resultado(socket, {:ok, _atendimento}, mensagem) do
    socket |> clear_flash() |> put_flash(:info, mensagem)
  end

  defp informar_resultado(socket, {:error, motivo}, _mensagem) do
    socket |> clear_flash() |> put_flash(:error, mensagem_erro(motivo))
  end

  defp mensagem_erro(:fila_vazia), do: "A fila está vazia."
  defp mensagem_erro(:atendimento_em_andamento), do: "Já existe um atendimento em andamento."
  defp mensagem_erro(:nao_encontrado), do: "Atendimento não encontrado."
  defp mensagem_erro(:transicao_invalida), do: "Esse atendimento não está mais em andamento."
  defp mensagem_erro(%Ecto.Changeset{}), do: "Não foi possível atualizar o atendimento."

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} pagina={:fila}>
      <h1 class="titulo-pagina">Fila da monitoria</h1>

      <dl class="mt-6 grid grid-cols-2 gap-3 sm:gap-4" aria-label="Resumo da fila">
        <div class="painel flex items-center gap-3 sm:gap-4">
          <span class="hidden size-11 shrink-0 place-items-center rounded-xl bg-amber-50 text-amber-800 sm:grid">
            <.icon name="hero-clock" class="size-5" />
          </span>
          <div>
            <dt class="text-sm font-medium text-slate-600">Aguardando</dt>
            <dd id="total-aguardando" class="mt-1 text-2xl font-semibold tabular-nums">
              {@fila.total_aguardando}
            </dd>
          </div>
        </div>
        <div class="painel flex items-center gap-3 sm:gap-4">
          <span class="hidden size-11 shrink-0 place-items-center rounded-xl bg-blue-50 text-blue-800 sm:grid">
            <.icon name="hero-chat-bubble-left-right" class="size-5" />
          </span>
          <div>
            <dt class="text-sm font-medium text-slate-600">Em atendimento</dt>
            <dd id="total-em-atendimento" class="mt-1 text-2xl font-semibold tabular-nums">
              {@fila.total_em_atendimento}
            </dd>
          </div>
        </div>
      </dl>

      <div class="mt-5 grid items-start gap-5 lg:grid-cols-[minmax(18rem,2fr)_minmax(0,3fr)]">
        <div class="grid min-w-0 gap-5">
          <section class="painel" aria-labelledby="titulo-entrada">
            <h2 id="titulo-entrada" class="text-xl font-semibold">Entrar na fila</h2>
            <.form
              for={@formulario}
              id="formulario-fila"
              phx-change="validar"
              phx-submit="entrar_na_fila"
              class="mt-4"
            >
              <.input field={@formulario[:nome]} type="text" label="Seu nome" autocomplete="name" />
              <.input field={@formulario[:duvida]} type="textarea" label="Sua dúvida" rows="4" />
              <p class="-mt-1 mb-4 text-xs text-slate-600">Até 280 caracteres.</p>
              <.button type="submit" variant="primary" phx-disable-with="Entrando…">
                Entrar na fila
              </.button>
            </.form>
          </section>

          <section id="regras-inicio" class="painel" aria-labelledby="titulo-regras-inicio">
            <h2 id="titulo-regras-inicio" class="text-xl font-semibold">Regras da monitoria</h2>
            <ol class="mt-3 list-decimal space-y-2 pl-5 text-sm text-slate-700">
              <li :for={regra <- @regras}>{regra}</li>
            </ol>
          </section>
        </div>

        <div class="grid min-w-0 gap-5">
          <section id="atendimento-atual" class="painel" aria-labelledby="titulo-atual">
            <h2 id="titulo-atual" class="text-xl font-semibold">Atendimento em andamento</h2>
            <p :if={is_nil(@fila.em_atendimento)} class="mt-3 text-sm text-slate-600">
              Nenhum atendimento em andamento.
            </p>
            <div :if={atendimento = @fila.em_atendimento} class="mt-4">
              <div class="rounded-xl border border-blue-100 bg-blue-50 p-4">
                <.status_atendimento status={atendimento.status} />
                <p class="mt-2 wrap-break-word font-semibold">{atendimento.nome}</p>
                <p class="texto-duvida mt-1">{atendimento.duvida}</p>
              </div>
              <.button
                id="concluir-atendimento"
                type="button"
                phx-click="concluir"
                phx-value-id={atendimento.id}
                phx-disable-with="Concluindo…"
                class="btn btn-primary btn-soft mt-4"
              >
                Concluir
              </.button>
            </div>
          </section>

          <section class="painel" aria-labelledby="titulo-espera">
            <div class="flex flex-wrap items-center justify-between gap-3">
              <h2 id="titulo-espera" class="text-xl font-semibold">Lista de espera</h2>
              <.button
                id="chamar-proximo"
                type="button"
                variant="primary"
                phx-click="chamar_proximo"
                phx-disable-with="Chamando…"
                disabled={@fila.total_em_atendimento > 0 or @fila.total_aguardando == 0}
              >
                Chamar próximo
              </.button>
            </div>
            <p :if={@fila.aguardando == []} class="mt-3 text-sm text-slate-600">
              Nenhuma pessoa aguardando.
            </p>
            <ol :if={@fila.aguardando != []} id="lista-espera" class="mt-4 divide-y divide-base-300">
              <li
                :for={{atendimento, posicao} <- Enum.with_index(@fila.aguardando, 1)}
                id={"espera-#{atendimento.id}"}
                class="flex gap-3 py-4 first:pt-0 last:pb-0"
              >
                <span
                  aria-label={"Posição #{posicao}"}
                  class="grid size-8 shrink-0 place-items-center rounded-lg bg-base-200 text-sm font-semibold tabular-nums"
                >
                  {posicao}º
                </span>
                <div class="min-w-0 flex-1">
                  <div class="flex flex-wrap items-center gap-x-3 gap-y-1">
                    <p class="wrap-break-word font-semibold">{atendimento.nome}</p>
                    <.status_atendimento status={atendimento.status} />
                  </div>
                  <p class="texto-duvida mt-1">{atendimento.duvida}</p>
                </div>
              </li>
            </ol>
          </section>
        </div>
      </div>

      <section
        id="atendimentos-inicio"
        class="painel mt-5"
        aria-labelledby="titulo-atendimentos-inicio"
      >
        <div class="flex flex-wrap items-center justify-between gap-3">
          <h2 id="titulo-atendimentos-inicio" class="text-xl font-semibold">Atendimentos</h2>
          <.button variant="primary" navigate={~p"/atendimentos/new"}>
            <.icon name="hero-plus" /> Novo atendimento
          </.button>
        </div>
        <p :if={!@tem_atendimentos} class="mt-3 text-sm text-slate-600">
          Nenhum atendimento cadastrado.
        </p>
        <div :if={@tem_atendimentos} class="mt-3 overflow-x-auto">
          <.tabela_atendimentos atendimentos={@streams.atendimentos} />
        </div>
      </section>
    </Layouts.app>
    """
  end
end
