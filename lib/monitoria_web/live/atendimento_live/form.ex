defmodule MonitoriaWeb.AtendimentoLive.Form do
  use MonitoriaWeb, :live_view

  alias Monitoria.Fila
  alias Monitoria.Fila.Atendimento

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        {@page_title}
        <:subtitle>Use this form to manage atendimento records in your database.</:subtitle>
      </.header>

      <.form for={@form} id="atendimento-form" phx-change="validate" phx-submit="save">
        <.input field={@form[:nome]} type="text" label="Nome" />
        <.input field={@form[:duvida]} type="textarea" label="Duvida" />
        <footer>
          <.button phx-disable-with="Saving..." variant="primary">Save Atendimento</.button>
          <.button navigate={return_path(@return_to, @atendimento)}>Cancel</.button>
        </footer>
      </.form>
    </Layouts.app>
    """
  end

  @impl true
  def mount(params, _session, socket) do
    {:ok,
     socket
     |> assign(:return_to, return_to(params["return_to"]))
     |> apply_action(socket.assigns.live_action, params)}
  end

  defp return_to("show"), do: "show"
  defp return_to(_), do: "index"

  defp apply_action(socket, :edit, %{"id" => id}) do
    atendimento = Fila.get_atendimento!(id)

    socket
    |> assign(:page_title, "Edit Atendimento")
    |> assign(:atendimento, atendimento)
    |> assign(:form, to_form(Fila.change_atendimento(atendimento)))
  end

  defp apply_action(socket, :new, _params) do
    atendimento = %Atendimento{}

    socket
    |> assign(:page_title, "New Atendimento")
    |> assign(:atendimento, atendimento)
    |> assign(:form, to_form(Fila.change_atendimento(atendimento)))
  end

  @impl true
  def handle_event("validate", %{"atendimento" => atendimento_params}, socket) do
    changeset = Fila.change_atendimento(socket.assigns.atendimento, atendimento_params)
    {:noreply, assign(socket, form: to_form(changeset, action: :validate))}
  end

  def handle_event("save", %{"atendimento" => atendimento_params}, socket) do
    save_atendimento(socket, socket.assigns.live_action, atendimento_params)
  end

  defp save_atendimento(socket, :edit, atendimento_params) do
    case Fila.update_atendimento(socket.assigns.atendimento, atendimento_params) do
      {:ok, atendimento} ->
        {:noreply,
         socket
         |> put_flash(:info, "Atendimento updated successfully")
         |> push_navigate(to: return_path(socket.assigns.return_to, atendimento))}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  defp save_atendimento(socket, :new, atendimento_params) do
    case Fila.create_atendimento(atendimento_params) do
      {:ok, atendimento} ->
        {:noreply,
         socket
         |> put_flash(:info, "Atendimento created successfully")
         |> push_navigate(to: return_path(socket.assigns.return_to, atendimento))}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  defp return_path("index", _atendimento), do: ~p"/atendimentos"
  defp return_path("show", atendimento), do: ~p"/atendimentos/#{atendimento}"
end
