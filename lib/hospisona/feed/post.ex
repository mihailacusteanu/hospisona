defmodule Hospisona.Feed.Post do
  use Ecto.Schema
  import Ecto.Changeset

  schema "posts" do
    field :body, :string

    belongs_to :user, Hospisona.Accounts.User
    has_many :reactions, Hospisona.Feed.Reaction

    timestamps(type: :utc_datetime)
  end

  def changeset(post, attrs) do
    post
    |> cast(attrs, [:body])
    |> validate_required([:body])
    |> validate_length(:body, max: 5000)
  end
end
