defmodule HospisonaWeb.FeedLive do
  use HospisonaWeb, :live_view

  alias Hospisona.Accounts
  alias Hospisona.Feed
  alias Hospisona.Feed.Post
  alias Hospisona.Kudos

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div id="feed" class="mx-auto max-w-2xl">
        <.header>
          Feed
          <:subtitle>What's happening across the company.</:subtitle>
        </.header>

        <.kudos_budget kudos_left={@kudos_left} />

        <.form
          for={@post_form}
          id="post-form"
          phx-submit="save_post"
          class="mt-6 rounded-xl border border-base-300 bg-base-100 p-4 shadow-sm"
        >
          <.input
            field={@post_form[:body]}
            type="textarea"
            placeholder="Share something with everyone..."
            autocomplete="off"
          />
          <div class="mt-2 flex justify-end">
            <.button variant="primary">Post</.button>
          </div>
        </.form>

        <div id="posts" phx-update="stream" class="mt-6 space-y-4">
          <div
            id="posts-empty"
            class="hidden only:block rounded-xl border border-dashed border-base-300 p-8 text-center text-sm text-base-content/60"
          >
            No posts yet — be the first to share something.
          </div>
          <article
            :for={{id, post} <- @streams.posts}
            id={id}
            class="rounded-xl border border-base-300 bg-base-100 p-4 shadow-sm transition-shadow hover:shadow-md"
          >
            <div class="flex items-baseline justify-between gap-2">
              <p class="text-sm font-semibold">{post.user.name || post.user.email}</p>
              <p class="text-xs text-base-content/60">
                <time datetime={post.inserted_at}>{format_timestamp(post.inserted_at)}</time>
              </p>
            </div>
            <p class="mt-2 whitespace-pre-wrap break-words text-sm">{post.body}</p>
            <div class="mt-3 flex flex-wrap gap-2">
              <button
                :for={{slug, emoji} <- Feed.reaction_emojis()}
                type="button"
                id={"reaction-#{post.id}-#{slug}"}
                phx-click="toggle_reaction"
                phx-value-post-id={post.id}
                phx-value-emoji={emoji}
                data-reacted={reacted?(post, emoji, @current_scope.user.id)}
                aria-label={"React with #{slug}"}
                class={[
                  "flex items-center gap-1 rounded-full border px-2 py-0.5 text-sm transition-colors",
                  if(reacted?(post, emoji, @current_scope.user.id),
                    do: "border-primary bg-primary/10",
                    else: "border-base-300 bg-base-100 hover:bg-base-200"
                  )
                ]}
              >
                <span>{emoji}</span>
                <span :if={reaction_count(post, emoji) > 0} class="text-xs font-medium">
                  {reaction_count(post, emoji)}
                </span>
              </button>
              <button
                :if={post.user_id != @current_scope.user.id}
                type="button"
                id={"give-kudos-post-#{post.id}"}
                phx-click="give_kudos"
                phx-value-user-id={post.user_id}
                class="ml-auto flex items-center gap-1 rounded-full border border-base-300 bg-base-100 px-2 py-0.5 text-sm transition-colors hover:bg-base-200"
              >
                <span>🙌</span>
                <span class="text-xs font-medium">Kudos</span>
              </button>
            </div>
          </article>
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Feed.subscribe()

    {:ok,
     socket
     |> assign(:post_form, new_post_form())
     |> assign(:kudos_left, Kudos.remaining_budget(socket.assigns.current_scope))
     |> stream(:posts, Feed.list_posts(socket.assigns.current_scope))}
  end

  @impl true
  def handle_event("save_post", %{"post" => post_params}, socket) do
    case Feed.create_post(socket.assigns.current_scope, post_params) do
      {:ok, post} ->
        {:noreply,
         socket
         |> assign(:post_form, new_post_form())
         |> stream_insert(:posts, post, at: 0)}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :post_form, to_form(changeset))}
    end
  end

  @impl true
  def handle_event("toggle_reaction", %{"post-id" => post_id, "emoji" => emoji}, socket) do
    post = Feed.get_post!(socket.assigns.current_scope, post_id)

    case Feed.toggle_reaction(socket.assigns.current_scope, post, emoji) do
      {:ok, post} -> {:noreply, stream_insert(socket, :posts, post)}
      {:error, :invalid_emoji} -> {:noreply, socket}
    end
  end

  @impl true
  def handle_event("give_kudos", %{"user-id" => user_id}, socket) do
    receiver = Accounts.get_user!(user_id)

    case Kudos.give_kudos(socket.assigns.current_scope, receiver) do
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

  @impl true
  def handle_info({:post_created, %Post{} = post}, socket) do
    {:noreply, stream_insert(socket, :posts, post, at: 0)}
  end

  @impl true
  def handle_info({:reactions_updated, %Post{} = post}, socket) do
    {:noreply, stream_insert(socket, :posts, post)}
  end

  defp new_post_form do
    to_form(Feed.change_post(%Post{}))
  end

  defp reaction_count(post, emoji) do
    Enum.count(post.reactions, &(&1.emoji == emoji))
  end

  defp reacted?(post, emoji, user_id) do
    Enum.any?(post.reactions, &(&1.emoji == emoji and &1.user_id == user_id))
  end

  defp format_timestamp(datetime) do
    Calendar.strftime(datetime, "%b %-d, %Y · %H:%M")
  end
end
