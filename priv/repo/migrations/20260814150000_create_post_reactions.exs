defmodule Hospisona.Repo.Migrations.CreatePostReactions do
  use Ecto.Migration

  def change do
    create table(:post_reactions) do
      add :emoji, :string, null: false
      add :post_id, references(:posts, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:post_reactions, [:post_id, :user_id, :emoji])
    create index(:post_reactions, [:user_id])
  end
end
