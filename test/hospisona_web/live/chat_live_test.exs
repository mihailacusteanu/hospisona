defmodule HospisonaWeb.ChatLiveTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures

  describe "Chat page" do
    test "redirects to log in when not authenticated", %{conn: conn} do
      assert {:error, {:redirect, %{to: path, flash: flash}}} = live(conn, ~p"/chat")
      assert path == ~p"/users/log-in"
      assert %{"error" => "You must log in to access this page."} = flash
    end

    test "renders the chat for a logged in user", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      {:ok, lv, _html} = live(conn, ~p"/chat")

      assert has_element?(lv, "#chat")
    end
  end
end
