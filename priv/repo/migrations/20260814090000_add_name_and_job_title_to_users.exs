defmodule Hospisona.Repo.Migrations.AddNameAndJobTitleToUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :name, :string
      add :job_title, :string
    end
  end
end
