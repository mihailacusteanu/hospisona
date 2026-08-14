defmodule Hospisona.Chat.Conversation do
  use Ecto.Schema
  import Ecto.Changeset

  schema "conversations" do
    field :type, Ecto.Enum, values: [:channel, :dm]

    has_many :members, Hospisona.Chat.ConversationMember
    has_many :messages, Hospisona.Chat.Message

    timestamps(type: :utc_datetime)
  end

  def changeset(conversation, attrs) do
    conversation
    |> cast(attrs, [:type])
    |> validate_required([:type])
  end
end
