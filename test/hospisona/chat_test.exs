defmodule Hospisona.ChatTest do
  use Hospisona.DataCase

  alias Hospisona.Chat
  alias Hospisona.Chat.{Conversation, Message}

  import Hospisona.AccountsFixtures, only: [user_fixture: 0, user_scope_fixture: 1]
  import Hospisona.ChatFixtures

  describe "create_conversation/2" do
    test "creates a conversation of the given type with the given members" do
      alice = user_fixture()
      bob = user_fixture()

      assert {:ok, %Conversation{} = conversation} =
               Chat.create_conversation(:dm, [alice, bob])

      assert conversation.type == :dm
      assert Chat.member?(conversation, alice)
      assert Chat.member?(conversation, bob)
    end

    test "supports the channel type" do
      assert {:ok, %Conversation{type: :channel}} =
               Chat.create_conversation(:channel, [user_fixture()])
    end

    test "rejects unknown types" do
      assert {:error, %Ecto.Changeset{}} = Chat.create_conversation(:group, [user_fixture()])
    end
  end

  describe "send_message/3" do
    test "a member's message belongs to the conversation with author and timestamp" do
      alice = user_fixture()
      bob = user_fixture()
      conversation = conversation_fixture([alice, bob])

      assert {:ok, %Message{} = message} =
               Chat.send_message(user_scope_fixture(alice), conversation, %{body: "hello bob"})

      assert message.conversation_id == conversation.id
      assert message.user_id == alice.id
      assert message.body == "hello bob"
      assert %DateTime{} = message.inserted_at

      assert [%Message{id: id}] = Chat.list_messages(user_scope_fixture(alice), conversation)
      assert id == message.id
    end

    test "broadcasts the message on the conversation topic" do
      alice = user_fixture()
      conversation = conversation_fixture([alice])
      scope = user_scope_fixture(alice)

      Chat.subscribe_conversation(scope, conversation)

      {:ok, message} = Chat.send_message(scope, conversation, %{body: "ping"})

      assert_receive {:new_message, %Message{id: id}}
      assert id == message.id
    end

    test "a non-member cannot post to the conversation" do
      conversation = conversation_fixture([user_fixture(), user_fixture()])
      intruder = user_fixture()

      assert {:error, :unauthorized} =
               Chat.send_message(user_scope_fixture(intruder), conversation, %{body: "let me in"})

      assert Chat.list_messages(user_scope_fixture(intruder), conversation) == []
    end

    test "rejects an empty body" do
      alice = user_fixture()
      conversation = conversation_fixture([alice])

      assert {:error, %Ecto.Changeset{}} =
               Chat.send_message(user_scope_fixture(alice), conversation, %{body: ""})
    end
  end

  describe "get_conversation!/2" do
    test "returns the conversation to a member" do
      alice = user_fixture()
      conversation = conversation_fixture([alice, user_fixture()])

      assert %Conversation{id: id} =
               Chat.get_conversation!(user_scope_fixture(alice), conversation.id)

      assert id == conversation.id
    end

    test "a third user cannot see a dm between two others" do
      conversation = conversation_fixture([user_fixture(), user_fixture()])
      intruder = user_fixture()

      assert_raise Ecto.NoResultsError, fn ->
        Chat.get_conversation!(user_scope_fixture(intruder), conversation.id)
      end
    end
  end
end
