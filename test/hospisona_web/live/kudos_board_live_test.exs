defmodule HospisonaWeb.KudosBoardLiveTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures
  import Hospisona.KudosFixtures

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

    test "shows staff members with their weekly counts, highest first", %{conn: conn} do
      giver = user_fixture(%{name: "Grace Giver"})
      star = user_fixture(%{name: "Sam Star"})
      runner_up = user_fixture(%{name: "Rae Runner"})

      for _ <- 1..2, do: kudo_fixture(giver, star)
      kudo_fixture(giver, runner_up)

      conn = log_in_user(conn, giver)
      {:ok, lv, html} = live(conn, ~p"/kudos")

      assert has_element?(lv, "#kudos-board-row-#{star.id}", "Sam Star")
      assert has_element?(lv, ~s|#kudos-board-row-#{star.id} [data-role="kudos-count"]|, "2")

      assert has_element?(lv, "#kudos-board-row-#{runner_up.id}", "Rae Runner")

      assert has_element?(
               lv,
               ~s|#kudos-board-row-#{runner_up.id} [data-role="kudos-count"]|,
               "1"
             )

      {star_pos, _} = :binary.match(html, "kudos-board-row-#{star.id}")
      {runner_up_pos, _} = :binary.match(html, "kudos-board-row-#{runner_up.id}")
      {giver_pos, _} = :binary.match(html, "kudos-board-row-#{giver.id}")
      assert star_pos < runner_up_pos
      assert runner_up_pos < giver_pos
    end

    test "counts kudos for the current week only", %{conn: conn} do
      giver = user_fixture()
      colleague = user_fixture(%{name: "Lea Lastweek"})
      last_week = DateTime.add(current_week_start(), -1, :day)

      for _ <- 1..5, do: kudo_fixture(giver, colleague, inserted_at: last_week)

      conn = log_in_user(conn, giver)
      {:ok, lv, _html} = live(conn, ~p"/kudos")

      assert has_element?(
               lv,
               ~s|#kudos-board-row-#{colleague.id} [data-role="kudos-count"]|,
               "0"
             )
    end

    test "updates a colleague's count and position live when they receive kudos", %{conn: conn} do
      viewer = user_fixture(%{name: "Vera Viewer"})
      giver = user_fixture(%{name: "Grace Giver"})
      star = user_fixture(%{name: "Sam Star"})
      climber = user_fixture(%{name: "Cleo Climber"})

      for _ <- 1..2, do: kudo_fixture(giver, star)
      kudo_fixture(giver, climber)

      conn = log_in_user(conn, viewer)
      {:ok, lv, html} = live(conn, ~p"/kudos")

      {star_pos, _} = :binary.match(html, "kudos-board-row-#{star.id}")
      {climber_pos, _} = :binary.match(html, "kudos-board-row-#{climber.id}")
      assert star_pos < climber_pos

      second_giver = user_fixture(%{name: "Gil Giver"})

      for _ <- 1..2 do
        {:ok, _} = Hospisona.Kudos.give_kudos(user_scope_fixture(second_giver), climber)
      end

      html = render(lv)

      assert has_element?(
               lv,
               ~s|#kudos-board-row-#{climber.id} [data-role="kudos-count"]|,
               "3"
             )

      {star_pos, _} = :binary.match(html, "kudos-board-row-#{star.id}")
      {climber_pos, _} = :binary.match(html, "kudos-board-row-#{climber.id}")
      assert climber_pos < star_pos
    end

    test "the live update never reveals who gave the kudos", %{conn: conn} do
      viewer = user_fixture(%{name: "Vera Viewer"})
      giver = user_fixture(%{name: "Grace Giver"})
      receiver = user_fixture(%{name: "Sam Star"})

      conn = log_in_user(conn, viewer)
      {:ok, lv, _html} = live(conn, ~p"/kudos")

      {:ok, _} = Hospisona.Kudos.give_kudos(user_scope_fixture(giver), receiver)

      render(lv)

      assert has_element?(lv, ~s|#kudos-board-row-#{receiver.id} [data-role="kudos-count"]|, "1")
      refute has_element?(lv, "#kudos-board-row-#{receiver.id}", "Grace Giver")
    end

    test "never reveals who gave any kudos", %{conn: conn} do
      giver = user_fixture(%{name: "Grace Giver"})
      receiver = user_fixture(%{name: "Sam Star"})

      kudo_fixture(giver, receiver)

      conn = log_in_user(conn, receiver)
      {:ok, lv, _html} = live(conn, ~p"/kudos")

      assert has_element?(lv, ~s|#kudos-board-row-#{receiver.id} [data-role="kudos-count"]|, "1")
      refute has_element?(lv, "#kudos-board-row-#{receiver.id}", "Grace Giver")
    end
  end
end
