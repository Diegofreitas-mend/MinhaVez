defmodule Monitoria.Fila.Atendimento do
  use Ecto.Schema
  import Ecto.Changeset

  @status_validos ["aguardando", "em_atendimento", "concluido"]

  schema "atendimentos" do
    field :nome, :string
    field :duvida, :string
    field :status, :string, default: "aguardando"

    timestamps(type: :utc_datetime)
  end

  @doc """
  Changeset dos formulários.

  O `cast/3` só aceita `nome` e `duvida`. Se alguém enviar `status`
  manualmente, o valor é ignorado.
  """
  def changeset(atendimento, parametros) do
    atendimento
    |> cast(parametros, [:nome, :duvida])
    |> update_change(:nome, &remover_espacos/1)
    |> update_change(:duvida, &remover_espacos/1)
    |> validate_required([:nome, :duvida], message: "preencha este campo")
    |> validate_length(:nome, min: 2, message: "informe pelo menos 2 caracteres")
    |> validate_length(:nome, max: 60, message: "informe até 60 caracteres")
    |> validate_length(:duvida, max: 280, message: "informe até 280 caracteres")
  end

  @doc "Changeset usado apenas pelo contexto para mudar o status."
  def changeset_status(atendimento, novo_status) do
    atendimento
    |> change(status: novo_status)
    |> validate_required([:status], message: "o status é obrigatório")
    |> validate_inclusion(:status, @status_validos, message: "status inválido")
  end

  defp remover_espacos(nil), do: nil
  defp remover_espacos(texto), do: String.trim(texto)
end
