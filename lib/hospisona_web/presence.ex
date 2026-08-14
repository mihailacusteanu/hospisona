defmodule HospisonaWeb.Presence do
  @moduledoc """
  Tracks which users currently have the app open.

  Everyone is tracked on a single topic, keyed by user id, so any view
  can answer "who is online?" with one lookup.
  """

  use Phoenix.Presence,
    otp_app: :hospisona,
    pubsub_server: Hospisona.PubSub

  @topic "online_users"

  def track_user(pid, %{id: user_id}) do
    track(pid, @topic, to_string(user_id), %{})
  end

  def subscribe do
    Phoenix.PubSub.subscribe(Hospisona.PubSub, @topic)
  end

  def online_user_ids do
    @topic
    |> list()
    |> Map.keys()
    |> MapSet.new(&String.to_integer/1)
  end
end
