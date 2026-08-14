defmodule Hospisona.Feed.Reaction do
  use Ecto.Schema

  schema "post_reactions" do
    field :emoji, :string

    belongs_to :post, Hospisona.Feed.Post
    belongs_to :user, Hospisona.Accounts.User

    timestamps(type: :utc_datetime)
  end
end
