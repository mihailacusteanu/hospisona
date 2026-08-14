defmodule Hospisona.Chat do
  @moduledoc """
  The Chat context: one unified conversation model for the public channel
  and DMs. A conversation has a type (`:channel` or `:dm`), members and
  messages — a DM is just a 2-member conversation. One message pipeline and
  one PubSub topic pattern (`conversation:<id>`) serve both.
  """

  import Ecto.Query, warn: false

  alias Hospisona.Accounts.{Scope, User}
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
  Finds the existing dm conversation between the scoped user and the other
  user, or creates it — the first time two people message each other the dm
  is created, after that the same one is reused.

  Returns `{:error, :self_dm}` when both sides are the same user.
  """
  def find_or_create_dm(%Scope{user: %{id: user_id}}, %{id: user_id}), do: {:error, :self_dm}

  def find_or_create_dm(%Scope{user: user}, other_user) do
    case get_dm(user, other_user) do
      nil -> create_conversation(:dm, [user, other_user])
      %Conversation{} = conversation -> {:ok, conversation}
    end
  end

  defp get_dm(%{id: user_id}, %{id: other_user_id}) do
    from(c in Conversation,
      where: c.type == :dm,
      join: m1 in ConversationMember,
      on: m1.conversation_id == c.id and m1.user_id == ^user_id,
      join: m2 in ConversationMember,
      on: m2.conversation_id == c.id and m2.user_id == ^other_user_id,
      limit: 1
    )
    |> Repo.one()
  end

  @doc """
  Returns the single public channel conversation, or nil when it has not
  been created yet.
  """
  def get_public_channel do
    Conversation
    |> where(type: :channel)
    |> Repo.one()
  end

  @doc """
  Adds the user to the public channel, creating the channel the first time.

  Everyone belongs to the public channel: the seeds join the whole staff
  roster and registration joins each new user. Safe to call repeatedly —
  an existing membership is left untouched.
  """
  def join_public_channel(%User{} = user) do
    channel = get_public_channel() || create_public_channel!()
    now = DateTime.utc_now(:second)

    Repo.insert_all(
      ConversationMember,
      [%{conversation_id: channel.id, user_id: user.id, inserted_at: now, updated_at: now}],
      on_conflict: :nothing
    )

    {:ok, channel}
  end

  defp create_public_channel! do
    Repo.insert!(Conversation.changeset(%Conversation{}, %{type: :channel}))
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
  Lists the scoped user's conversations for the chat sidebar: the public
  channel first, then dms ordered by most recent message.

  Each entry is a map with `:conversation`, `:last_message` (nil when the
  conversation has no messages yet) and `:other_user` (the colleague on the
  other side of a dm, nil for the channel).
  """
  def list_conversations(%Scope{} = scope) do
    conversations = member_conversations(scope) |> Repo.all()
    last_messages = last_messages_by_conversation(Enum.map(conversations, & &1.id))

    dm_ids = for %Conversation{type: :dm, id: id} <- conversations, do: id
    other_users = other_users_by_conversation(dm_ids, scope.user)

    conversations
    |> Enum.map(fn conversation ->
      %{
        conversation: conversation,
        last_message: last_messages[conversation.id],
        other_user: other_users[conversation.id]
      }
    end)
    |> Enum.sort_by(&sort_key/1)
  end

  defp sort_key(%{conversation: %Conversation{type: :channel}}), do: {0, 0, 0}
  defp sort_key(%{conversation: conversation, last_message: nil}), do: {1, 1, -conversation.id}
  defp sort_key(%{last_message: message}), do: {1, 0, -message.id}

  defp last_messages_by_conversation(conversation_ids) do
    from(m in Message,
      where: m.conversation_id in ^conversation_ids,
      distinct: m.conversation_id,
      order_by: [asc: m.conversation_id, desc: m.inserted_at, desc: m.id]
    )
    |> Repo.all()
    |> Map.new(&{&1.conversation_id, &1})
  end

  defp other_users_by_conversation(conversation_ids, %{id: user_id}) do
    from(m in ConversationMember,
      join: u in User,
      on: u.id == m.user_id,
      where: m.conversation_id in ^conversation_ids and m.user_id != ^user_id,
      select: {m.conversation_id, u}
    )
    |> Repo.all()
    |> Map.new()
  end

  @doc """
  Returns the member on the other side of the conversation from the scoped
  user, or nil when there is none.
  """
  def other_member(%Scope{user: user}, %Conversation{} = conversation) do
    from(u in User,
      join: m in ConversationMember,
      on: m.user_id == u.id,
      where: m.conversation_id == ^conversation.id and u.id != ^user.id,
      limit: 1
    )
    |> Repo.one()
  end

  @doc """
  Returns a changeset for tracking message changes, e.g. in a form.
  """
  def change_message(%Message{} = message, attrs \\ %{}) do
    Message.changeset(message, attrs)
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
  Unsubscribes the caller from a conversation's messages.
  """
  def unsubscribe_conversation(%Conversation{} = conversation) do
    Phoenix.PubSub.unsubscribe(Hospisona.PubSub, topic(conversation))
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
