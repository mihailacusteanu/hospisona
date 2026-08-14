defmodule HospisonaWeb.KudosBoardLive do
  use HospisonaWeb, :live_view

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div id="kudos-board" class="mx-auto max-w-2xl">
        <.header>
          Kudos board
          <:subtitle>Weekly kudos for your colleagues are coming soon.</:subtitle>
        </.header>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    {:ok, socket}
  end
end
