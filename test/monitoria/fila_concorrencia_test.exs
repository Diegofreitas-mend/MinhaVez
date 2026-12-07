defmodule Monitoria.FilaConcorrenciaTest do
  use ExUnit.Case, async: false

  import Ecto.Query
  alias Ecto.Adapters.SQL.Sandbox
  alias Monitoria.Fila
  alias Monitoria.Fila.Atendimento
  alias Monitoria.Repo

  setup do
    {primeiro, segundo} =
      Sandbox.unboxed_run(Repo, fn ->
        {:ok, primeiro} = Fila.criar_atendimento(%{nome: "Ana", duvida: "Primeira dúvida"})
        {:ok, segundo} = Fila.criar_atendimento(%{nome: "Bruno", duvida: "Segunda dúvida"})
        {primeiro, segundo}
      end)

    on_exit(fn ->
      ids = [primeiro.id, segundo.id]

      Sandbox.unboxed_run(Repo, fn ->
        from(atendimento in Atendimento, where: atendimento.id in ^ids)
        |> Repo.delete_all()
      end)
    end)

    {:ok, primeiro: primeiro, segundo: segundo}
  end

  test "duas chamadas simultâneas só ativam o primeiro atendimento", %{
    primeiro: primeiro,
    segundo: segundo
  } do
    id = primeiro.id
    resultados = executar_em_paralelo(&Fila.chamar_proximo/0)

    assert [{:ok, %Atendimento{id: ^id, status: "em_atendimento"}}] =
             Enum.filter(resultados, &match?({:ok, _}, &1))

    assert {:error, :atendimento_em_andamento} in resultados

    assert %{
             em_atendimento: %Atendimento{id: ^id},
             total_em_atendimento: 1,
             aguardando: [restante]
           } =
             Sandbox.unboxed_run(Repo, &Fila.consultar_fila/0)

    assert restante.id == segundo.id
  end

  test "duas conclusões simultâneas só confirmam a operação uma vez", %{primeiro: primeiro} do
    id = primeiro.id

    assert {:ok, %Atendimento{id: ^id}} =
             Sandbox.unboxed_run(Repo, &Fila.chamar_proximo/0)

    resultados = executar_em_paralelo(fn -> Fila.concluir_atendimento(id) end)

    assert [{:ok, %Atendimento{id: ^id, status: "concluido"}}] =
             Enum.filter(resultados, &match?({:ok, _}, &1))

    assert {:error, :transicao_invalida} in resultados

    assert %{em_atendimento: nil, total_em_atendimento: 0} =
             Sandbox.unboxed_run(Repo, &Fila.consultar_fila/0)
  end

  defp executar_em_paralelo(operacao) do
    supervisor = start_supervised!(Task.Supervisor)
    teste = self()

    tarefas =
      for _ <- 1..2 do
        Task.Supervisor.async_nolink(supervisor, fn ->
          Sandbox.unboxed_run(Repo, fn ->
            %{rows: [[conexao]]} = Repo.query!("SELECT CONNECTION_ID()")
            send(teste, {:pronta, self(), conexao})

            receive do
              :iniciar -> operacao.()
            after
              5_000 -> flunk("A operação concorrente não recebeu o sinal para iniciar.")
            end
          end)
        end)
      end

    [primeira, segunda] = Enum.map(tarefas, & &1.pid)
    assert_receive {:pronta, ^primeira, primeira_conexao}, 5_000
    assert_receive {:pronta, ^segunda, segunda_conexao}, 5_000
    refute primeira_conexao == segunda_conexao

    Enum.each(tarefas, &send(&1.pid, :iniciar))
    Task.await_many(tarefas, 10_000)
  end
end
