defmodule Monitoria.FilaFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Monitoria.Fila` context.
  """

  @doc """
  Generate a atendimento.
  """
  def atendimento_fixture(attrs \\ %{}) do
    {:ok, atendimento} =
      attrs
      |> Enum.into(%{
        duvida: "some duvida",
        nome: "some nome"
      })
      |> Monitoria.Fila.create_atendimento()

    atendimento
  end
end
