defmodule Hospisona.Chat do
  @moduledoc """
  The Chat context: one unified conversation model for the public channel
  and DMs. A conversation has a type (`:channel` or `:dm`), members and
  messages — a DM is just a 2-member conversation. One message pipeline and
  one PubSub topic pattern (`conversation:<id>`) serve both.
  """

  import Ecto.Query, warn: false

  alias Hospisona.Accounts.Scope
  alias Hospisona.Chat.{Conversation, ConversationMember, Message}
  alias Hospisona.Repo

  @doc """
  Creates a conversation of the given type with the given users as members.
  """
  def create_conversation(type, users) when is_list(users) do
    changeset = Conversation.changeset(%Conversation{}, %{type: type})

    Repo.transaction(fn ->
      case Repo.insert(changeset) do
        {:ok, conversation} ->
          now = DateTime.utc_now(:second)

          members =
            Enum.map(users, fn user ->
              %{
                conversation_id: conversation.id,
                user_id: user.id,
                inserted_at: now,
                updated_at: now
              }
            end)

          Repo.insert_all(ConversationMember, members)
          conversation

        {:error, changeset} ->
          Repo.rollback(changeset)
      end
    end)
  end

  @doc """
  Gets a conversation the scoped user is a member of.

  Raises `Ecto.NoResultsError` if the conversation does not exist or the
  user is not a member — non-members cannot tell the difference.
  """
  def get_conversation!(%Scope{} = scope, id) do
    member_conversations(scope)
    |> Repo.get!(id)
  end

  @doc """
  Sends a message to a conversation on behalf of the scoped user.

  Returns `{:error, :unauthorized}` when the user is not a member.
  Broadcasts `{:new_message, message}` on the conversation topic.
  """
  def send_message(%Scope{} = scope, %Conversation{} = conversation, attrs) do
    if member?(conversation, scope.user) do
      %Message{conversation_id: conversation.id, user_id: scope.user.id}
      |> Message.changeset(attrs)
      |> Repo.insert()
      |> case do
        {:ok, message} ->
          Phoenix.PubSub.broadcast(
            Hospisona.PubSub,
            topic(conversation),
            {:new_message, message}
          )

          {:ok, message}

        {:error, changeset} ->
          {:error, changeset}
      end
    else
      {:error, :unauthorized}
    end
  end

  @doc """
  Lists a conversation's messages, oldest first.

  Returns `[]` when the scoped user is not a member.
  """
  def list_messages(%Scope{} = scope, %Conversation{} = conversation) do
    if member?(conversation, scope.user) do
      Message
      |> where(conversation_id: ^conversation.id)
      |> order_by(asc: :inserted_at, asc: :id)
      |> Repo.all()
    else
      []
    end
  end

  @doc """
  Subscribes the caller to a conversation's messages.

  Returns `{:error, :unauthorized}` when the scoped user is not a member.
  """
  def subscribe_conversation(%Scope{} = scope, %Conversation{} = conversation) do
    if member?(conversation, scope.user) do
      Phoenix.PubSub.subscribe(Hospisona.PubSub, topic(conversation))
    else
      {:error, :unauthorized}
    end
  end

  @doc """
  Returns true if the user is a member of the conversation.
  """
  def member?(%Conversation{id: conversation_id}, %{id: user_id}) do
    ConversationMember
    |> where(conversation_id: ^conversation_id, user_id: ^user_id)
    |> Repo.exists?()
  end

  defp member_conversations(%Scope{user: user}) do
    from c in Conversation,
      join: m in ConversationMember,
      on: m.conversation_id == c.id,
      where: m.user_id == ^user.id
  end

  defp topic(%Conversation{id: id}), do: "conversation:#{id}"
end
