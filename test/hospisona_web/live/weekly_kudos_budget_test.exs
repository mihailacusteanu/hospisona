defmodule HospisonaWeb.WeeklyKudosBudgetTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures
  import Hospisona.ChatFixtures
  import Hospisona.FeedFixtures
  import Hospisona.KudosFixtures

  alias Hospisona.Kudos

  describe "spending the budget" do
    test "after giving 2 kudos this week I can see I have 1 left to give", %{conn: conn} do
      me = user_fixture()
      receiver = user_fixture()
      for _ <- 1..2, do: kudo_fixture(me, receiver)

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert has_element?(lv, "#kudos-budget", "1")
      assert has_element?(lv, "#kudos-budget", "kudos left")
    end

    test "the budget indicator updates after giving kudos", %{conn: conn} do
      me = user_fixture()
      post = post_fixture(user_scope_fixture(user_fixture()))

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert has_element?(lv, "#kudos-budget", "3")

      lv |> element("#give-kudos-post-#{post.id}") |> render_click()

      assert has_element?(lv, "#kudos-budget", "2")
    end

    test "the budget indicator is also visible in chat", %{conn: conn} do
      me = user_fixture()

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat")

      assert has_element?(lv, "#kudos-budget", "3")
    end
  end

  describe "budget exhausted" do
    test "a fourth kudos from a feed post is not allowed and the budget shows as spent",
         %{conn: conn} do
      me = user_fixture()
      author = user_fixture()
      post = post_fixture(user_scope_fixture(author))
      for _ <- 1..3, do: kudo_fixture(me, user_fixture())

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert has_element?(lv, "#kudos-budget", "budget spent")

      lv |> element("#give-kudos-post-#{post.id}") |> render_click()

      assert Kudos.received_count(author) == 0
      assert render(lv) =~ "spent all"
    end

    test "a fourth kudos from a dm is not allowed", %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture()
      conversation = conversation_fixture([me, colleague])
      for _ <- 1..3, do: kudo_fixture(me, user_fixture())

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat/#{conversation.id}")

      assert has_element?(lv, "#kudos-budget", "budget spent")

      lv |> element("#give-kudos-dm") |> render_click()

      assert Kudos.received_count(colleague) == 0
      assert render(lv) =~ "spent all"
    end
  end

  describe "budget resets on Monday" do
    test "kudos spent last week leave me with 3 to give this week", %{conn: conn} do
      me = user_fixture()
      author = user_fixture()
      post = post_fixture(user_scope_fixture(author))
      last_week = DateTime.add(current_week_start(), -1, :day)
      for _ <- 1..3, do: kudo_fixture(me, user_fixture(), inserted_at: last_week)

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert has_element?(lv, "#kudos-budget", "3")

      lv |> element("#give-kudos-post-#{post.id}") |> render_click()

      assert Kudos.received_count(author) == 1
    end
  end
end
