defmodule Hospisona.Kudos do
  @moduledoc """
  The Kudos context: private recognition between colleagues.

  Kudos are given privately so people give them freely — the giver stays
  anonymous, only the receiver gets recognized. The giver is stored (it is
  needed to reject self-kudos and to compute the weekly budget) but no
  public API here or anywhere in the app ever exposes who gave a kudos.
  """

  import Ecto.Query, warn: false

  alias Hospisona.Accounts.Scope
  alias Hospisona.Accounts.User
  alias Hospisona.Kudos.Kudo
  alias Hospisona.Repo

  @weekly_budget 3
  @topic "kudos"
  # Hardcoded for the POC — the boundary of the kudos week is computed in
  # the business timezone, not UTC, so BST does not shift the weekly reset.
  @business_time_zone "Europe/London"

  @doc """
  How many kudos each user may give per calendar week.
  """
  def weekly_budget, do: @weekly_budget

  @doc """
  Subscribes the caller to kudos events on the shared `kudos` topic.

  Successful gives broadcast `{:kudos_given, %{receiver_id: id}}` — counts
  only, the giver is never part of the payload.
  """
  def subscribe do
    Phoenix.PubSub.subscribe(Hospisona.PubSub, @topic)
  end

  @doc """
  Gives one kudos from the scoped user to the receiver.

  Returns `{:error, :self_kudos}` when the receiver is the scoped user —
  there is no way to give kudos to yourself.

  Returns `{:error, :budget_exhausted}` when the scoped user has already
  given #{@weekly_budget} kudos this calendar week. The budget check and the
  insert run in one transaction with the giver's user row locked, so two
  concurrent gives cannot both spend the last kudos.
  """
  def give_kudos(%Scope{user: %{id: user_id}}, %{id: user_id}), do: {:error, :self_kudos}

  def give_kudos(%Scope{user: giver} = scope, receiver) do
    result =
      Repo.transaction(fn ->
        lock_giver(giver)

        if remaining_budget(scope) > 0 do
          insert_kudo(giver, receiver)
        else
          Repo.rollback(:budget_exhausted)
        end
      end)

    with {:ok, kudo} <- result do
      Phoenix.PubSub.broadcast(
        Hospisona.PubSub,
        @topic,
        {:kudos_given, %{receiver_id: receiver.id}}
      )

      {:ok, kudo}
    end
  end

  # Serializes concurrent gives from the same user: locking the kudos rows
  # themselves cannot stop a concurrent insert (there may be no rows yet),
  # so the giver's user row is the lock point.
  defp lock_giver(%{id: giver_id}) do
    User
    |> where(id: ^giver_id)
    |> lock("FOR UPDATE")
    |> Repo.one!()
  end

  defp insert_kudo(giver, receiver) do
    %Kudo{giver_id: giver.id, receiver_id: receiver.id}
    |> Ecto.Changeset.change()
    |> Ecto.Changeset.check_constraint(:receiver_id, name: :no_self_kudos)
    |> Repo.insert()
    |> case do
      {:ok, kudo} -> kudo
      {:error, changeset} -> Repo.rollback(changeset)
    end
  end

  @doc """
  How many kudos the scoped user has left to give this calendar week.

  The week resets at midnight in the business timezone between Sunday and
  Monday (see `week_start/1`). The budget is computed from the kudos
  inserted this week — no stored counters to drift.
  """
  def remaining_budget(%Scope{user: %{id: user_id}}) do
    given =
      Kudo
      |> where([k], k.giver_id == ^user_id and k.inserted_at >= ^week_start())
      |> Repo.aggregate(:count)

    max(@weekly_budget - given, 0)
  end

  @doc """
  The UTC instant the kudos week containing `now` started.

  The week starts at midnight in the business timezone
  (#{@business_time_zone}, hardcoded for the POC) between Sunday and Monday,
  converted to UTC for the `inserted_at` queries — during BST the boundary
  falls at 23:00 UTC on Sunday. The weekly budget and the kudos board both
  use this same boundary.
  """
  def week_start(now \\ DateTime.utc_now()) do
    now
    |> DateTime.shift_zone!(@business_time_zone)
    |> DateTime.to_date()
    |> Date.beginning_of_week()
    |> DateTime.new!(~T[00:00:00], @business_time_zone)
    |> DateTime.shift_zone!("Etc/UTC")
  end

  @doc """
  The weekly kudos board: every staff member with the number of kudos they
  received in the current calendar week, sorted by count descending (ties
  broken by name, then email). Counts only — givers are never revealed.
  """
  def weekly_board do
    User
    |> join(:left, [u], k in Kudo, on: k.receiver_id == u.id and k.inserted_at >= ^week_start())
    |> group_by([u], u.id)
    |> order_by([u, k], desc: count(k.id), asc: u.name, asc: u.email)
    |> select([u, k], %{user: u, count: count(k.id)})
    |> Repo.all()
  end
end
