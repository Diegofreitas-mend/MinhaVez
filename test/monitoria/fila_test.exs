defmodule Monitoria.FilaTest do
  use Monitoria.DataCase

  alias Monitoria.Fila

  describe "atendimentos" do
    alias Monitoria.Fila.Atendimento

    import Monitoria.FilaFixtures

    @invalid_attrs %{nome: nil, duvida: nil}

    test "list_atendimentos/0 returns all atendimentos" do
      atendimento = atendimento_fixture()
      assert Fila.list_atendimentos() == [atendimento]
    end

    test "get_atendimento!/1 returns the atendimento with given id" do
      atendimento = atendimento_fixture()
      assert Fila.get_atendimento!(atendimento.id) == atendimento
    end

    test "create_atendimento/1 with valid data creates a atendimento" do
      valid_attrs = %{nome: "some nome", duvida: "some duvida"}

      assert {:ok, %Atendimento{} = atendimento} = Fila.create_atendimento(valid_attrs)
      assert atendimento.nome == "some nome"
      assert atendimento.duvida == "some duvida"
    end

    test "create_atendimento/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Fila.create_atendimento(@invalid_attrs)
    end

    test "update_atendimento/2 with valid data updates the atendimento" do
      atendimento = atendimento_fixture()
      update_attrs = %{nome: "some updated nome", duvida: "some updated duvida"}

      assert {:ok, %Atendimento{} = atendimento} = Fila.update_atendimento(atendimento, update_attrs)
      assert atendimento.nome == "some updated nome"
      assert atendimento.duvida == "some updated duvida"
    end

    test "update_atendimento/2 with invalid data returns error changeset" do
      atendimento = atendimento_fixture()
      assert {:error, %Ecto.Changeset{}} = Fila.update_atendimento(atendimento, @invalid_attrs)
      assert atendimento == Fila.get_atendimento!(atendimento.id)
    end

    test "delete_atendimento/1 deletes the atendimento" do
      atendimento = atendimento_fixture()
      assert {:ok, %Atendimento{}} = Fila.delete_atendimento(atendimento)
      assert_raise Ecto.NoResultsError, fn -> Fila.get_atendimento!(atendimento.id) end
    end

    test "change_atendimento/1 returns a atendimento changeset" do
      atendimento = atendimento_fixture()
      assert %Ecto.Changeset{} = Fila.change_atendimento(atendimento)
    end
  end
end
