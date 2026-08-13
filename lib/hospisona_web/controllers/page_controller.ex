defmodule HospisonaWeb.PageController do
  use HospisonaWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
