defmodule HospisonaWeb.GivingKudosTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures
  import Hospisona.ChatFixtures
  import Hospisona.FeedFixtures
  import Hospisona.KudosFixtures

  alias Hospisona.Kudos
  alias Hospisona.Repo

  describe "giving kudos from a feed post" do
    test "clicking the give kudos action gives the author one kudos from me", %{conn: conn} do
      author = user_fixture(%{name: "Bogdan Author"})
      post = post_fixture(user_scope_fixture(author))
      me = user_fixture()

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      lv
      |> element("#give-kudos-post-#{post.id}")
      |> render_click()

      assert weekly_board_count(author) == 1
      assert [kudo] = Repo.all(Kudos.Kudo)
      assert kudo.giver_id == me.id
      assert kudo.receiver_id == author.id
    end

    test "my own post has no give kudos action", %{conn: conn} do
      me = user_fixture()
      my_post = post_fixture(user_scope_fixture(me))
      colleague_post = post_fixture(user_scope_fixture(user_fixture()))

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      refute has_element?(lv, "#give-kudos-post-#{my_post.id}")
      assert has_element?(lv, "#give-kudos-post-#{colleague_post.id}")
    end
  end

  describe "giving kudos from a dm" do
    test "clicking the give kudos action gives the colleague one kudos from me", %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture(%{name: "Carmen Colleague"})
      conversation = conversation_fixture([me, colleague])

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat/#{conversation.id}")

      lv
      |> element("#give-kudos-dm")
      |> render_click()

      assert weekly_board_count(colleague) == 1
      assert [kudo] = Repo.all(Kudos.Kudo)
      assert kudo.giver_id == me.id
      assert kudo.receiver_id == colleague.id
    end

    test "the public channel has no give kudos action", %{conn: conn} do
      me = user_fixture()
      channel = conversation_fixture([me, user_fixture()], type: :channel)

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat/#{channel.id}")

      refute has_element?(lv, "#give-kudos-dm")
    end
  end

  describe "the giver is not shown" do
    test "the receiver's app never shows who gave the kudos", %{conn: conn} do
      giver = user_fixture(%{name: "Secret Giver"})
      receiver = user_fixture()
      conversation = conversation_fixture([giver, receiver])

      giver_conn = log_in_user(Phoenix.ConnTest.build_conn(), giver)
      {:ok, giver_lv, _html} = live(giver_conn, ~p"/chat/#{conversation.id}")
      giver_lv |> element("#give-kudos-dm") |> render_click()

      assert weekly_board_count(receiver) == 1

      conn = log_in_user(conn, receiver)
      {:ok, lv, _html} = live(conn, ~p"/kudos")

      # The board lists the giver only as a fellow staff member with their own
      # received count — nothing ties them to the kudos they gave.
      assert has_element?(
               lv,
               ~s|#kudos-board-row-#{receiver.id} [data-role="kudos-count"]|,
               "1"
             )

      refute has_element?(lv, "#kudos-board-row-#{receiver.id}", "Secret Giver")

      assert has_element?(
               lv,
               ~s|#kudos-board-row-#{giver.id} [data-role="kudos-count"]|,
               "0"
             )
    end
  end
end
