defmodule HospisonaWeb.PageController do
  use HospisonaWeb, :controller

  def home(conn, _params) do
    if conn.assigns.current_scope do
      redirect(conn, to: ~p"/feed")
    else
      render(conn, :home)
    end
  end
end
