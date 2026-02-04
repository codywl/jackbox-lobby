defmodule JackboxLobbyWeb.LobbyLive do
  use JackboxLobbyWeb, :live_view
  use JackboxLobbyWeb, :html

  @topic "jackbox:lobby"

  alias JackboxLobby.Lobbyserver

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Phoenix.PubSub.subscribe(JackboxLobby.PubSub, @topic)

      {:ok, role, existing_code} = Lobbyserver.join(self())

      socket |> put_flash(:info, inspect(role))

      {:ok,
       assign(
         socket,
         role: role,
         players: 0,
         code: existing_code
       )}
    else
      socket |> put_flash(:info, "no role")

      {:ok,
       assign(
         socket,
         role: nil,
         players: 0,
         code: nil
       )}
    end
  end

  @impl true
  def terminate(_reason, _socket) do
    Lobbyserver.leave(self())
    :ok
  end

  @impl true
  def handle_event("submit_code", %{"code" => code}, socket) do
    code =
      code
      |> String.trim()
      |> String.upcase()

    Lobbyserver.submit_code(code)
    {:noreply, assign(socket, code: code)}
  end

  @impl true
  def handle_info({:players, count}, socket) do
    {:noreply, assign(socket, players: count)}
  end

  @impl true
  def handle_info({:launch, code}, socket) do
    if socket.assigns.role == :player do
      socket |> put_flash(:info, "launching")

      {:noreply,
       socket
       |> assign(code: code)
       |> push_event("redirect", %{code: code})
       |> assign(code: nil)}
    else
      {:noreply, assign(socket, code: nil)}
    end
  end

  @impl true
  def handle_info(:promoted, socket) do
    {:noreply,
     socket
     |> assign(role: :host, code: nil)
     |> put_flash(:info, "You're now the host!")}
  end

  def flash_group(assigns) do
    ~H"""
    <div aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.flash_group flash={@flash} />
    <div class="min-h-screen bg-purple-900 flex items-center justify-center p-4">
      <div class="bg-white rounded-2xl shadow-2xl p-8 max-w-md w-full text-center">
        <%= if @role == nil do %>
          <div class="animate-pulse">
            <div class="w-16 h-16 mx-auto mb-4 rounded-full bg-purple-200"></div>
            <p class="text-gray-500">Connecting to lobby..</p>
          </div>
        <% else %>
          <%= if @role == :host do %>
            <div class="mb-4">
              <span class="inline-block bg-purple-100 text-purple-800 text-sm font-medium px-3 py-1 rounded-full">
                You're the Host
              </span>
            </div>

            <p class="text-gray-500 mb-6">
              Players in lobby: <span class="font-bold text-purple-600">{@players}</span>
            </p>

            <%= if @code do %>
              <div class="bg-green-100 border-2 border-green-400 rounded-lg p-4">
                <p class="text-green-800">Redirecting players.</p>
                <p class="text-3xl font-mono font-bold text-green-700 mt-2">{@code}</p>
              </div>
            <% else %>
              <form phx-submit="submit_code" class="space-y-4">
                <div>
                  <label class="block text-gray-700 font-medium mb-2">
                    Jackbox Room Code
                  </label>
                  <input
                    type="text"
                    name="code"
                    maxlength="4"
                    placeholder="ABCD"
                    class="w-full text-center text-4xl font-mono uppercase tracking-widest border-2 border-purple-300 rounded-lg p-4 focus:border-purple-500 focus:outline-none"
                    autofocus
                  />
                </div>
                <button
                  type="submit"
                  class="w-full bg-green-500 hover:bg-green-600 text-white font-bold py-3 px-6 rounded-lg transition"
                >
                  Launch
                </button>
              </form>
            <% end %>
          <% else %>
            <div class="mb-4">
              <span class="inline-block bg-blue-100 text-blue-800 text-sm font-medium px-3 py-1 rounded-full">
                Player
              </span>
            </div>

            <h1 class="text-2xl font-bold text-blue-800 mb-4">Waiting for Host...</h1>

            <%= if @code do %>
              <div class="bg-blue-100 border-2 border-blue-400 rounded-lg p-4">
                <p class="text-blue-800 mb-2">Redirecting to Jackbox!</p>
                <p class="text-3xl font-mono font-bold text-blue-700">{@code}</p>
              </div>
            <% else %>
              <div class="animate-pulse">
                <div class="w-16 h-16 mx-auto mb-4 rounded-full bg-blue-200 flex items-center justify-center">
                  <span class="text-2xl">⏳</span>
                </div>
                <p class="text-gray-500">
                  Stay on this page. You'll be redirected automatically when the host enters the code.
                </p>
              </div>
            <% end %>
          <% end %>
        <% end %>
      </div>
    </div>

    <script>
      window.addEventListener("phx:redirect", e => {
        const code = e.code;
        window.open(`https://jackbox.tv/#/${code}`, "_blank");
      })
    </script>
    """
  end
end
