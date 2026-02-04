defmodule JackboxLobby.Lobbyserver do
  use GenServer

  @topic "jackbox:lobby"

  #
  # client logic
  #
  def start_link(_opts) do
    GenServer.start_link(__MODULE__, %{}, name: __MODULE__)
  end

  def join(pid) do
    GenServer.call(__MODULE__, {:join, pid})
  end

  def leave(pid) do
    GenServer.cast(__MODULE__, {:leave, pid})
  end

  def submit_code(code) do
    GenServer.call(__MODULE__, {:submit_code, code})
  end

  def get_lobby_state do
    GenServer.call(__MODULE__, :get_state)
  end

  #
  # server logic
  #

  @impl true
  def init(_) do
    {:ok, %{host: nil, players: MapSet.new(), code: nil}}
  end

  @impl true
  def handle_call({:join, pid}, _from, state) do
    Process.monitor(pid)

    {role, new_state} =
      if state.host == nil do
        {:host, %{state | host: pid}}
      else
        {:player, %{state | players: MapSet.put(state.players, pid)}}
      end

    broadcast_players(new_state)

    {:reply, {:ok, role, new_state.code}, new_state}
  end

  @impl true
  def handle_call({:submit_code, code}, _from, state) do
    new_state = %{state | code: code}
    Phoenix.PubSub.broadcast(JackboxLobby.PubSub, @topic, {:launch, code})
    {:reply, :ok, new_state}
  end

  @impl true
  def handle_cast({:leave, pid}, state) do
    {:noreply, remove_player(state, pid)}
  end

  @impl true
  def handle_info({:DOWN, _ref, :process, pid, _reason}, state) do
    {:noreply, remove_player(state, pid)}
  end

  # promote next player in set to host if host leaves
  defp remove_player(%{host: pid} = state, pid) do
    case MapSet.to_list(state.players) do
      [new_host | rest] ->
        send(new_host, :promoted)
        %{state | host: new_host, players: MapSet.new(rest), code: nil}

      [] ->
        %{state | host: nil, players: MapSet.new(), code: nil}
    end
    |> tap(&broadcast_players/1)
  end

  defp remove_player(state, pid) do
    if MapSet.member?(state.players, pid) do
      %{state | players: MapSet.delete(state.players, pid)}
    else
      state
    end
    |> tap(&broadcast_players/1)
  end

  defp broadcast_players(state) do
    count = MapSet.size(state.players)
    Phoenix.PubSub.broadcast(JackboxLobby.PubSub, @topic, {:players, count})
  end
end
