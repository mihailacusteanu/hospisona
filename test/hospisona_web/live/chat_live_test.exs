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
