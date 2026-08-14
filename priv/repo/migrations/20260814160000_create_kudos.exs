defmodule Hospisona.Repo.Migrations.CreateKudos do
  use Ecto.Migration

  def change do
    create table(:kudos) do
      add :giver_id, references(:users, on_delete: :delete_all), null: false
      add :receiver_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create constraint(:kudos, :no_self_kudos, check: "giver_id <> receiver_id")
    create index(:kudos, [:receiver_id, :inserted_at])
    create index(:kudos, [:giver_id, :inserted_at])
  end
end
