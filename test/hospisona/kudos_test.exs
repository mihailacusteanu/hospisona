defmodule Hospisona.KudosTest do
  use Hospisona.DataCase, async: true

  import Hospisona.AccountsFixtures

  alias Hospisona.Kudos
  alias Hospisona.Kudos.Kudo

  describe "give_kudos/2" do
    test "gives one kudos from the scoped user to the receiver" do
      scope = user_scope_fixture()
      receiver = user_fixture()

      assert {:ok, %Kudo{} = kudo} = Kudos.give_kudos(scope, receiver)
      assert kudo.giver_id == scope.user.id
      assert kudo.receiver_id == receiver.id
    end

    test "each call gives one more kudos" do
      scope = user_scope_fixture()
      receiver = user_fixture()

      assert {:ok, _} = Kudos.give_kudos(scope, receiver)
      assert {:ok, _} = Kudos.give_kudos(scope, receiver)
      assert Kudos.received_count(receiver) == 2
    end

    test "rejects giving kudos to yourself" do
      scope = user_scope_fixture()

      assert {:error, :self_kudos} = Kudos.give_kudos(scope, scope.user)
      assert Kudos.received_count(scope.user) == 0
    end
  end

  describe "received_count/1" do
    test "counts only the kudos the user received, without exposing givers" do
      giver_scope = user_scope_fixture()
      receiver = user_fixture()
      bystander = user_fixture()

      {:ok, _} = Kudos.give_kudos(giver_scope, receiver)

      assert Kudos.received_count(receiver) == 1
      assert Kudos.received_count(bystander) == 0
    end
  end
end
