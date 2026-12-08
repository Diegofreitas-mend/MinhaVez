defmodule Monitoria.FilaDominioTest do
  use Monitoria.DataCase, async: false

  alias Monitoria.Fila
  alias Monitoria.Fila.Atendimento

  @parametros %{nome: "Ana", duvida: "Como fazer a consulta?"}

  test "cria um atendimento válido com o status inicial" do
    assert {:ok, %Atendimento{id: id, status: "aguardando"}} =
             Fila.criar_atendimento(@parametros)

    assert {:ok, %Atendimento{status: "aguardando"}} = Fila.buscar_atendimento(id)
  end

  test "valida os limites e a presença de nome e dúvida" do
    for {campo, valor} <- [
          {:nome, ""},
          {:nome, "   "},
          {:nome, " A "},
          {:nome, String.duplicate("a", 61)},
          {:duvida, ""},
          {:duvida, String.duplicate("a", 281)}
        ] do
      assert {:error, changeset} = Fila.criar_atendimento(Map.put(@parametros, campo, valor))
      assert Map.has_key?(errors_on(changeset), campo)
    end

    assert {:ok, _atendimento} =
             Fila.criar_atendimento(%{nome: "Al", duvida: String.duplicate("a", 280)})

    assert {:ok, _atendimento} =
             Fila.criar_atendimento(%{nome: String.duplicate("a", 60), duvida: "Dúvida"})
  end

  test "só aceita os três estados no changeset interno" do
    for status <- ~w(aguardando em_atendimento concluido) do
      assert Atendimento.changeset_status(%Atendimento{}, status).valid?
    end

    for status <- ["cancelado", nil, ""] do
      refute Atendimento.changeset_status(%Atendimento{}, status).valid?
    end
  end

  test "o formulário ignora status e identificadores no cadastro e na edição" do
    assert {:ok, %Atendimento{id: id, status: "aguardando"} = atendimento} =
             Fila.criar_atendimento(%{
               "nome" => "Ana",
               "duvida" => "Como funciona o PubSub?",
               "status" => "concluido",
               "id" => -10
             })

    assert {:ok, %Atendimento{id: ^id, status: "aguardando", nome: "Alice"}} =
             Fila.atualizar_atendimento(atendimento, %{
               "nome" => "Alice",
               "status" => "em_atendimento",
               "id" => -20
             })
  end

  test "ordena por criação e usa o identificador quando os horários são iguais" do
    agora = ~U[2026-12-07 12:00:00Z]
    posterior = DateTime.add(agora, 1, :second)
    terceiro = inserir_com_horario("Terceiro", posterior)
    primeiro = inserir_com_horario("Primeiro", agora)
    segundo = inserir_com_horario("Segundo", agora)

    assert %{aguardando: [^primeiro, ^segundo, ^terceiro], total_aguardando: 3} =
             Fila.consultar_fila()

    assert {:ok, %Atendimento{id: id, status: "em_atendimento"}} = Fila.chamar_proximo()
    assert id == primeiro.id
  end

  test "resumir_fila/1 separa os atendimentos sem acessar o banco" do
    ana = %Atendimento{id: 1, nome: "Ana", status: "concluido"}
    bruno = %Atendimento{id: 2, nome: "Bruno", status: "em_atendimento"}
    carla = %Atendimento{id: 3, nome: "Carla", status: "aguardando"}
    davi = %Atendimento{id: 4, nome: "Davi", status: "aguardando"}

    assert Fila.resumir_fila([ana, bruno, carla, davi]) == %{
             aguardando: [carla, davi],
             em_atendimento: bruno,
             total_aguardando: 2,
             total_em_atendimento: 1,
             pode_chamar_proximo: false
           }

    assert %{pode_chamar_proximo: true} = Fila.resumir_fila([ana, carla])
    assert %{pode_chamar_proximo: false} = Fila.resumir_fila([ana])
    assert %{em_atendimento: nil, total_aguardando: 0} = Fila.resumir_fila([])
  end

  test "chama uma pessoa por vez e só permite concluir o atendimento atual" do
    assert {:error, :fila_vazia} = Fila.chamar_proximo()
    {:ok, primeiro} = Fila.criar_atendimento(@parametros)
    {:ok, segundo} = Fila.criar_atendimento(%{@parametros | nome: "Bruno"})

    assert {:error, :transicao_invalida} = Fila.concluir_atendimento(primeiro.id)
    assert {:ok, %Atendimento{id: id, status: "em_atendimento"}} = Fila.chamar_proximo()
    assert id == primeiro.id
    assert {:error, :atendimento_em_andamento} = Fila.chamar_proximo()
    assert {:error, :transicao_invalida} = Fila.concluir_atendimento(segundo.id)

    assert {:ok, %Atendimento{status: "concluido"}} = Fila.concluir_atendimento(primeiro.id)
    assert {:error, :transicao_invalida} = Fila.concluir_atendimento(primeiro.id)
    assert {:ok, %Atendimento{id: id}} = Fila.chamar_proximo()
    assert id == segundo.id
  end

  test "trata identificadores inválidos e registros excluídos" do
    {:ok, atendimento} = Fila.criar_atendimento(@parametros)
    assert {:ok, _} = Fila.excluir_atendimento(atendimento)
    assert {:error, :nao_encontrado} = Fila.concluir_atendimento(atendimento.id)
    assert {:error, :nao_encontrado} = Fila.atualizar_atendimento(atendimento, @parametros)
    assert {:error, :nao_encontrado} = Fila.excluir_atendimento(atendimento)
    assert {:error, :nao_encontrado} = Fila.buscar_atendimento("x")
    assert {:error, :nao_encontrado} = Fila.buscar_atendimento("99999999999999999999999")
  end

  test "notifica inscrições, edições, chamadas, conclusões e exclusões bem-sucedidas" do
    assert :ok = Fila.inscrever()
    assert {:error, :fila_vazia} = Fila.chamar_proximo()
    assert {:error, _} = Fila.criar_atendimento(%{})
    refute_received :fila_atualizada

    assert {:ok, atendimento} = Fila.criar_atendimento(@parametros)
    assert_receive :fila_atualizada
    assert {:ok, atendimento} = Fila.atualizar_atendimento(atendimento, %{nome: "Alice"})
    assert_receive :fila_atualizada
    assert {:ok, _} = Fila.chamar_proximo()
    assert_receive :fila_atualizada
    assert {:error, :atendimento_em_andamento} = Fila.chamar_proximo()
    refute_received :fila_atualizada
    assert {:ok, _} = Fila.concluir_atendimento(atendimento.id)
    assert_receive :fila_atualizada
    assert {:ok, _} = Fila.excluir_atendimento(atendimento)
    assert_receive :fila_atualizada
  end

  defp inserir_com_horario(nome, horario) do
    Repo.insert!(%Atendimento{
      nome: nome,
      duvida: "Dúvida com horário fixo",
      inserted_at: horario,
      updated_at: horario
    })
  end
end
