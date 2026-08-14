defmodule HospisonaWeb.AppNavigationTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures

  setup %{conn: conn} do
    user = user_fixture()
    %{conn: log_in_user(conn, user), user: user}
  end

  describe "top navigation" do
    test "shows Feed, Chat and Kudos board tabs", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert has_element?(lv, ~s|nav[aria-label="Main"] a[href="/feed"]|, "Feed")
      assert has_element?(lv, ~s|nav[aria-label="Main"] a[href="/chat"]|, "Chat")
      assert has_element?(lv, ~s|nav[aria-label="Main"] a[href="/kudos"]|, "Kudos board")
    end

    test "shows exactly three tabs, nothing more", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/feed")

      tab_count =
        render(lv)
        |> LazyHTML.from_fragment()
        |> LazyHTML.query(~s|nav[aria-label="Main"] a|)
        |> Enum.count()

      assert tab_count == 3
    end

    test "shows who I am logged in as", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert has_element?(lv, "header", user.email)
    end

    test "shows my name instead of my email when I have one", %{conn: conn} do
      user = user_fixture(name: "Ana Petrescu", job_title: "Front Desk Receptionist")
      conn = log_in_user(conn, user)

      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert has_element?(lv, "header", "Ana Petrescu")
      refute has_element?(lv, "header", user.email)
    end

    test "falls back to my email when I have no name", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert is_nil(user.name)
      assert has_element?(lv, "header", user.email)
    end

    test "lets me log out from the navigation", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert has_element?(
               lv,
               ~s|header a[href="/users/log-out"][data-method="delete"]|,
               "Log out"
             )
    end

    test "is also present on the chat page", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/chat")

      assert has_element?(lv, ~s|nav[aria-label="Main"] a[href="/feed"]|, "Feed")
    end
  end
end
