defmodule Hospisona.Repo.Migrations.EnforceSinglePublicChannel do
  use Ecto.Migration

  def change do
    # Exactly one public channel for now.
    create unique_index(:conversations, [:type],
             where: "type = 'channel'",
             name: :conversations_single_public_channel
           )
  end
end
