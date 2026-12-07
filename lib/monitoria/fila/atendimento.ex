defmodule Monitoria.Fila.Atendimento do
  use Ecto.Schema
  import Ecto.Changeset

  @status_validos ~w(aguardando em_atendimento concluido)

  schema "atendimentos" do
    field :nome, :string
    field :duvida, :string
    field :status, :string, default: "aguardando"

    timestamps(type: :utc_datetime)
  end

  def changeset(atendimento, parametros) do
    atendimento
    |> cast(parametros, [:nome, :duvida])
    |> update_change(:nome, &remover_espacos/1)
    |> update_change(:duvida, &remover_espacos/1)
    |> validate_required([:nome, :duvida, :status], message: "preencha este campo")
    |> validate_length(:nome, min: 2, message: "informe pelo menos 2 caracteres")
    |> validate_length(:nome, max: 60, message: "informe até 60 caracteres")
    |> validate_length(:duvida, max: 280, message: "informe até 280 caracteres")
  end

  @doc false
  def changeset_status(atendimento, status) do
    atendimento
    |> cast(%{status: status}, [:status], force_changes: true)
    |> validate_required([:status], message: "o status é obrigatório")
    |> validate_inclusion(:status, @status_validos, message: "status inválido")
  end

  defp remover_espacos(nil), do: nil
  defp remover_espacos(texto), do: String.trim(texto)
end
