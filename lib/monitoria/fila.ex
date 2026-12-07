defmodule Monitoria.Fila do
  @moduledoc """
  The Fila context.
  """

  import Ecto.Query, warn: false
  alias Monitoria.Repo

  alias Monitoria.Fila.Atendimento

  @doc """
  Returns the list of atendimentos.

  ## Examples

      iex> list_atendimentos()
      [%Atendimento{}, ...]

  """
  def list_atendimentos do
    Repo.all(Atendimento)
  end

  @doc """
  Gets a single atendimento.

  Raises `Ecto.NoResultsError` if the Atendimento does not exist.

  ## Examples

      iex> get_atendimento!(123)
      %Atendimento{}

      iex> get_atendimento!(456)
      ** (Ecto.NoResultsError)

  """
  def get_atendimento!(id), do: Repo.get!(Atendimento, id)

  @doc """
  Creates a atendimento.

  ## Examples

      iex> create_atendimento(%{field: value})
      {:ok, %Atendimento{}}

      iex> create_atendimento(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_atendimento(attrs) do
    %Atendimento{}
    |> Atendimento.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a atendimento.

  ## Examples

      iex> update_atendimento(atendimento, %{field: new_value})
      {:ok, %Atendimento{}}

      iex> update_atendimento(atendimento, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_atendimento(%Atendimento{} = atendimento, attrs) do
    atendimento
    |> Atendimento.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a atendimento.

  ## Examples

      iex> delete_atendimento(atendimento)
      {:ok, %Atendimento{}}

      iex> delete_atendimento(atendimento)
      {:error, %Ecto.Changeset{}}

  """
  def delete_atendimento(%Atendimento{} = atendimento) do
    Repo.delete(atendimento)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking atendimento changes.

  ## Examples

      iex> change_atendimento(atendimento)
      %Ecto.Changeset{data: %Atendimento{}}

  """
  def change_atendimento(%Atendimento{} = atendimento, attrs \\ %{}) do
    Atendimento.changeset(atendimento, attrs)
  end
end
