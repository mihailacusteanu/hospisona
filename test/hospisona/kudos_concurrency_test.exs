defmodule Hospisona.KudosConcurrencyTest do
  # Runs outside the SQL sandbox: the sandbox funnels every query through one
  # transaction on one connection, so a real cross-connection race can never
  # happen there. Data is committed for real, so cleanup is explicit and the
  # module cannot be async.
  use ExUnit.Case, async: false

  import Ecto.Query
  import Hospisona.AccountsFixtures
  import Hospisona.KudosFixtures

  alias Ecto.Adapters.SQL.Sandbox
  alias Hospisona.Accounts.User
  alias Hospisona.Kudos
  alias Hospisona.Kudos.Kudo
  alias Hospisona.Repo

  test "concurrent gives cannot exceed the budget" do
    {scope, receiver} =
      Sandbox.unboxed_run(Repo, fn ->
        scope = user_scope_fixture()
        receiver = user_fixture()

        for _ <- 1..2, do: kudo_fixture(scope.user, receiver)

        {scope, receiver}
      end)

    user_ids = [scope.user.id, receiver.id]

    on_exit(fn ->
      Sandbox.unboxed_run(Repo, fn ->
        Repo.delete_all(from(u in User, where: u.id in ^user_ids))
      end)
    end)

    parent = self()

    tasks =
      for _ <- 1..2 do
        Task.async(fn ->
          Sandbox.unboxed_run(Repo, fn ->
            send(parent, {:ready, self()})

            receive do
              :go -> :ok
            end

            Kudos.give_kudos(scope, receiver)
          end)
        end)
      end

    # Both sessions hold a database connection before the gun goes off.
    racers =
      for _ <- tasks do
        receive do
          {:ready, pid} -> pid
        end
      end

    for pid <- racers, do: send(pid, :go)

    results = Task.await_many(tasks)

    assert [{:error, :budget_exhausted}, {:ok, %Kudo{}}] =
             Enum.sort_by(results, &elem(&1, 0))

    Sandbox.unboxed_run(Repo, fn ->
      assert Repo.aggregate(where(Kudo, giver_id: ^scope.user.id), :count) == 3
      assert Kudos.remaining_budget(scope) == 0
    end)
  end
end
