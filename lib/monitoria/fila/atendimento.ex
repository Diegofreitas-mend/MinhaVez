defmodule Monitoria.Fila.Atendimento do
  use Ecto.Schema
  import Ecto.Changeset

  schema "atendimentos" do
    field :nome, :string
    field :duvida, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(atendimento, attrs) do
    atendimento
    |> cast(attrs, [:nome, :duvida])
    |> validate_required([:nome, :duvida])
  end
end
