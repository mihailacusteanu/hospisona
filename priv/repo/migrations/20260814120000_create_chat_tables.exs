defmodule Hospisona.Repo.Migrations.CreateChatTables do
  use Ecto.Migration

  def change do
    create table(:conversations) do
      add :type, :string, null: false

      timestamps(type: :utc_datetime)
    end

    create constraint(:conversations, :type_must_be_channel_or_dm,
             check: "type IN ('channel', 'dm')"
           )

    create table(:conversation_members) do
      add :conversation_id, references(:conversations, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:conversation_members, [:conversation_id, :user_id])
    create index(:conversation_members, [:user_id])

    create table(:messages) do
      add :conversation_id, references(:conversations, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :body, :text, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:messages, [:conversation_id])
    create index(:messages, [:user_id])
  end
end
