defmodule Hospisona.KudosTest do
  use Hospisona.DataCase, async: true

  import Hospisona.AccountsFixtures
  import Hospisona.KudosFixtures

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
      assert weekly_board_count(receiver) == 2
    end

    test "inserts the kudos and the remaining budget goes down by one" do
      scope = user_scope_fixture()
      receiver = user_fixture()
      before = Kudos.remaining_budget(scope)

      assert {:ok, %Kudo{}} = Kudos.give_kudos(scope, receiver)
      assert Kudos.remaining_budget(scope) == before - 1
    end

    test "rejects giving kudos to yourself" do
      scope = user_scope_fixture()

      assert {:error, :self_kudos} = Kudos.give_kudos(scope, scope.user)
      assert weekly_board_count(scope.user) == 0
    end
  end

  describe "give_kudos/2 weekly budget" do
    test "rejects a fourth kudos in the same week" do
      scope = user_scope_fixture()
      receiver = user_fixture()

      for _ <- 1..3, do: kudo_fixture(scope.user, receiver)

      assert {:error, :budget_exhausted} = Kudos.give_kudos(scope, receiver)
      assert weekly_board_count(receiver) == 3
    end

    test "kudos spent last week do not count against this week's budget" do
      scope = user_scope_fixture()
      receiver = user_fixture()
      last_week = DateTime.add(current_week_start(), -1, :day)

      for _ <- 1..3, do: kudo_fixture(scope.user, receiver, inserted_at: last_week)

      assert Kudos.remaining_budget(scope) == 3
      assert {:ok, %Kudo{}} = Kudos.give_kudos(scope, receiver)
    end

    test "a kudos given exactly at the Monday midnight reset counts against the new week" do
      scope = user_scope_fixture()
      receiver = user_fixture()

      kudo_fixture(scope.user, receiver, inserted_at: current_week_start())

      assert Kudos.remaining_budget(scope) == 2
    end
  end

  describe "week_start/1" do
    # The business runs in Europe/London (hardcoded for the POC): the kudos
    # week starts at midnight local time between Sunday and Monday and is
    # converted to UTC for the inserted_at query.

    test "during GMT the week starts at midnight UTC on Monday" do
      # Thursday 2026-01-15 noon UTC — the UK is on GMT (UTC+0)
      assert Kudos.week_start(~U[2026-01-15 12:00:00Z]) == ~U[2026-01-12 00:00:00Z]
    end

    test "during BST the week starts Sunday 23:00 UTC — midnight local time" do
      # Friday 2026-08-14 noon UTC — the UK is on BST (UTC+1)
      assert Kudos.week_start(~U[2026-08-14 12:00:00Z]) == ~U[2026-08-09 23:00:00Z]
    end

    test "a kudos given Sunday 23:30 local time during BST still counts for the ending week" do
      # Sunday 2026-08-09 23:30 BST is 22:30 UTC — before the local-midnight
      # boundary, so it belongs to the week that is ending
      sunday_night = ~U[2026-08-09 22:30:00Z]

      assert Kudos.week_start(sunday_night) == ~U[2026-08-02 23:00:00Z]
      assert DateTime.compare(sunday_night, Kudos.week_start(sunday_night)) == :gt
    end

    test "Monday 00:30 local time during BST already belongs to the new week" do
      # 2026-08-09 23:30 UTC is Monday 00:30 BST
      assert Kudos.week_start(~U[2026-08-09 23:30:00Z]) == ~U[2026-08-09 23:00:00Z]
    end
  end

  describe "budget and board share the week boundary" do
    test "a kudos just before the boundary is out, one at the boundary is in — for both" do
      scope = user_scope_fixture()
      receiver = user_fixture()
      boundary = current_week_start()

      kudo_fixture(scope.user, receiver, inserted_at: DateTime.add(boundary, -1, :second))
      kudo_fixture(scope.user, receiver, inserted_at: boundary)

      assert Kudos.remaining_budget(scope) == 2
      assert weekly_board_count(receiver) == 1
    end
  end

  describe "give_kudos/2 broadcasts" do
    # The kudos topic is shared app-wide, so these assertions pin the
    # receiver id — concurrent async tests broadcast on the same topic.
    test "broadcasts a counts-only kudos_given event to subscribers" do
      scope = user_scope_fixture()
      receiver = user_fixture()
      receiver_id = receiver.id

      Kudos.subscribe()
      assert {:ok, %Kudo{}} = Kudos.give_kudos(scope, receiver)

      assert_receive {:kudos_given, %{receiver_id: ^receiver_id} = payload}
      assert payload == %{receiver_id: receiver_id}
    end

    test "does not broadcast when the give is rejected" do
      scope = user_scope_fixture()
      receiver = user_fixture()
      receiver_id = receiver.id
      giver_id = scope.user.id

      for _ <- 1..3, do: kudo_fixture(scope.user, receiver)

      Kudos.subscribe()
      assert {:error, :self_kudos} = Kudos.give_kudos(scope, scope.user)
      assert {:error, :budget_exhausted} = Kudos.give_kudos(scope, receiver)

      refute_receive {:kudos_given, %{receiver_id: ^giver_id}}
      refute_receive {:kudos_given, %{receiver_id: ^receiver_id}}
    end
  end

  describe "remaining_budget/1" do
    test "starts at 3 for a user who has given no kudos" do
      scope = user_scope_fixture()

      assert Kudos.remaining_budget(scope) == 3
    end

    test "returns 1 after giving 2 kudos this week" do
      scope = user_scope_fixture()
      receiver = user_fixture()

      for _ <- 1..2, do: kudo_fixture(scope.user, receiver)

      assert Kudos.remaining_budget(scope) == 1
    end

    test "only counts kudos given by the scoped user" do
      scope = user_scope_fixture()
      other_scope = user_scope_fixture()
      receiver = user_fixture()

      for _ <- 1..3, do: kudo_fixture(other_scope.user, receiver)

      assert Kudos.remaining_budget(scope) == 3
    end
  end

  describe "weekly_board/0" do
    test "lists every staff member with this week's received count, highest first" do
      giver = user_fixture(%{name: "Grace Giver"})
      star = user_fixture(%{name: "Sam Star"})
      runner_up = user_fixture(%{name: "Rae Runner"})

      for _ <- 1..2, do: kudo_fixture(giver, star)
      kudo_fixture(giver, runner_up)

      board = Kudos.weekly_board()

      assert Enum.map(board, &{&1.user.id, &1.count}) == [
               {star.id, 2},
               {runner_up.id, 1},
               {giver.id, 0}
             ]
    end

    test "counts only kudos received this calendar week" do
      giver = user_fixture()
      receiver = user_fixture()
      last_week = DateTime.add(current_week_start(), -1, :day)

      for _ <- 1..5, do: kudo_fixture(giver, receiver, inserted_at: last_week)
      kudo_fixture(giver, receiver)

      board = Kudos.weekly_board()

      assert %{count: 1} = Enum.find(board, &(&1.user.id == receiver.id))
    end

    test "entries expose only the receiver and the count, never givers" do
      giver = user_fixture()
      receiver = user_fixture()

      kudo_fixture(giver, receiver)

      for entry <- Kudos.weekly_board() do
        assert Map.keys(entry) |> Enum.sort() == [:count, :user]
      end
    end
  end

  describe "weekly_board/0 after give_kudos/2" do
    test "counts only the kudos the user received, without exposing givers" do
      giver_scope = user_scope_fixture()
      receiver = user_fixture()
      bystander = user_fixture()

      {:ok, _} = Kudos.give_kudos(giver_scope, receiver)

      assert weekly_board_count(receiver) == 1
      assert weekly_board_count(bystander) == 0
    end
  end
end
