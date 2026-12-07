defmodule Monitoria.FilaTest do
  use Monitoria.DataCase

  alias Monitoria.Fila

  describe "atendimentos" do
    alias Monitoria.Fila.Atendimento

    import Monitoria.FilaFixtures

    @parametros_invalidos %{nome: nil, duvida: nil}

    test "listar_atendimentos/0 retorna os registros" do
      atendimento = atendimento_de_teste()
      assert Fila.listar_atendimentos() == [atendimento]
    end

    test "buscar_atendimento/1 retorna o registro pelo identificador" do
      atendimento = atendimento_de_teste()
      assert Fila.buscar_atendimento(atendimento.id) == {:ok, atendimento}
    end

    test "criar_atendimento/1 salva dados válidos" do
      parametros_validos = %{nome: "Ana Clara", duvida: "Uma dúvida"}

      assert {:ok, %Atendimento{} = atendimento} = Fila.criar_atendimento(parametros_validos)
      assert atendimento.nome == "Ana Clara"
      assert atendimento.duvida == "Uma dúvida"
    end

    test "criar_atendimento/1 retorna changeset para dados inválidos" do
      assert {:error, %Ecto.Changeset{}} = Fila.criar_atendimento(@parametros_invalidos)
    end

    test "atualizar_atendimento/2 grava dados válidos" do
      atendimento = atendimento_de_teste()
      novos_parametros = %{nome: "Ana Paula", duvida: "Dúvida revisada"}

      assert {:ok, %Atendimento{} = atendimento} =
               Fila.atualizar_atendimento(atendimento, novos_parametros)

      assert atendimento.nome == "Ana Paula"
      assert atendimento.duvida == "Dúvida revisada"
    end

    test "atualizar_atendimento/2 retorna changeset para dados inválidos" do
      atendimento = atendimento_de_teste()

      assert {:error, %Ecto.Changeset{}} =
               Fila.atualizar_atendimento(atendimento, @parametros_invalidos)

      assert {:ok, ^atendimento} = Fila.buscar_atendimento(atendimento.id)
    end

    test "excluir_atendimento/1 apaga o registro" do
      atendimento = atendimento_de_teste()
      assert {:ok, %Atendimento{}} = Fila.excluir_atendimento(atendimento)
      assert {:error, :nao_encontrado} = Fila.buscar_atendimento(atendimento.id)
    end

    test "validar_atendimento/1 prepara o changeset" do
      atendimento = atendimento_de_teste()
      assert %Ecto.Changeset{} = Fila.validar_atendimento(atendimento)
    end
  end
end
