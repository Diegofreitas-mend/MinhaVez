defmodule MonitoriaWeb.PageController do
  use MonitoriaWeb, :controller

  def inicio(conn, _params) do
    redirect(conn, to: ~p"/fila")
  end

  def regras(conn, _params) do
    regras = [
      "Entre na fila uma vez por dúvida.",
      "Descreva a dúvida de forma objetiva e esteja disponível quando for chamado.",
      "Aguarde sua vez. Os atendimentos seguem a ordem de entrada."
    ]

    render(conn, :regras, regras: regras, page_title: "Regras")
  end
end
