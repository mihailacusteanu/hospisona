defmodule Hospisona.Chat.ConversationMember do
  use Ecto.Schema

  schema "conversation_members" do
    belongs_to :conversation, Hospisona.Chat.Conversation
    belongs_to :user, Hospisona.Accounts.User

    timestamps(type: :utc_datetime)
  end
end
