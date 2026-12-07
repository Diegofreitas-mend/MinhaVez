defmodule Monitoria.Repo.Migrations.CreateAtendimentos do
  use Ecto.Migration

  def change do
    create table(:atendimentos) do
      add :nome, :string
      add :duvida, :text

      timestamps(type: :utc_datetime)
    end
  end
end
