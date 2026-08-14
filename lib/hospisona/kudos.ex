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
  alias Hospisona.Kudos.Kudo
  alias Hospisona.Repo

  @doc """
  Gives one kudos from the scoped user to the receiver.

  Returns `{:error, :self_kudos}` when the receiver is the scoped user —
  there is no way to give kudos to yourself.
  """
  def give_kudos(%Scope{user: %{id: user_id}}, %{id: user_id}), do: {:error, :self_kudos}

  def give_kudos(%Scope{user: giver}, receiver) do
    %Kudo{giver_id: giver.id, receiver_id: receiver.id}
    |> Ecto.Changeset.change()
    |> Ecto.Changeset.check_constraint(:receiver_id, name: :no_self_kudos)
    |> Repo.insert()
  end

  @doc """
  Counts the kudos a user has received. A count only — givers are never
  revealed, not even to the receiver.
  """
  def received_count(%{id: user_id}) do
    Kudo
    |> where(receiver_id: ^user_id)
    |> Repo.aggregate(:count)
  end
end
