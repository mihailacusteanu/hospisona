defmodule HospisonaWeb.FeedLiveTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures
  import Hospisona.FeedFixtures

  alias Hospisona.Feed

  describe "Feed page" do
    test "redirects to log in when not authenticated", %{conn: conn} do
      assert {:error, {:redirect, %{to: path, flash: flash}}} = live(conn, ~p"/feed")
      assert path == ~p"/users/log-in"
      assert %{"error" => "You must log in to access this page."} = flash
    end

    test "renders the feed for a logged in user", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      {:ok, lv, _html} = live(conn, ~p"/feed")

      assert has_element?(lv, "#feed")
      assert has_element?(lv, "#post-form")
    end
  end

  describe "posting to the feed" do
    test "my post appears at the top with my name and a timestamp", %{conn: conn} do
      user = user_fixture(%{name: "Alice Example"})
      colleague_scope = user_scope_fixture(user_fixture())
      older = post_fixture(colleague_scope, body: "Yesterday's news")

      conn = log_in_user(conn, user)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      lv
      |> form("#post-form", post: %{body: "Hello from Alice"})
      |> render_submit()

      [post | _] = Feed.list_posts(user_scope_fixture(user))
      assert post.body == "Hello from Alice"
      assert post.user_id == user.id

      assert has_element?(lv, "#posts-#{post.id}", "Hello from Alice")
      assert has_element?(lv, "#posts-#{post.id}", "Alice Example")
      assert has_element?(lv, "#posts-#{post.id} time")

      html = render(lv)
      {new_pos, _} = :binary.match(html, ~s(id="posts-#{post.id}"))
      {old_pos, _} = :binary.match(html, ~s(id="posts-#{older.id}"))
      assert new_pos < old_pos
    end

    test "submitting an empty composer shows an error and creates no post", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      html =
        lv
        |> form("#post-form", post: %{body: ""})
        |> render_submit()

      assert html =~ "can&#39;t be blank"
      assert Feed.list_posts(user_scope_fixture(user)) == []
    end

    test "the composer is cleared after posting", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      lv
      |> form("#post-form", post: %{body: "One post"})
      |> render_submit()

      refute has_element?(lv, "#post-form textarea", "One post")
    end
  end

  describe "reading the feed" do
    test "shows colleagues' posts newest first", %{conn: conn} do
      colleague = user_fixture(%{name: "Bob Colleague"})
      colleague_scope = user_scope_fixture(colleague)
      first = post_fixture(colleague_scope, body: "First post")
      second = post_fixture(colleague_scope, body: "Second post")

      conn = log_in_user(conn, user_fixture())
      {:ok, lv, html} = live(conn, ~p"/feed")

      assert has_element?(lv, "#posts-#{first.id}", "First post")
      assert has_element?(lv, "#posts-#{second.id}", "Second post")
      assert has_element?(lv, "#posts-#{second.id}", "Bob Colleague")

      {second_pos, _} = :binary.match(html, ~s(id="posts-#{second.id}"))
      {first_pos, _} = :binary.match(html, ~s(id="posts-#{first.id}"))
      assert second_pos < first_pos
    end
  end

  describe "post reactions" do
    test "clicking an emoji button adds my reaction and bumps the count", %{conn: conn} do
      user = user_fixture()
      post = post_fixture(user_scope_fixture(user_fixture()), body: "React to me")

      conn = log_in_user(conn, user)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      button = "#reaction-#{post.id}-thumbs-up"
      refute has_element?(lv, "#{button}[data-reacted]")

      lv |> element(button) |> render_click()

      assert has_element?(lv, "#{button}[data-reacted]")
      assert has_element?(lv, button, "1")
    end

    test "clicking the same emoji again removes my reaction and drops the count", %{conn: conn} do
      user = user_fixture()
      post = post_fixture(user_scope_fixture(user_fixture()), body: "Toggle me")

      conn = log_in_user(conn, user)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      button = "#reaction-#{post.id}-heart"
      lv |> element(button) |> render_click()
      assert has_element?(lv, "#{button}[data-reacted]")

      lv |> element(button) |> render_click()

      refute has_element?(lv, "#{button}[data-reacted]")
      refute has_element?(lv, button, "1")
    end

    test "clicking many times never counts me twice", %{conn: conn} do
      user = user_fixture()
      post = post_fixture(user_scope_fixture(user_fixture()), body: "Spam me")

      conn = log_in_user(conn, user)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      button = "#reaction-#{post.id}-party"

      for _click <- 1..3, do: lv |> element(button) |> render_click()

      assert has_element?(lv, "#{button}[data-reacted]")
      assert has_element?(lv, button, "1")
      refute has_element?(lv, button, "2")
    end

    test "a colleague's reaction shows up without refreshing", %{conn: conn} do
      user = user_fixture()
      colleague_scope = user_scope_fixture(user_fixture())
      post = post_fixture(colleague_scope, body: "Watch the count")

      conn = log_in_user(conn, user)
      {:ok, lv, _html} = live(conn, ~p"/feed")

      {:ok, _post} = Feed.toggle_reaction(colleague_scope, post, "😂")

      button = "#reaction-#{post.id}-laugh"
      assert has_element?(lv, button, "1")
      refute has_element?(lv, "#{button}[data-reacted]")
    end
  end

  describe "live updates" do
    test "a colleague's post appears at the top without refreshing", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())
      {:ok, lv, _html} = live(conn, ~p"/feed")

      colleague = user_fixture(%{name: "Carol Colleague"})
      older = post_fixture(user_scope_fixture(colleague), body: "Posted while I watch")

      assert has_element?(lv, "#posts-#{older.id}", "Posted while I watch")
      assert has_element?(lv, "#posts-#{older.id}", "Carol Colleague")

      newer = post_fixture(user_scope_fixture(colleague), body: "And another one")

      html = render(lv)
      {newer_pos, _} = :binary.match(html, ~s(id="posts-#{newer.id}"))
      {older_pos, _} = :binary.match(html, ~s(id="posts-#{older.id}"))
      assert newer_pos < older_pos
    end
  end
end
