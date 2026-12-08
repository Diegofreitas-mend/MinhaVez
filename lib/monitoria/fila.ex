defmodule Monitoria.Fila do
  @moduledoc """
  Contexto da fila de monitoria.

  Todo acesso ao banco de dados passa por aqui. A LiveView e o CRUD apenas
  chamam estas funções e mostram o resultado.
  """

  import Ecto.Query

  alias Monitoria.Fila.Atendimento
  alias Monitoria.Repo

  # Tópico do PubSub que as abas abertas em /fila acompanham.
  @topico "fila"

  # Maior valor aceito por uma coluna BIGINT do MySQL.
  @maior_id 9_223_372_036_854_775_807

  ## Regras da monitoria

  def regras do
    [
      "Entre na fila uma vez por dúvida.",
      "Descreva a dúvida de forma objetiva e esteja disponível quando for chamado.",
      "Aguarde sua vez. Os atendimentos seguem a ordem de entrada."
    ]
  end

  ## Consultas

  def listar_atendimentos do
    Atendimento
    |> em_ordem_de_chegada()
    |> Repo.all()
  end

  # O id pode chegar como número ou como texto (vindo da URL ou de um botão).
  def buscar_atendimento(id) when is_binary(id) do
    case Integer.parse(id) do
      {numero, ""} -> buscar_atendimento(numero)
      _texto_invalido -> {:error, :nao_encontrado}
    end
  end

  def buscar_atendimento(id) when is_integer(id) and id > 0 and id <= @maior_id do
    case Repo.get(Atendimento, id) do
      nil -> {:error, :nao_encontrado}
      atendimento -> {:ok, atendimento}
    end
  end

  def buscar_atendimento(_id), do: {:error, :nao_encontrado}

  @doc "Busca todos os atendimentos e monta o resumo exibido na tela da fila."
  def consultar_fila do
    listar_atendimentos()
    |> resumir_fila()
  end

  @doc """
  Função pura: recebe a lista de atendimentos (já em ordem de chegada)
  e separa o que a tela precisa mostrar.
  """
  def resumir_fila(atendimentos) do
    aguardando = filtrar_por_status(atendimentos, "aguardando")
    em_atendimento = filtrar_por_status(atendimentos, "em_atendimento")

    %{
      aguardando: aguardando,
      em_atendimento: List.first(em_atendimento),
      total_aguardando: length(aguardando),
      total_em_atendimento: length(em_atendimento),
      # Só dá para chamar alguém se ninguém estiver sendo atendido e a fila tiver gente.
      pode_chamar_proximo: em_atendimento == [] and aguardando != []
    }
  end

  defp filtrar_por_status(atendimentos, status) do
    Enum.filter(atendimentos, fn atendimento -> atendimento.status == status end)
  end

  ## Cadastro (CRUD)

  @doc "Cria o changeset usado pelos formulários."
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
      # Busca de novo para usar a versão mais recente do registro.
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

  ## Ações do monitor

  @doc "Coloca em atendimento a primeira pessoa que está aguardando."
  def chamar_proximo do
    alterar_fila(fn ->
      case {buscar_em_andamento(), buscar_primeiro_aguardando()} do
        {nil, nil} -> {:error, :fila_vazia}
        {nil, proximo} -> mudar_status(proximo, "em_atendimento")
        {_atual, _proximo} -> {:error, :atendimento_em_andamento}
      end
    end)
  end

  @doc "Marca como concluído o atendimento que está em andamento."
  def concluir_atendimento(id) do
    alterar_fila(fn ->
      case buscar_atendimento(id) do
        {:ok, %Atendimento{status: "em_atendimento"} = atendimento} ->
          mudar_status(atendimento, "concluido")

        {:ok, _outro_status} ->
          {:error, :transicao_invalida}

        {:error, :nao_encontrado} ->
          {:error, :nao_encontrado}
      end
    end)
  end

  defp buscar_em_andamento do
    Atendimento
    |> where(status: "em_atendimento")
    |> limit(1)
    |> Repo.one()
  end

  defp buscar_primeiro_aguardando do
    Atendimento
    |> where(status: "aguardando")
    |> em_ordem_de_chegada()
    |> limit(1)
    |> Repo.one()
  end

  defp mudar_status(atendimento, novo_status) do
    atendimento
    |> Atendimento.changeset_status(novo_status)
    |> Repo.update()
  end

  # Quem chegou primeiro vem primeiro. Em caso de empate no horário, vale o menor id.
  defp em_ordem_de_chegada(consulta) do
    order_by(consulta, asc: :inserted_at, asc: :id)
  end

  ## Tempo real (PubSub)

  @doc "Inscreve o processo atual (uma aba da fila) para receber os avisos."
  def inscrever do
    Phoenix.PubSub.subscribe(Monitoria.PubSub, @topico)
  end

  ## Proteção contra operações simultâneas

  # Toda alteração passa por aqui:
  #   1. abre uma transação;
  #   2. trava a linha de controle da fila (quem chegar depois espera);
  #   3. executa a operação;
  #   4. se deu certo, avisa as abas abertas.
  defp alterar_fila(operacao) do
    Repo.transact(fn ->
      travar_fila()
      operacao.()
    end)
    |> avisar_abas()
  end

  # SELECT id FROM controle_fila WHERE id = 1 FOR UPDATE
  defp travar_fila do
    from(controle in "controle_fila",
      where: controle.id == 1,
      select: controle.id,
      lock: "FOR UPDATE"
    )
    |> Repo.one!()
  end

  defp avisar_abas({:ok, _atendimento} = resultado) do
    Phoenix.PubSub.broadcast(Monitoria.PubSub, @topico, :fila_atualizada)
    resultado
  end

  defp avisar_abas({:error, _motivo} = erro), do: erro
end
