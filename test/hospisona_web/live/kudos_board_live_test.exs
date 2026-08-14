defmodule HospisonaWeb.KudosBoardLiveTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures

  describe "Kudos board page" do
    test "redirects to log in when not authenticated", %{conn: conn} do
      assert {:error, {:redirect, %{to: path, flash: flash}}} = live(conn, ~p"/kudos")
      assert path == ~p"/users/log-in"
      assert %{"error" => "You must log in to access this page."} = flash
    end

    test "renders the kudos board for a logged in user", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      {:ok, lv, _html} = live(conn, ~p"/kudos")

      assert has_element?(lv, "#kudos-board")
    end
  end
end
