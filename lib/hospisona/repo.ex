defmodule Hospisona.Repo do
  use Ecto.Repo,
    otp_app: :hospisona,
    adapter: Ecto.Adapters.Postgres
end
