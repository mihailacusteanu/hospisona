defmodule HospisonaWeb.FeedLive do
  use HospisonaWeb, :live_view

  alias Hospisona.Feed
  alias Hospisona.Feed.Post

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div id="feed" class="mx-auto max-w-2xl">
        <.header>
          Feed
          <:subtitle>What's happening across the company.</:subtitle>
        </.header>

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
  def handle_info({:post_created, %Post{} = post}, socket) do
    {:noreply, stream_insert(socket, :posts, post, at: 0)}
  end

  defp new_post_form do
    to_form(Feed.change_post(%Post{}))
  end

  defp format_timestamp(datetime) do
    Calendar.strftime(datetime, "%b %-d, %Y · %H:%M")
  end
end
