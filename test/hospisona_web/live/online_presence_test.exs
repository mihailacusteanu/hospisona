defmodule HospisonaWeb.OnlinePresenceTest do
  use HospisonaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures
  import Hospisona.ChatFixtures

  describe "seeing who is online" do
    test "a colleague with the app open gets a green dot in my conversation list",
         %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture()
      dm = conversation_fixture([me, colleague])

      my_conn = log_in_user(conn, me)
      {:ok, my_lv, _html} = live(my_conn, ~p"/chat")

      colleague_conn = log_in_user(conn, colleague)
      {:ok, _colleague_lv, _html} = live(colleague_conn, ~p"/chat")

      assert eventually(fn ->
               has_element?(my_lv, ~s(#conversation-#{dm.id} [data-online="true"]))
             end)
    end

    test "a colleague without the app open gets a gray dot", %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture()
      dm = conversation_fixture([me, colleague])

      conn = log_in_user(conn, me)
      {:ok, lv, _html} = live(conn, ~p"/chat")

      assert has_element?(lv, ~s(#conversation-#{dm.id} [data-online="false"]))
      refute has_element?(lv, ~s(#conversation-#{dm.id} [data-online="true"]))
    end

    test "online colleagues also get a green dot in the start-a-dm roster", %{conn: conn} do
      me = user_fixture()
      colleague = user_fixture()

      my_conn = log_in_user(conn, me)
      {:ok, my_lv, _html} = live(my_conn, ~p"/chat")

      colleague_conn = log_in_user(conn, colleague)
      {:ok, _colleague_lv, _html} = live(colleague_conn, ~p"/chat")

      assert eventually(fn ->
               has_element?(my_lv, ~s(#colleague-#{colleague.id} [data-online="true"]))
             end)
    end
  end

  describe "going offline" do
    test "their dot turns gray without me refreshing when they close the app",
         %{conn: conn} do
      Process.flag(:trap_exit, true)

      me = user_fixture()
      colleague = user_fixture()
      dm = conversation_fixture([me, colleague])

      my_conn = log_in_user(conn, me)
      {:ok, my_lv, _html} = live(my_conn, ~p"/chat")

      colleague_conn = log_in_user(conn, colleague)
      {:ok, colleague_lv, _html} = live(colleague_conn, ~p"/chat")

      assert eventually(fn ->
               has_element?(my_lv, ~s(#conversation-#{dm.id} [data-online="true"]))
             end)

      ref = Process.monitor(colleague_lv.pid)
      Process.exit(colleague_lv.pid, :kill)
      assert_receive {:DOWN, ^ref, :process, _pid, _reason}

      assert eventually(fn ->
               has_element?(my_lv, ~s(#conversation-#{dm.id} [data-online="false"]))
             end)
    end
  end

  defp eventually(fun, retries \\ 50) do
    cond do
      fun.() ->
        true

      retries == 0 ->
        false

      true ->
        Process.sleep(20)
        eventually(fun, retries - 1)
    end
  end
end
