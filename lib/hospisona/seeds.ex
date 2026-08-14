defmodule Hospisona.Seeds do
  @moduledoc """
  Seeds a realistic staff roster for one hospitality business so the demo
  looks alive on first load.

  All seeded users share the same password (documented in the README) so
  switching users during a live demo is fast. Safe to run repeatedly:
  already-seeded users are skipped.
  """

  alias Hospisona.Accounts
  alias Hospisona.Accounts.User
  alias Hospisona.Chat
  alias Hospisona.Repo

  @shared_password "hospitality123"

  @staff [
    %{name: "Elena Marin", job_title: "General Manager", email: "elena@grandpines.com"},
    %{name: "Ana Petrescu", job_title: "Front Desk Receptionist", email: "ana@grandpines.com"},
    %{name: "Marco Rossi", job_title: "Head Chef", email: "marco@grandpines.com"},
    %{name: "Grace Okafor", job_title: "Housekeeping Lead", email: "grace@grandpines.com"},
    %{name: "Jack Doyle", job_title: "Bartender", email: "jack@grandpines.com"},
    %{name: "Sofia Alvarez", job_title: "Sous Chef", email: "sofia@grandpines.com"},
    %{name: "Liam Byrne", job_title: "Concierge", email: "liam@grandpines.com"}
  ]

  @doc """
  Inserts the staff roster, skipping any user whose email already exists,
  and puts every staff member into the single public channel.
  """
  def run do
    for attrs <- @staff, is_nil(Repo.get_by(User, email: attrs.email)) do
      {:ok, user} =
        attrs
        |> Map.put(:password, @shared_password)
        |> Accounts.register_user()

      user
    end

    for user <- Repo.all(User) do
      {:ok, _channel} = Chat.join_public_channel(user)
    end

    :ok
  end
end
