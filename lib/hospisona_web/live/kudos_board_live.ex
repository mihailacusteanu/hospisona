defmodule HospisonaWeb.KudosBoardLive do
  use HospisonaWeb, :live_view

  alias Hospisona.Kudos

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div id="kudos-board" class="mx-auto max-w-2xl">
        <.header>
          Kudos board
          <:subtitle>Kudos received this week. Givers stay anonymous.</:subtitle>
        </.header>

        <ol
          id="kudos-board-rows"
          phx-update="stream"
          class="mt-6 divide-y divide-base-200 overflow-hidden rounded-xl border border-base-200 bg-base-100 shadow-sm"
        >
          <li
            :for={{id, entry} <- @streams.board}
            id={id}
            class="flex items-center justify-between gap-4 px-4 py-3 transition-colors hover:bg-base-200/50"
          >
            <div class="min-w-0">
              <p class="truncate font-medium">{entry.user.name || entry.user.email}</p>
              <p :if={entry.user.job_title} class="truncate text-sm text-base-content/60">
                {entry.user.job_title}
              </p>
            </div>
            <span
              data-role="kudos-count"
              class="shrink-0 rounded-full bg-base-200 px-3 py-1 text-sm font-semibold tabular-nums"
            >
              {entry.count}
            </span>
          </li>
        </ol>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Kudos.subscribe()

    {:ok, stream_board(socket)}
  end

  @impl true
  def handle_info({:kudos_given, _counts_only}, socket) do
    {:noreply, stream_board(socket)}
  end

  # Re-streaming with reset: true replaces the rows in ranked order, so a
  # live kudos re-ranks the open board without a refresh.
  defp stream_board(socket) do
    stream(socket, :board, Kudos.weekly_board(),
      dom_id: &"kudos-board-row-#{&1.user.id}",
      reset: true
    )
  end
end
