defmodule JackboxLobby.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      JackboxLobbyWeb.Telemetry,
      JackboxLobby.Repo,
      {DNSCluster, query: Application.get_env(:jackbox_lobby, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: JackboxLobby.PubSub},
      JackboxLobby.Lobbyserver,
      # Start a worker by calling: JackboxLobby.Worker.start_link(arg)
      # {JackboxLobby.Worker, arg},
      # Start to serve requests, typically the last entry
      JackboxLobbyWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: JackboxLobby.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    JackboxLobbyWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
