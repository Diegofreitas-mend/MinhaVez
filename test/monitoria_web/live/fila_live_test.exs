defmodule MonitoriaWeb.FilaLiveTest do
  use MonitoriaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  alias Monitoria.Fila

  test "exibe estados vazios e valida o formulário", %{conn: conn} do
    {:ok, aba, html} = live(conn, ~p"/fila")

    assert html =~ "Nenhuma pessoa aguardando."
    assert html =~ "Nenhum atendimento em andamento."
    assert has_element?(aba, "#chamar-proximo[disabled]")

    assert aba
           |> form("#formulario-fila", atendimento: %{nome: "A", duvida: ""})
           |> render_submit() =~ "informe pelo menos 2 caracteres"

    assert has_element?(aba, "#formulario-fila", "preencha este campo")
  end

  test "exibe regras e ações de atendimento na tela inicial", %{conn: conn} do
    {:ok, aba, _html} = live(conn, ~p"/fila")

    assert has_element?(aba, "nav a[href='/fila']", "Fila")
    refute has_element?(aba, "nav a", "Regras")
    refute has_element?(aba, "nav a", "Atendimentos")
    assert has_element?(aba, "#regras-inicio li:nth-child(3)", "Aguarde sua vez.")
    assert has_element?(aba, "#atendimentos-inicio", "Nenhum atendimento cadastrado.")

    {:ok, atendimento} = Fila.criar_atendimento(%{nome: "Alice", duvida: "Dúvida de Elixir"})
    linha = "#atendimentos-inicio #atendimentos-#{atendimento.id}"

    assert has_element?(aba, linha, "Alice")
    assert has_element?(aba, linha <> " a[href='/atendimentos/#{atendimento.id}/edit']", "Editar")

    aba |> element(linha <> " button", "Excluir") |> render_click()

    refute has_element?(aba, linha)
    assert has_element?(aba, "#atendimentos-inicio", "Nenhum atendimento cadastrado.")
  end

  test "sincroniza entrada, edição, exclusão, chamada e conclusão entre duas abas", %{conn: conn} do
    {:ok, primeira_aba, _html} = live(conn, ~p"/fila")
    {:ok, segunda_aba, _html} = live(conn, ~p"/fila")

    primeira_aba
    |> form("#formulario-fila", atendimento: %{nome: "Ana", duvida: "Dúvida de Elixir"})
    |> render_submit()

    assert has_element?(primeira_aba, "#lista-espera > li:only-child", "Ana")
    assert has_element?(segunda_aba, "#lista-espera > li:only-child", "Ana")
    assert has_element?(segunda_aba, "#total-aguardando", "1")
    refute has_element?(primeira_aba, "#atendimento_nome[value='Ana']")

    {:ok, segundo} = Fila.criar_atendimento(%{nome: "Bruno", duvida: "Dúvida de Ecto"})
    assert has_element?(segunda_aba, "#lista-espera > li:nth-child(2)", "Bruno")
    assert has_element?(segunda_aba, "#lista-espera [aria-label='Posição 2']")

    {:ok, segundo} = Fila.atualizar_atendimento(segundo, %{nome: "Bruna"})
    assert has_element?(primeira_aba, "#lista-espera", "Bruna")
    assert has_element?(segunda_aba, "#lista-espera", "Bruna")

    {:ok, _atendimento} = Fila.excluir_atendimento(segundo)
    refute has_element?(segunda_aba, "#lista-espera", "Bruna")

    primeira_aba |> element("#chamar-proximo") |> render_click()
    assert has_element?(segunda_aba, "#atendimento-atual", "Ana")
    assert has_element?(segunda_aba, "#atendimentos td", "Em atendimento")
    assert has_element?(segunda_aba, "#total-em-atendimento", "1")
    assert has_element?(segunda_aba, "#chamar-proximo[disabled]")
    refute has_element?(primeira_aba, "#lista-espera")

    segunda_aba |> element("#concluir-atendimento") |> render_click()
    assert has_element?(primeira_aba, "#atendimento-atual", "Nenhum atendimento em andamento.")
    assert has_element?(primeira_aba, "#total-em-atendimento", "0")
    assert has_element?(primeira_aba, "#atendimentos td", "Concluído")
  end
end
