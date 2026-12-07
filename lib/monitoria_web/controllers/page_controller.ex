defmodule MonitoriaWeb.PageController do
  use MonitoriaWeb, :controller

  alias Monitoria.Fila

  def inicio(conn, _params) do
    redirect(conn, to: ~p"/fila")
  end

  def regras(conn, _params) do
    render(conn, :regras, regras: Fila.regras(), page_title: "Regras")
  end
end
