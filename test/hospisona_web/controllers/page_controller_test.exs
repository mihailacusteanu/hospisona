defmodule HospisonaWeb.PageControllerTest do
  use HospisonaWeb.ConnCase

  import Hospisona.AccountsFixtures

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Peace of mind from prototype to production"
  end

  test "GET / lands a logged in user on the feed", %{conn: conn} do
    conn =
      conn
      |> log_in_user(user_fixture())
      |> get(~p"/")

    assert redirected_to(conn) == ~p"/feed"
  end
end
