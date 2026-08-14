defmodule HospisonaWeb.ChatLive do
  use HospisonaWeb, :live_view

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div id="chat" class="mx-auto max-w-2xl">
        <.header>
          Chat
          <:subtitle>Conversations with your colleagues are coming soon.</:subtitle>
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
