defmodule MonitoriaWeb.Layouts do
  use MonitoriaWeb, :html

  embed_templates "layouts/*"

  attr :flash, :map, required: true
  attr :pagina, :atom, default: nil
  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <header class="border-b border-base-300 bg-base-100">
      <div class="mx-auto flex max-w-6xl flex-wrap items-center gap-x-8 gap-y-3 px-4 py-4 sm:px-8">
        <.link navigate={~p"/fila"} class="flex items-center gap-2.5 text-lg font-bold tracking-tight">
          <span class="grid size-9 place-items-center rounded-lg bg-primary text-primary-content">
            <.icon name="hero-queue-list" class="size-5" />
          </span>
          Minha Vez
        </.link>
        <nav aria-label="Navegação principal" class="flex flex-wrap items-center gap-1 text-sm">
          <.link navigate={~p"/fila"} aria-current={@pagina == :fila && "page"} class="link-menu">
            Fila
          </.link>
          <.link
            href={if @pagina == :fila, do: "#regras-inicio", else: ~p"/regras"}
            aria-current={@pagina == :regras && "page"}
            class="link-menu"
          >
            Regras
          </.link>
          <.link
            href={if @pagina == :fila, do: "#atendimentos-inicio", else: ~p"/atendimentos"}
            aria-current={@pagina == :atendimentos && "page"}
            class="link-menu"
          >
            Atendimentos
          </.link>
        </nav>
      </div>
    </header>

    <main class="mx-auto max-w-6xl px-4 py-8 sm:px-8 sm:py-10">
      {render_slot(@inner_block)}
    </main>

    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title="Conexão interrompida"
        phx-disconnected={
          show(".phx-client-error #client-error")
          |> JS.remove_attribute("hidden", to: ".phx-client-error #client-error")
        }
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {"Tentando reconectar…"}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title="Conexão com o servidor interrompida"
        phx-disconnected={
          show(".phx-server-error #server-error")
          |> JS.remove_attribute("hidden", to: ".phx-server-error #server-error")
        }
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {"Tentando reconectar…"}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end
end
