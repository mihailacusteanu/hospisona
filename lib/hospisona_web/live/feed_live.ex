defmodule HospisonaWeb.FeedLive do
  use HospisonaWeb, :live_view

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div id="feed" class="mx-auto max-w-2xl">
        <.header>
          Feed
          <:subtitle>The company feed is coming soon.</:subtitle>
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
