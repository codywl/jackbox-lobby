defmodule JackboxLobby.Repo do
  use Ecto.Repo,
    otp_app: :jackbox_lobby,
    adapter: Ecto.Adapters.Postgres
end
