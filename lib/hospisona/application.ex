defmodule Hospisona.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      HospisonaWeb.Telemetry,
      Hospisona.Repo,
      {DNSCluster, query: Application.get_env(:hospisona, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Hospisona.PubSub},
      HospisonaWeb.Presence,
      # Start a worker by calling: Hospisona.Worker.start_link(arg)
      # {Hospisona.Worker, arg},
      # Start to serve requests, typically the last entry
      HospisonaWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Hospisona.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    HospisonaWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
