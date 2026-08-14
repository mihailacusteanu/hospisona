defmodule Hospisona.KudosFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Hospisona.Kudos` context.
  """

  alias Hospisona.Kudos.Kudo
  alias Hospisona.Repo

  @doc """
  Inserts a kudos directly, bypassing the weekly budget check.

  Accepts an `:inserted_at` override so tests can place kudos in a
  specific week.
  """
  def kudo_fixture(giver, receiver, attrs \\ %{}) do
    inserted_at = attrs[:inserted_at] || DateTime.utc_now(:second)

    Repo.insert!(%Kudo{
      giver_id: giver.id,
      receiver_id: receiver.id,
      inserted_at: inserted_at,
      updated_at: inserted_at
    })
  end

  @doc """
  The user's kudos received count for the current week, read off the
  weekly board — the only counting API the app exposes.
  """
  def weekly_board_count(user) do
    %{count: count} = Enum.find(Hospisona.Kudos.weekly_board(), &(&1.user.id == user.id))
    count
  end

  @doc """
  Midnight UTC on Monday of the current calendar week — the moment the
  weekly kudos budget resets.
  """
  def current_week_start do
    Date.utc_today()
    |> Date.beginning_of_week()
    |> DateTime.new!(~T[00:00:00], "Etc/UTC")
  end
end
