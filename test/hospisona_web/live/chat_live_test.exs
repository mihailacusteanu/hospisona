defmodule HospisonaWeb.ChatLiveTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures
  import Hospisona.ChatFixtures

  alias Hospisona.Chat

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

    test "lists colleagues but not yourself", %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture()
      conn = log_in_user(conn, me)

      {:ok, lv, _html} = live(conn, ~p"/chat")

      assert has_element?(lv, "#colleague-#{colleague.id}")
      refute has_element?(lv, "#colleague-#{me.id}")
    end
  end

  describe "conversation list" do
    test "shows the public channel first, then my dms, each with a last message preview",
         %{conn: conn} do
      me = user_fixture()
      bob = user_fixture(%{name: "Bob Waters"})
      {:ok, channel} = Chat.join_public_channel(me)
      {:ok, _channel} = Chat.join_public_channel(bob)
      dm = conversation_fixture([me, bob])

      {:ok, _message} =
        Chat.send_message(user_scope_fixture(bob), channel, %{body: "pool closes early"})

      {:ok, _message} =
        Chat.send_message(user_scope_fixture(bob), dm, %{body: "fresh towels needed"})

      conn = log_in_user(conn, me)
      {:ok, lv, html} = live(conn, ~p"/chat")

      assert has_element?(lv, "#public-channel", "pool closes early")
      assert has_element?(lv, "#conversation-#{dm.id}", "Bob Waters")
      assert has_element?(lv, "#conversation-#{dm.id}", "fresh towels needed")

      {channel_pos, _} = :binary.match(html, ~s(id="public-channel"))
      {dm_pos, _} = :binary.match(html, ~s(id="conversation-#{dm.id}"))
      assert channel_pos < dm_pos
    end

    test "a dm without messages yet shows a placeholder preview", %{conn: conn} do
      me = user_fixture()
      dm = conversation_fixture([me, user_fixture()])

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat")

      assert has_element?(lv, "#conversation-#{dm.id}", "No messages yet")
    end

    test "does not list other people's dms", %{conn: conn} do
      me = user_fixture()
      other_dm = conversation_fixture([user_fixture(), user_fixture()])

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat")

      refute has_element?(lv, "#conversation-#{other_dm.id}")
    end

    test "clicking a dm row opens that conversation with its message history", %{conn: conn} do
      me = user_fixture()
      bob = user_fixture()
      dm = conversation_fixture([me, bob])

      {:ok, _message} =
        Chat.send_message(user_scope_fixture(bob), dm, %{body: "room 12 checked out"})

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat")

      lv |> element("#conversation-#{dm.id}") |> render_click()

      assert_patch(lv, ~p"/chat/#{dm.id}")
      assert has_element?(lv, "#messages", "room 12 checked out")
    end
  end

  describe "starting a dm" do
    test "picking a colleague I have never messaged creates and opens a dm", %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture()
      conn = log_in_user(conn, me)

      {:ok, lv, _html} = live(conn, ~p"/chat")

      lv |> element("#colleague-#{colleague.id}") |> render_click()

      assert {:ok, conversation} = Chat.find_or_create_dm(user_scope_fixture(me), colleague)
      assert conversation.type == :dm
      assert Chat.member?(conversation, me)
      assert Chat.member?(conversation, colleague)

      assert_patch(lv, ~p"/chat/#{conversation.id}")
      assert has_element?(lv, "#conversation")
    end
  end

  describe "reusing an existing dm" do
    test "picking that colleague again lands in the same conversation with history intact",
         %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture()
      dm = conversation_fixture([me, colleague])

      {:ok, _message} =
        Chat.send_message(user_scope_fixture(colleague), dm, %{body: "see you at the bar"})

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat")

      lv |> element("#colleague-#{colleague.id}") |> render_click()

      assert_patch(lv, ~p"/chat/#{dm.id}")
      assert has_element?(lv, "#messages", "see you at the bar")
    end
  end

  describe "messaging inside a dm" do
    test "sending a message shows it in the conversation", %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture()
      dm = conversation_fixture([me, colleague])

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat/#{dm.id}")

      lv
      |> form("#message-form", message: %{body: "two covers on table 9"})
      |> render_submit()

      assert has_element?(lv, "#messages", "two covers on table 9")

      assert [%Chat.Message{body: "two covers on table 9"}] =
               Chat.list_messages(user_scope_fixture(me), dm)
    end

    test "a message from the colleague appears live", %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture()
      dm = conversation_fixture([me, colleague])

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat/#{dm.id}")

      {:ok, _message} =
        Chat.send_message(user_scope_fixture(colleague), dm, %{body: "running late"})

      assert has_element?(lv, "#messages", "running late")
    end
  end

  describe "public channel" do
    test "appears in the sidebar and opens on click", %{conn: conn} do
      me = user_fixture()
      {:ok, channel} = Chat.join_public_channel(me)

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat")

      lv |> element("#public-channel") |> render_click()

      assert_patch(lv, ~p"/chat/#{channel.id}")
      assert has_element?(lv, "#conversation", "Everyone")
    end

    test "a message posted to the channel is seen by everyone in the org", %{conn: conn} do
      poster = user_fixture()
      reader = user_fixture()
      {:ok, _channel} = Chat.join_public_channel(poster)
      {:ok, channel} = Chat.join_public_channel(reader)

      reader_conn = log_in_user(conn, reader)
      {:ok, reader_lv, _html} = live(reader_conn, ~p"/chat/#{channel.id}")

      poster_conn = log_in_user(conn, poster)
      {:ok, poster_lv, _html} = live(poster_conn, ~p"/chat/#{channel.id}")

      poster_lv
      |> form("#message-form", message: %{body: "staff meeting at 4pm"})
      |> render_submit()

      assert has_element?(poster_lv, "#messages", "staff meeting at 4pm")
      assert has_element?(reader_lv, "#messages", "staff meeting at 4pm")
    end

    test "channel messages show who wrote them", %{conn: conn} do
      me = user_fixture()
      chef = user_fixture(%{name: "Marco Rossi"})
      {:ok, _channel} = Chat.join_public_channel(me)
      {:ok, channel} = Chat.join_public_channel(chef)

      {:ok, _message} =
        Chat.send_message(user_scope_fixture(chef), channel, %{body: "menu changes today"})

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat/#{channel.id}")

      assert has_element?(lv, "#messages", "Marco Rossi")
    end
  end

  describe "dms are private" do
    test "a third user cannot open a dm between two colleagues", %{conn: conn} do
      dm = conversation_fixture([user_fixture(), user_fixture()])
      conn = log_in_user(conn, user_fixture())

      assert_error_sent 404, fn -> get(conn, ~p"/chat/#{dm.id}") end
    end

    test "a third user picking the same colleague gets their own separate dm", %{conn: conn} do
      alice = user_fixture()
      bob = user_fixture()
      dm = conversation_fixture([alice, bob])

      {:ok, _message} =
        Chat.send_message(user_scope_fixture(alice), dm, %{body: "the secret plan"})

      carol = user_fixture()
      conn = log_in_user(conn, carol)
      {:ok, lv, _html} = live(conn, ~p"/chat")

      lv |> element("#colleague-#{bob.id}") |> render_click()

      assert {:ok, carols_dm} = Chat.find_or_create_dm(user_scope_fixture(carol), bob)
      assert carols_dm.id != dm.id
      assert_patch(lv, ~p"/chat/#{carols_dm.id}")
      refute render(lv) =~ "the secret plan"
    end
  end
end
