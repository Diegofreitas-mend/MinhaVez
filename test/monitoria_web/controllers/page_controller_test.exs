defmodule MonitoriaWeb.PageControllerTest do
  use MonitoriaWeb.ConnCase

  test "a página inicial redireciona para a fila", %{conn: conn} do
    assert redirected_to(get(conn, ~p"/")) == ~p"/fila"
  end

  test "a página de regras lista as três orientações", %{conn: conn} do
    resposta = conn |> get(~p"/regras") |> html_response(200)
    assert resposta =~ "Regras da monitoria"
    assert resposta =~ "Entre na fila uma vez por dúvida."
    assert resposta =~ "Descreva a dúvida de forma objetiva"
    assert resposta =~ "Aguarde sua vez."
  end
end
