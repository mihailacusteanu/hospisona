defmodule HospisonaWeb.RealTimeMessageDeliveryTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures
  import Hospisona.ChatFixtures

  alias Hospisona.Chat

  describe "messages appear instantly" do
    test "the other user sees a dm message appear without refreshing", %{conn: conn} do
      sender = user_fixture()
      receiver = user_fixture()
      dm = conversation_fixture([sender, receiver])

      {:ok, receiver_lv, _html} = live(log_in_user(conn, receiver), ~p"/chat/#{dm.id}")
      {:ok, sender_lv, _html} = live(log_in_user(conn, sender), ~p"/chat/#{dm.id}")

      sender_lv
      |> form("#message-form", message: %{body: "room 12 needs fresh towels"})
      |> render_submit()

      assert has_element?(receiver_lv, "#messages", "room 12 needs fresh towels")
    end

    test "the other user sees a channel message appear without refreshing", %{conn: conn} do
      {:ok, _channel} = Chat.join_public_channel(sender = user_fixture())
      {:ok, channel} = Chat.join_public_channel(receiver = user_fixture())

      {:ok, receiver_lv, _html} = live(log_in_user(conn, receiver), ~p"/chat/#{channel.id}")
      {:ok, sender_lv, _html} = live(log_in_user(conn, sender), ~p"/chat/#{channel.id}")

      sender_lv
      |> form("#message-form", message: %{body: "walk-in group of 10 at 7pm"})
      |> render_submit()

      assert has_element?(receiver_lv, "#messages", "walk-in group of 10 at 7pm")
    end
  end

  describe "no cross talk between conversations" do
    test "a message sent in conversation B changes nothing in my view of conversation A",
         %{conn: conn} do
      me = user_fixture()
      colleague_a = user_fixture()
      colleague_b = user_fixture()
      conversation_a = conversation_fixture([me, colleague_a])
      conversation_b = conversation_fixture([me, colleague_b])

      {:ok, lv, _html} = live(log_in_user(conn, me), ~p"/chat/#{conversation_a.id}")
      html_before = render(lv)

      {:ok, _message} =
        Chat.send_message(user_scope_fixture(colleague_b), conversation_b, %{
          body: "the wine delivery arrived"
        })

      refute has_element?(lv, "#messages", "the wine delivery arrived")
      assert render(lv) == html_before
    end

    test "after switching from conversation B to A, messages in B no longer appear",
         %{conn: conn} do
      me = user_fixture()
      colleague_a = user_fixture()
      colleague_b = user_fixture()
      conversation_a = conversation_fixture([me, colleague_a])
      conversation_b = conversation_fixture([me, colleague_b])

      {:ok, lv, _html} = live(log_in_user(conn, me), ~p"/chat/#{conversation_b.id}")

      lv |> element("#colleague-#{colleague_a.id}") |> render_click()
      assert_patch(lv, ~p"/chat/#{conversation_a.id}")

      {:ok, _message} =
        Chat.send_message(user_scope_fixture(colleague_b), conversation_b, %{
          body: "table 4 wants the bill"
        })

      refute has_element?(lv, "#messages", "table 4 wants the bill")
    end
  end
end
