defmodule Monitoria.Fila do
  @moduledoc "Gerencia os atendimentos e publica as alterações da fila."

  import Ecto.Query
  alias Monitoria.Fila.Atendimento
  alias Monitoria.Repo

  @topico "fila"
  @maior_id 9_223_372_036_854_775_807

  def regras do
    [
      "Entre na fila uma vez por dúvida.",
      "Descreva a dúvida de forma objetiva e esteja disponível quando for chamado.",
      "Aguarde sua vez. Os atendimentos seguem a ordem de entrada."
    ]
  end

  def listar_atendimentos do
    Atendimento
    |> order_by(asc: :inserted_at, asc: :id)
    |> Repo.all()
  end

  def buscar_atendimento(id) when is_binary(id) do
    case Integer.parse(id) do
      {numero, ""} -> buscar_atendimento(numero)
      _ -> {:error, :nao_encontrado}
    end
  end

  def buscar_atendimento(id) when is_integer(id) and id > 0 and id <= @maior_id do
    case Repo.get(Atendimento, id) do
      nil -> {:error, :nao_encontrado}
      atendimento -> {:ok, atendimento}
    end
  end

  def buscar_atendimento(_id), do: {:error, :nao_encontrado}

  def validar_atendimento(atendimento, parametros \\ %{}) do
    Atendimento.changeset(atendimento, parametros)
  end

  def criar_atendimento(parametros) do
    alterar_fila(fn ->
      %Atendimento{}
      |> Atendimento.changeset(parametros)
      |> Repo.insert()
    end)
  end

  def atualizar_atendimento(%Atendimento{id: id}, parametros) do
    alterar_fila(fn ->
      with {:ok, atendimento} <- buscar_atendimento(id) do
        atendimento
        |> Atendimento.changeset(parametros)
        |> Repo.update()
      end
    end)
  end

  def excluir_atendimento(%Atendimento{id: id}), do: excluir_atendimento(id)

  def excluir_atendimento(id) do
    alterar_fila(fn ->
      with {:ok, atendimento} <- buscar_atendimento(id) do
        Repo.delete(atendimento)
      end
    end)
  end

  def consultar_fila do
    {aguardando, em_atendimento} =
      Atendimento
      |> where([atendimento], atendimento.status in ["aguardando", "em_atendimento"])
      |> order_by(asc: :inserted_at, asc: :id)
      |> Repo.all()
      |> Enum.split_with(&(&1.status == "aguardando"))

    %{
      aguardando: aguardando,
      em_atendimento: List.first(em_atendimento),
      total_aguardando: length(aguardando),
      total_em_atendimento: length(em_atendimento)
    }
  end

  def chamar_proximo do
    alterar_fila(fn ->
      case Repo.exists?(where(Atendimento, status: "em_atendimento")) do
        true ->
          {:error, :atendimento_em_andamento}

        false ->
          Atendimento
          |> where(status: "aguardando")
          |> order_by(asc: :inserted_at, asc: :id)
          |> limit(1)
          |> Repo.one()
          |> chamar()
      end
    end)
  end

  def concluir_atendimento(id) do
    alterar_fila(fn ->
      case buscar_atendimento(id) do
        {:ok, %Atendimento{status: "em_atendimento"} = atendimento} ->
          gravar_status(atendimento, "concluido")

        {:ok, %Atendimento{}} ->
          {:error, :transicao_invalida}

        {:error, motivo} ->
          {:error, motivo}
      end
    end)
  end

  def inscrever do
    Phoenix.PubSub.subscribe(Monitoria.PubSub, @topico)
  end

  defp chamar(%Atendimento{status: "aguardando"} = atendimento) do
    gravar_status(atendimento, "em_atendimento")
  end

  defp chamar(nil), do: {:error, :fila_vazia}

  defp gravar_status(atendimento, status) do
    atendimento
    |> Atendimento.changeset_status(status)
    |> Repo.update()
  end

  defp alterar_fila(operacao) do
    Repo.transact(fn ->
      # Todas as alterações adquirem esta trava antes de consultar a fila.
      from(controle in "controle_fila",
        where: controle.id == 1,
        select: controle.id,
        lock: "FOR UPDATE"
      )
      |> Repo.one!()

      operacao.()
    end)
    |> transmitir()
  end

  defp transmitir({:ok, _atendimento} = resultado) do
    Phoenix.PubSub.broadcast(Monitoria.PubSub, @topico, :fila_atualizada)
    resultado
  end

  defp transmitir({:error, _motivo} = erro), do: erro
end
