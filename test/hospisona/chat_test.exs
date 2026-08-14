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

  describe "find_or_create_dm/2" do
    test "creates a dm conversation between the two users the first time" do
      alice = user_fixture()
      bob = user_fixture()

      assert {:ok, %Conversation{} = conversation} =
               Chat.find_or_create_dm(user_scope_fixture(alice), bob)

      assert conversation.type == :dm
      assert Chat.member?(conversation, alice)
      assert Chat.member?(conversation, bob)
    end

    test "returns the same conversation on subsequent calls, from either side" do
      alice = user_fixture()
      bob = user_fixture()

      {:ok, conversation} = Chat.find_or_create_dm(user_scope_fixture(alice), bob)

      assert {:ok, %Conversation{id: same_id}} =
               Chat.find_or_create_dm(user_scope_fixture(alice), bob)

      assert same_id == conversation.id

      assert {:ok, %Conversation{id: from_bob_id}} =
               Chat.find_or_create_dm(user_scope_fixture(bob), alice)

      assert from_bob_id == conversation.id
    end

    test "keeps the history intact when the dm is reused" do
      alice = user_fixture()
      bob = user_fixture()
      alice_scope = user_scope_fixture(alice)

      {:ok, conversation} = Chat.find_or_create_dm(alice_scope, bob)
      {:ok, message} = Chat.send_message(alice_scope, conversation, %{body: "hello again"})

      {:ok, reused} = Chat.find_or_create_dm(user_scope_fixture(bob), alice)

      assert [%Message{id: id}] = Chat.list_messages(user_scope_fixture(bob), reused)
      assert id == message.id
    end

    test "does not reuse a dm with a different colleague" do
      alice = user_fixture()
      bob = user_fixture()
      carol = user_fixture()
      alice_scope = user_scope_fixture(alice)

      {:ok, with_bob} = Chat.find_or_create_dm(alice_scope, bob)
      {:ok, with_carol} = Chat.find_or_create_dm(alice_scope, carol)

      assert with_bob.id != with_carol.id
      refute Chat.member?(with_bob, carol)
      refute Chat.member?(with_carol, bob)
    end

    test "does not reuse the public channel between two of its members" do
      alice = user_fixture()
      bob = user_fixture()
      channel = conversation_fixture([alice, bob], type: :channel)

      {:ok, dm} = Chat.find_or_create_dm(user_scope_fixture(alice), bob)

      assert dm.id != channel.id
      assert dm.type == :dm
    end

    test "rejects a dm with yourself" do
      alice = user_fixture()

      assert {:error, :self_dm} = Chat.find_or_create_dm(user_scope_fixture(alice), alice)
    end
  end

  describe "get_public_channel/0" do
    test "returns nil when no public channel exists" do
      assert Chat.get_public_channel() == nil
    end

    test "returns the public channel" do
      channel = conversation_fixture([user_fixture()], type: :channel)

      assert %Conversation{id: id, type: :channel} = Chat.get_public_channel()
      assert id == channel.id
    end

    test "ignores dm conversations" do
      conversation_fixture([user_fixture(), user_fixture()])

      assert Chat.get_public_channel() == nil
    end
  end

  describe "join_public_channel/1" do
    test "creates the public channel on first join and adds the user as member" do
      alice = user_fixture()

      assert {:ok, %Conversation{type: :channel} = channel} = Chat.join_public_channel(alice)
      assert Chat.member?(channel, alice)
    end

    test "later joiners land in the same single channel" do
      alice = user_fixture()
      bob = user_fixture()

      {:ok, channel} = Chat.join_public_channel(alice)
      assert {:ok, %Conversation{id: same_id}} = Chat.join_public_channel(bob)

      assert same_id == channel.id
      assert Chat.member?(channel, alice)
      assert Chat.member?(channel, bob)
      assert Repo.aggregate(Conversation, :count) == 1
    end

    test "joining twice does not duplicate the membership or fail" do
      alice = user_fixture()

      {:ok, channel} = Chat.join_public_channel(alice)
      assert {:ok, %Conversation{id: same_id}} = Chat.join_public_channel(alice)

      assert same_id == channel.id

      assert Repo.aggregate(Hospisona.Chat.ConversationMember, :count) == 1
    end
  end

  describe "other_member/2" do
    test "returns the colleague on the other side of a dm" do
      alice = user_fixture()
      bob = user_fixture()
      conversation = conversation_fixture([alice, bob])

      assert %{id: id} = Chat.other_member(user_scope_fixture(alice), conversation)
      assert id == bob.id
    end

    test "returns nil when there is no other member" do
      alice = user_fixture()
      conversation = conversation_fixture([alice])

      assert Chat.other_member(user_scope_fixture(alice), conversation) == nil
    end
  end

  describe "change_message/2" do
    test "returns a changeset for the given attrs" do
      changeset = Chat.change_message(%Message{}, %{body: "hi"})

      assert %Ecto.Changeset{valid?: true} = changeset
      assert Ecto.Changeset.get_field(changeset, :body) == "hi"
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

  describe "list_conversations/1" do
    test "returns the public channel first, then my dm conversations" do
      alice = user_fixture()
      bob = user_fixture()
      dm = conversation_fixture([alice, bob])
      {:ok, channel} = Chat.join_public_channel(alice)

      assert [%{conversation: first}, %{conversation: second}] =
               Chat.list_conversations(user_scope_fixture(alice))

      assert first.id == channel.id
      assert second.id == dm.id
    end

    test "includes the last message and the colleague on the other side of each dm" do
      alice = user_fixture()
      bob = user_fixture()
      dm = conversation_fixture([alice, bob])

      {:ok, _older} = Chat.send_message(user_scope_fixture(alice), dm, %{body: "table 4 is up"})
      {:ok, newer} = Chat.send_message(user_scope_fixture(bob), dm, %{body: "on my way"})

      assert [%{last_message: last_message, other_user: other_user}] =
               Chat.list_conversations(user_scope_fixture(alice))

      assert last_message.id == newer.id
      assert last_message.body == "on my way"
      assert other_user.id == bob.id
    end

    test "a conversation without messages has no last message" do
      alice = user_fixture()
      conversation_fixture([alice, user_fixture()])

      assert [%{last_message: nil}] = Chat.list_conversations(user_scope_fixture(alice))
    end

    test "does not include other people's dms" do
      alice = user_fixture()
      conversation_fixture([user_fixture(), user_fixture()])

      assert Chat.list_conversations(user_scope_fixture(alice)) == []
    end

    test "orders dms by most recent message first" do
      alice = user_fixture()
      bob = user_fixture()
      carol = user_fixture()
      bob_dm = conversation_fixture([alice, bob])
      carol_dm = conversation_fixture([alice, carol])

      {:ok, _} = Chat.send_message(user_scope_fixture(bob), bob_dm, %{body: "first"})
      {:ok, _} = Chat.send_message(user_scope_fixture(carol), carol_dm, %{body: "second"})

      assert [%{conversation: first}, %{conversation: second}] =
               Chat.list_conversations(user_scope_fixture(alice))

      assert first.id == carol_dm.id
      assert second.id == bob_dm.id
    end
  end
end
