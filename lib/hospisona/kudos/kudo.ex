defmodule Hospisona.Kudos.Kudo do
  use Ecto.Schema

  schema "kudos" do
    belongs_to :giver, Hospisona.Accounts.User
    belongs_to :receiver, Hospisona.Accounts.User

    timestamps(type: :utc_datetime)
  end
end
