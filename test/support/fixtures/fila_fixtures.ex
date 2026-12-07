defmodule Monitoria.FilaFixtures do
  @moduledoc """
  Apoio para criar atendimentos de teste via contexto.
  """

  @doc """
  Cria um atendimento com dados válidos de exemplo.
  """
  def atendimento_de_teste(parametros \\ %{}) do
    {:ok, atendimento} =
      parametros
      |> Enum.into(%{
        duvida: "Como usar o Ecto?",
        nome: "Ana Clara"
      })
      |> Monitoria.Fila.criar_atendimento()

    atendimento
  end
end
