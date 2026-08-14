defmodule Hospisona.FeedFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Hospisona.Feed` context.
  """

  alias Hospisona.Feed

  @doc """
  Creates a feed post on behalf of the scoped user.
  """
  def post_fixture(scope, attrs \\ []) do
    attrs = Enum.into(attrs, %{body: "some post body"})
    {:ok, post} = Feed.create_post(scope, attrs)
    post
  end
end
