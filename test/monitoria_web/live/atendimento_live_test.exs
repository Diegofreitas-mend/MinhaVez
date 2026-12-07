defmodule MonitoriaWeb.AtendimentoLiveTest do
  use MonitoriaWeb.ConnCase

  import Phoenix.LiveViewTest
  import Monitoria.FilaFixtures

  @create_attrs %{nome: "some nome", duvida: "some duvida"}
  @update_attrs %{nome: "some updated nome", duvida: "some updated duvida"}
  @invalid_attrs %{nome: nil, duvida: nil}
  defp create_atendimento(_) do
    atendimento = atendimento_fixture()

    %{atendimento: atendimento}
  end

  describe "Index" do
    setup [:create_atendimento]

    test "lists all atendimentos", %{conn: conn, atendimento: atendimento} do
      {:ok, _index_live, html} = live(conn, ~p"/atendimentos")

      assert html =~ "Listing Atendimentos"
      assert html =~ atendimento.nome
    end

    test "saves new atendimento", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/atendimentos")

      assert {:ok, form_live, _} =
               index_live
               |> element("a", "New Atendimento")
               |> render_click()
               |> follow_redirect(conn, ~p"/atendimentos/new")

      assert render(form_live) =~ "New Atendimento"

      assert form_live
             |> form("#atendimento-form", atendimento: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, index_live, _html} =
               form_live
               |> form("#atendimento-form", atendimento: @create_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/atendimentos")

      html = render(index_live)
      assert html =~ "Atendimento created successfully"
      assert html =~ "some nome"
    end

    test "updates atendimento in listing", %{conn: conn, atendimento: atendimento} do
      {:ok, index_live, _html} = live(conn, ~p"/atendimentos")

      assert {:ok, form_live, _html} =
               index_live
               |> element("#atendimentos-#{atendimento.id} a", "Edit")
               |> render_click()
               |> follow_redirect(conn, ~p"/atendimentos/#{atendimento}/edit")

      assert render(form_live) =~ "Edit Atendimento"

      assert form_live
             |> form("#atendimento-form", atendimento: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, index_live, _html} =
               form_live
               |> form("#atendimento-form", atendimento: @update_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/atendimentos")

      html = render(index_live)
      assert html =~ "Atendimento updated successfully"
      assert html =~ "some updated nome"
    end

    test "deletes atendimento in listing", %{conn: conn, atendimento: atendimento} do
      {:ok, index_live, _html} = live(conn, ~p"/atendimentos")

      assert index_live |> element("#atendimentos-#{atendimento.id} a", "Delete") |> render_click()
      refute has_element?(index_live, "#atendimentos-#{atendimento.id}")
    end
  end

  describe "Show" do
    setup [:create_atendimento]

    test "displays atendimento", %{conn: conn, atendimento: atendimento} do
      {:ok, _show_live, html} = live(conn, ~p"/atendimentos/#{atendimento}")

      assert html =~ "Show Atendimento"
      assert html =~ atendimento.nome
    end

    test "updates atendimento and returns to show", %{conn: conn, atendimento: atendimento} do
      {:ok, show_live, _html} = live(conn, ~p"/atendimentos/#{atendimento}")

      assert {:ok, form_live, _} =
               show_live
               |> element("a", "Edit")
               |> render_click()
               |> follow_redirect(conn, ~p"/atendimentos/#{atendimento}/edit?return_to=show")

      assert render(form_live) =~ "Edit Atendimento"

      assert form_live
             |> form("#atendimento-form", atendimento: @invalid_attrs)
             |> render_change() =~ "can&#39;t be blank"

      assert {:ok, show_live, _html} =
               form_live
               |> form("#atendimento-form", atendimento: @update_attrs)
               |> render_submit()
               |> follow_redirect(conn, ~p"/atendimentos/#{atendimento}")

      html = render(show_live)
      assert html =~ "Atendimento updated successfully"
      assert html =~ "some updated nome"
    end
  end
end
