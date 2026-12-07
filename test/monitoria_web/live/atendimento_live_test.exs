defmodule MonitoriaWeb.AtendimentoLiveTest do
  use MonitoriaWeb.ConnCase

  import Phoenix.LiveViewTest
  import Monitoria.FilaFixtures

  @parametros_novos %{nome: "Ana Maria", duvida: "Dúvida nova"}
  @parametros_editados %{nome: "Ana Paula", duvida: "Dúvida revisada"}
  @parametros_invalidos %{nome: nil, duvida: nil}
  defp preparar_atendimento(_) do
    atendimento = atendimento_de_teste()

    %{atendimento: atendimento}
  end

  describe "Listagem" do
    setup [:preparar_atendimento]

    test "lista todos os atendimentos", %{conn: conn, atendimento: atendimento} do
      {:ok, _listagem, html} = live(conn, ~p"/atendimentos")

      assert html =~ "Atendimentos"
      assert html =~ atendimento.nome
    end

    test "cadastra um atendimento", %{conn: conn} do
      {:ok, listagem, _html} = live(conn, ~p"/atendimentos")

      assert {:ok, formulario, _} =
               listagem
               |> element("a", "Novo atendimento")
               |> render_click()
               |> follow_redirect(conn, ~p"/atendimentos/new")

      assert render(formulario) =~ "Novo atendimento"

      assert formulario
             |> form("#atendimento-form", atendimento: @parametros_invalidos)
             |> render_change() =~ "preencha este campo"

      assert {:ok, listagem, _html} =
               formulario
               |> form("#atendimento-form", atendimento: @parametros_novos)
               |> render_submit()
               |> follow_redirect(conn, ~p"/atendimentos")

      html = render(listagem)
      assert html =~ "Atendimento cadastrado."
      assert html =~ "Ana Maria"
    end

    test "edita a partir da listagem", %{conn: conn, atendimento: atendimento} do
      {:ok, listagem, _html} = live(conn, ~p"/atendimentos")

      assert {:ok, formulario, _html} =
               listagem
               |> element("#atendimentos-#{atendimento.id} a", "Editar")
               |> render_click()
               |> follow_redirect(conn, ~p"/atendimentos/#{atendimento}/edit")

      assert render(formulario) =~ "Editar atendimento"

      assert formulario
             |> form("#atendimento-form", atendimento: @parametros_invalidos)
             |> render_change() =~ "preencha este campo"

      assert {:ok, listagem, _html} =
               formulario
               |> form("#atendimento-form", atendimento: @parametros_editados)
               |> render_submit()
               |> follow_redirect(conn, ~p"/atendimentos")

      html = render(listagem)
      assert html =~ "Atendimento atualizado."
      assert html =~ "Ana Paula"
    end

    test "exclui a partir da listagem", %{conn: conn, atendimento: atendimento} do
      {:ok, listagem, _html} = live(conn, ~p"/atendimentos")

      assert listagem
             |> element("#atendimentos-#{atendimento.id} button", "Excluir")
             |> render_click()

      refute has_element?(listagem, "#atendimentos-#{atendimento.id}")
    end
  end

  describe "Detalhes" do
    setup [:preparar_atendimento]

    test "exibe o detalhe do atendimento", %{conn: conn, atendimento: atendimento} do
      {:ok, _detalhes, html} = live(conn, ~p"/atendimentos/#{atendimento}")

      assert html =~ "Detalhes do atendimento"
      assert html =~ atendimento.nome
    end

    test "edita e retorna aos detalhes", %{conn: conn, atendimento: atendimento} do
      {:ok, detalhes, _html} = live(conn, ~p"/atendimentos/#{atendimento}")

      assert {:ok, formulario, _} =
               detalhes
               |> element("a", "Editar atendimento")
               |> render_click()
               |> follow_redirect(conn, ~p"/atendimentos/#{atendimento}/edit?voltar=detalhes")

      assert render(formulario) =~ "Editar atendimento"

      assert formulario
             |> form("#atendimento-form", atendimento: @parametros_invalidos)
             |> render_change() =~ "preencha este campo"

      assert {:ok, detalhes, _html} =
               formulario
               |> form("#atendimento-form", atendimento: @parametros_editados)
               |> render_submit()
               |> follow_redirect(conn, ~p"/atendimentos/#{atendimento}")

      html = render(detalhes)
      assert html =~ "Atendimento atualizado."
      assert html =~ "Ana Paula"
    end
  end

  test "redireciona tentativas de ver e editar registros inexistentes", %{conn: conn} do
    for caminho <- [~p"/atendimentos/0", ~p"/atendimentos/0/edit"] do
      assert {:error, {:redirect, %{to: destino, flash: flash}}} = live(conn, caminho)
      assert destino == ~p"/atendimentos"
      assert flash["error"] == "Atendimento não encontrado."
    end
  end

  test "trata a exclusão concorrente de um registro que estava listado", %{conn: conn} do
    atendimento = atendimento_de_teste()
    {:ok, listagem, _html} = live(conn, ~p"/atendimentos")
    assert {:ok, _} = Monitoria.Fila.excluir_atendimento(atendimento)

    assert listagem
           |> element("#atendimentos-#{atendimento.id} button", "Excluir")
           |> render_click() =~ "Atendimento não encontrado."

    refute has_element?(listagem, "#atendimentos-#{atendimento.id}")
  end
end
