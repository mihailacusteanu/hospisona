defmodule Hospisona.Feed do
  @moduledoc """
  The Feed context: the company-wide feed anyone on staff can post to.
  There are no roles — every member of staff sees the same feed and can
  post. Posts are listed newest first and new posts are broadcast on the
  shared `feed` PubSub topic so open feeds update live.
  """

  import Ecto.Query, warn: false

  alias Hospisona.Accounts.Scope
  alias Hospisona.Feed.Post
  alias Hospisona.Feed.Reaction
  alias Hospisona.Repo

  @topic "feed"

  @reaction_emojis [
    {"thumbs-up", "👍"},
    {"heart", "❤️"},
    {"party", "🎉"},
    {"laugh", "😂"}
  ]

  @doc """
  Subscribes the caller to new feed posts.
  """
  def subscribe do
    Phoenix.PubSub.subscribe(Hospisona.PubSub, @topic)
  end

  @doc """
  Lists all posts, newest first, with their author preloaded.

  The feed is company-wide, so the scope does not filter the results —
  it only asserts the caller is an authenticated member of staff.
  """
  def list_posts(%Scope{} = _scope) do
    Post
    |> order_by(desc: :inserted_at, desc: :id)
    |> preload([:user, :reactions])
    |> Repo.all()
  end

  @doc """
  Gets a single post with its author and reactions preloaded.
  """
  def get_post!(%Scope{} = _scope, id) do
    Post
    |> preload([:user, :reactions])
    |> Repo.get!(id)
  end

  @doc """
  Creates a post on behalf of the scoped user.

  Broadcasts `{:post_created, post}` on the feed topic, with the author
  preloaded for rendering.
  """
  def create_post(%Scope{} = scope, attrs) do
    %Post{user_id: scope.user.id}
    |> Post.changeset(attrs)
    |> Repo.insert()
    |> case do
      {:ok, post} ->
        post = Repo.preload(post, [:user, :reactions])
        Phoenix.PubSub.broadcast(Hospisona.PubSub, @topic, {:post_created, post})
        {:ok, post}

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  @doc """
  Returns a changeset for tracking post changes, e.g. in the composer form.
  """
  def change_post(%Post{} = post, attrs \\ %{}) do
    Post.changeset(post, attrs)
  end

  @doc """
  Returns the `{slug, emoji}` pairs users can react with. The slug is a
  DOM-friendly identifier; the emoji itself is what gets stored.
  """
  def reaction_emojis, do: @reaction_emojis

  @doc """
  Toggles the scoped user's reaction on a post: adds it when absent,
  removes it when already present. A unique index on
  `(post_id, user_id, emoji)` guarantees a user is never counted twice
  for the same emoji.

  Broadcasts `{:reactions_updated, post}` on the feed topic and returns
  `{:ok, post}` with the fresh reactions preloaded, or
  `{:error, :invalid_emoji}` for emojis outside `reaction_emojis/0`.
  """
  def toggle_reaction(%Scope{} = scope, %Post{} = post, emoji) do
    if Enum.any?(@reaction_emojis, fn {_slug, allowed} -> allowed == emoji end) do
      toggle_existing_reaction(scope.user.id, post.id, emoji)
      post = get_post!(scope, post.id)
      Phoenix.PubSub.broadcast(Hospisona.PubSub, @topic, {:reactions_updated, post})
      {:ok, post}
    else
      {:error, :invalid_emoji}
    end
  end

  defp toggle_existing_reaction(user_id, post_id, emoji) do
    existing =
      from r in Reaction,
        where: r.user_id == ^user_id and r.post_id == ^post_id and r.emoji == ^emoji

    case Repo.delete_all(existing) do
      {0, _} ->
        %Reaction{user_id: user_id, post_id: post_id, emoji: emoji}
        |> Repo.insert!(on_conflict: :nothing, conflict_target: [:post_id, :user_id, :emoji])

      {_deleted, _} ->
        :ok
    end
  end
end
