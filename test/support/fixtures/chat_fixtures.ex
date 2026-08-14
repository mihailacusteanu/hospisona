defmodule Hospisona.ChatFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Hospisona.Chat` context.
  """

  alias Hospisona.Chat

  @doc """
  Creates a conversation with the given users as members.

  Defaults to a `:dm` conversation; pass `type: :channel` for the public channel.
  """
  def conversation_fixture(users, opts \\ []) do
    type = Keyword.get(opts, :type, :dm)
    {:ok, conversation} = Chat.create_conversation(type, users)
    conversation
  end
end
