defmodule Hospisona.FeedTest do
  use Hospisona.DataCase, async: true

  import Hospisona.AccountsFixtures
  import Hospisona.FeedFixtures

  alias Hospisona.Feed
  alias Hospisona.Feed.Post

  describe "create_post/2" do
    test "creates a post owned by the scoped user" do
      scope = user_scope_fixture()

      assert {:ok, %Post{} = post} = Feed.create_post(scope, %{body: "Hello team!"})
      assert post.body == "Hello team!"
      assert post.user_id == scope.user.id
    end

    test "returns an error changeset when the body is missing" do
      scope = user_scope_fixture()

      assert {:error, %Ecto.Changeset{} = changeset} = Feed.create_post(scope, %{body: ""})
      assert %{body: ["can't be blank"]} = errors_on(changeset)
    end

    test "returns an error changeset when the body is too long" do
      scope = user_scope_fixture()
      body = String.duplicate("a", 5001)

      assert {:error, changeset} = Feed.create_post(scope, %{body: body})
      assert %{body: [_too_long]} = errors_on(changeset)
    end

    test "broadcasts the new post to feed subscribers" do
      scope = user_scope_fixture()
      :ok = Feed.subscribe()

      {:ok, post} = Feed.create_post(scope, %{body: "Big news"})

      assert_receive {:post_created, %Post{id: post_id}}
      assert post_id == post.id
    end
  end

  describe "list_posts/1" do
    test "returns posts newest first with their author preloaded" do
      scope = user_scope_fixture()
      colleague_scope = user_scope_fixture()

      older = post_fixture(colleague_scope, body: "First post")
      newer = post_fixture(scope, body: "Second post")

      assert [%Post{id: id1}, %Post{id: id2}] = posts = Feed.list_posts(scope)
      assert id1 == newer.id
      assert id2 == older.id
      assert Enum.all?(posts, &match?(%Hospisona.Accounts.User{}, &1.user))
    end
  end

  describe "change_post/2" do
    test "returns a changeset for the post" do
      assert %Ecto.Changeset{} = Feed.change_post(%Post{})
    end
  end
end
