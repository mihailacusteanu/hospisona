defmodule HospisonaWeb.ChatLive do
  use HospisonaWeb, :live_view

  alias Hospisona.Accounts
  alias Hospisona.Chat
  alias Hospisona.Chat.Message
  alias Hospisona.Kudos
  alias HospisonaWeb.Presence

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div id="chat" class="mx-auto max-w-4xl">
        <.header>
          Chat
          <:subtitle>The public channel and direct messages with your colleagues.</:subtitle>
        </.header>

        <.kudos_budget kudos_left={@kudos_left} />

        <div class="mt-6 grid grid-cols-1 gap-6 md:grid-cols-[15rem_1fr]">
          <aside>
            <div :if={@conversations != []} class="mb-6">
              <h2 class="mb-2 text-xs font-semibold uppercase tracking-wide text-base-content/60">
                Conversations
              </h2>
              <ul id="conversation-list" class="space-y-1">
                <li :for={entry <- @conversations}>
                  <.link
                    id={conversation_dom_id(entry.conversation)}
                    patch={~p"/chat/#{entry.conversation.id}"}
                    class={[
                      "block w-full rounded-lg px-3 py-2 text-left transition-colors cursor-pointer",
                      "hover:bg-base-200",
                      if(@conversation && @conversation.id == entry.conversation.id,
                        do: "bg-base-200 font-semibold",
                        else: "bg-transparent"
                      )
                    ]}
                  >
                    <span class="flex items-center gap-1.5 text-sm">
                      <.presence_dot
                        :if={entry.conversation.type == :dm && entry.other_user}
                        online={online?(@online_ids, entry.other_user)}
                      />
                      <span class="truncate">
                        {conversation_title(entry.conversation, entry.other_user)}
                      </span>
                    </span>
                    <span class="block truncate text-xs text-base-content/60">
                      {message_preview(entry.last_message)}
                    </span>
                  </.link>
                </li>
              </ul>
            </div>

            <h2 class="mb-2 text-xs font-semibold uppercase tracking-wide text-base-content/60">
              Start a dm
            </h2>
            <ul id="colleagues" class="space-y-1">
              <li :for={colleague <- @colleagues}>
                <button
                  id={"colleague-#{colleague.id}"}
                  type="button"
                  phx-click="start_dm"
                  phx-value-user-id={colleague.id}
                  class={[
                    "w-full rounded-lg px-3 py-2 text-left transition-colors cursor-pointer",
                    "hover:bg-base-200 bg-transparent"
                  ]}
                >
                  <span class="flex items-center gap-1.5 text-sm">
                    <.presence_dot online={online?(@online_ids, colleague)} />
                    <span class="truncate">
                      {colleague.name || colleague.email}
                    </span>
                  </span>
                  <span :if={colleague.job_title} class="block truncate text-xs text-base-content/60">
                    {colleague.job_title}
                  </span>
                </button>
              </li>
            </ul>
          </aside>

          <section
            :if={@conversation}
            id="conversation"
            class="flex h-[28rem] flex-col rounded-xl border border-base-300 bg-base-100"
          >
            <header class="flex items-center justify-between border-b border-base-300 px-4 py-3">
              <p class="text-sm font-semibold">
                {conversation_title(@conversation, @other_user)}
              </p>
              <button
                :if={@conversation.type == :dm && @other_user}
                type="button"
                id="give-kudos-dm"
                phx-click="give_kudos"
                class="flex items-center gap-1 rounded-full border border-base-300 bg-base-100 px-2 py-0.5 text-sm transition-colors hover:bg-base-200"
              >
                <span>🙌</span>
                <span class="text-xs font-medium">Kudos</span>
              </button>
            </header>

            <div id="messages" phx-update="stream" class="flex-1 space-y-3 overflow-y-auto p-4">
              <div
                :for={{id, message} <- @streams.messages}
                id={id}
                class={[
                  "max-w-[80%] rounded-xl px-3 py-2 text-sm",
                  if(message.user_id == @current_scope.user.id,
                    do: "ml-auto bg-primary text-primary-content",
                    else: "mr-auto bg-base-200"
                  )
                ]}
              >
                <p
                  :if={@conversation.type == :channel && message.user_id != @current_scope.user.id}
                  class="mb-1 text-xs font-semibold opacity-70"
                >
                  {Map.get(@user_names, message.user_id, "Colleague")}
                </p>
                <p class="whitespace-pre-wrap break-words">{message.body}</p>
                <p class="mt-1 text-right text-[0.65rem] opacity-70">
                  <time datetime={message.inserted_at}>
                    {Calendar.strftime(message.inserted_at, "%H:%M")}
                  </time>
                </p>
              </div>
            </div>

            <.form
              for={@message_form}
              id="message-form"
              phx-submit="send_message"
              class="flex items-end gap-2 border-t border-base-300 p-3"
            >
              <div class="flex-1">
                <.input
                  field={@message_form[:body]}
                  type="text"
                  placeholder={"Message #{message_target(@conversation, @other_user)}"}
                  autocomplete="off"
                />
              </div>
              <.button variant="primary">Send</.button>
            </.form>
          </section>

          <section
            :if={is_nil(@conversation)}
            id="no-conversation"
            class="flex h-[28rem] items-center justify-center rounded-xl border border-dashed border-base-300 text-sm text-base-content/60"
          >
            Pick a colleague to start a conversation.
          </section>
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    colleagues = Accounts.list_colleagues(socket.assigns.current_scope)
    me = socket.assigns.current_scope.user
    user_names = Map.new([me | colleagues], &{&1.id, &1.name || &1.email})

    if connected?(socket) do
      Presence.subscribe()
      {:ok, _ref} = Presence.track_user(self(), me)
    end

    {:ok,
     socket
     |> assign(colleagues: colleagues, conversation: nil, other_user: nil)
     |> assign(user_names: user_names)
     |> assign(:kudos_left, Kudos.remaining_budget(socket.assigns.current_scope))
     |> assign(online_ids: Presence.online_user_ids())
     |> assign_conversations()
     |> assign(:message_form, new_message_form())
     |> stream(:messages, [])}
  end

  @impl true
  def handle_params(%{"id" => id}, _uri, socket) do
    scope = socket.assigns.current_scope
    conversation = Chat.get_conversation!(scope, id)

    if connected?(socket) do
      if previous = socket.assigns.conversation, do: Chat.unsubscribe_conversation(previous)
      Chat.subscribe_conversation(scope, conversation)
    end

    other_user =
      if conversation.type == :dm, do: Chat.other_member(scope, conversation)

    {:noreply,
     socket
     |> assign(conversation: conversation, other_user: other_user)
     |> assign_conversations()
     |> assign(:message_form, new_message_form())
     |> stream(:messages, Chat.list_messages(scope, conversation), reset: true)}
  end

  def handle_params(_params, _uri, socket) do
    {:noreply, assign(socket, conversation: nil, other_user: nil)}
  end

  @impl true
  def handle_event("start_dm", %{"user-id" => user_id}, socket) do
    colleague = Accounts.get_user!(user_id)

    case Chat.find_or_create_dm(socket.assigns.current_scope, colleague) do
      {:ok, conversation} ->
        {:noreply, push_patch(socket, to: ~p"/chat/#{conversation.id}")}

      {:error, :self_dm} ->
        {:noreply, put_flash(socket, :error, "You cannot message yourself.")}
    end
  end

  def handle_event("give_kudos", _params, socket) do
    case Kudos.give_kudos(socket.assigns.current_scope, socket.assigns.other_user) do
      {:ok, _kudo} ->
        {:noreply,
         socket
         |> assign(:kudos_left, Kudos.remaining_budget(socket.assigns.current_scope))
         |> put_flash(:info, "Kudos sent 🙌 — the giver stays anonymous.")}

      {:error, :self_kudos} ->
        {:noreply, put_flash(socket, :error, "You cannot give kudos to yourself.")}

      {:error, :budget_exhausted} ->
        {:noreply,
         put_flash(
           socket,
           :error,
           "You've spent all #{Kudos.weekly_budget()} kudos for this week — your budget resets on Monday."
         )}
    end
  end

  def handle_event("send_message", %{"message" => message_params}, socket) do
    scope = socket.assigns.current_scope

    case Chat.send_message(scope, socket.assigns.conversation, message_params) do
      {:ok, message} ->
        {:noreply,
         socket
         |> assign(:message_form, new_message_form())
         |> assign_conversations()
         |> stream_insert(:messages, message)}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :message_form, to_form(changeset))}

      {:error, :unauthorized} ->
        {:noreply, put_flash(socket, :error, "You are not part of this conversation.")}
    end
  end

  @impl true
  def handle_info({:new_message, %Message{} = message}, socket) do
    if socket.assigns.conversation && message.conversation_id == socket.assigns.conversation.id do
      {:noreply,
       socket
       |> assign_conversations()
       |> stream_insert(:messages, message)}
    else
      {:noreply, socket}
    end
  end

  def handle_info(%Phoenix.Socket.Broadcast{event: "presence_diff"}, socket) do
    {:noreply, assign(socket, online_ids: Presence.online_user_ids())}
  end

  attr :online, :boolean, required: true

  defp presence_dot(assigns) do
    ~H"""
    <span
      class={[
        "size-2 shrink-0 rounded-full",
        if(@online, do: "bg-green-500", else: "bg-gray-400")
      ]}
      data-online={to_string(@online)}
      aria-hidden="true"
    ></span>
    """
  end

  defp online?(online_ids, user), do: MapSet.member?(online_ids, user.id)

  defp assign_conversations(socket) do
    assign(socket, :conversations, Chat.list_conversations(socket.assigns.current_scope))
  end

  defp new_message_form do
    to_form(Chat.change_message(%Message{}))
  end

  defp conversation_dom_id(%{type: :channel}), do: "public-channel"
  defp conversation_dom_id(%{id: id}), do: "conversation-#{id}"

  defp message_preview(nil), do: "No messages yet"
  defp message_preview(message), do: message.body

  defp conversation_title(%{type: :channel}, _other_user), do: "# Everyone"

  defp conversation_title(_conversation, other_user) do
    (other_user && (other_user.name || other_user.email)) || "Just you"
  end

  defp message_target(%{type: :channel}, _other_user), do: "everyone"

  defp message_target(_conversation, other_user) do
    (other_user && (other_user.name || other_user.email)) || "yourself"
  end
end
