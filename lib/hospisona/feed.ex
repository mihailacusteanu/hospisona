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
  alias Hospisona.Repo

  @topic "feed"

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
    |> preload(:user)
    |> Repo.all()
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
        post = Repo.preload(post, :user)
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
end
