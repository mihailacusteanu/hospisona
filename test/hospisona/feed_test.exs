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

      {:ok, %Post{id: post_id}} = Feed.create_post(scope, %{body: "Big news"})

      assert_receive {:post_created, %Post{id: ^post_id}}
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

    test "preloads reactions on each post" do
      scope = user_scope_fixture()
      post = post_fixture(scope)
      {:ok, _post} = Feed.toggle_reaction(scope, post, "👍")

      assert [%Post{reactions: [reaction]}] = Feed.list_posts(scope)
      assert reaction.emoji == "👍"
    end
  end

  describe "change_post/2" do
    test "returns a changeset for the post" do
      assert %Ecto.Changeset{} = Feed.change_post(%Post{})
    end
  end

  describe "toggle_reaction/3" do
    test "adds a reaction for the scoped user" do
      scope = user_scope_fixture()
      post = post_fixture(scope)

      assert {:ok, %Post{} = updated} = Feed.toggle_reaction(scope, post, "👍")
      assert [reaction] = updated.reactions
      assert reaction.emoji == "👍"
      assert reaction.user_id == scope.user.id
    end

    test "removes the reaction when the same emoji is toggled again" do
      scope = user_scope_fixture()
      post = post_fixture(scope)

      {:ok, _post} = Feed.toggle_reaction(scope, post, "👍")
      assert {:ok, %Post{reactions: []}} = Feed.toggle_reaction(scope, post, "👍")
    end

    test "keeps other users' reactions when toggling off my own" do
      scope = user_scope_fixture()
      colleague_scope = user_scope_fixture()
      post = post_fixture(scope)

      {:ok, _post} = Feed.toggle_reaction(colleague_scope, post, "👍")
      {:ok, _post} = Feed.toggle_reaction(scope, post, "👍")
      assert {:ok, %Post{reactions: [reaction]}} = Feed.toggle_reaction(scope, post, "👍")
      assert reaction.user_id == colleague_scope.user.id
    end

    test "the database never allows the same user to react twice with one emoji" do
      scope = user_scope_fixture()
      post = post_fixture(scope)

      {:ok, %Post{reactions: [reaction]}} = Feed.toggle_reaction(scope, post, "👍")

      assert_raise Ecto.ConstraintError, fn ->
        Repo.insert!(%Hospisona.Feed.Reaction{
          post_id: reaction.post_id,
          user_id: reaction.user_id,
          emoji: reaction.emoji
        })
      end
    end

    test "rejects an emoji outside the allowed set" do
      scope = user_scope_fixture()
      post = post_fixture(scope)

      assert {:error, :invalid_emoji} = Feed.toggle_reaction(scope, post, "🦄")
    end

    test "broadcasts the updated post to feed subscribers" do
      scope = user_scope_fixture()
      post = post_fixture(scope)
      post_id = post.id
      :ok = Feed.subscribe()

      {:ok, _post} = Feed.toggle_reaction(scope, post, "🎉")

      assert_receive {:reactions_updated, %Post{id: ^post_id, reactions: [_reaction]}}
    end
  end

  describe "reaction_emojis/0" do
    test "returns slug and emoji pairs" do
      assert [{_slug, _emoji} | _rest] = emojis = Feed.reaction_emojis()

      assert Enum.all?(
               emojis,
               &match?({slug, emoji} when is_binary(slug) and is_binary(emoji), &1)
             )
    end
  end
end
