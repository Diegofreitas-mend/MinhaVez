defmodule Monitoria.Repo.Migrations.CriarControleDaFila do
  use Ecto.Migration

  def change do
    create table(:controle_fila, primary_key: false) do
      add :id, :integer, primary_key: true
    end

    execute("INSERT INTO controle_fila (id) VALUES (1)", "DELETE FROM controle_fila WHERE id = 1")
  end
end
