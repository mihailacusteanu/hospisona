defmodule HospisonaWeb.KudosComponents do
  @moduledoc """
  Shared UI for the weekly kudos budget.
  """

  use Phoenix.Component

  alias Hospisona.Kudos

  attr :kudos_left, :integer, required: true

  def kudos_budget(assigns) do
    ~H"""
    <p
      id="kudos-budget"
      class={[
        "mt-4 inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-medium",
        if(@kudos_left > 0,
          do: "border-base-300 bg-base-100 text-base-content/70",
          else: "border-warning/40 bg-warning/10 text-warning-content/80"
        )
      ]}
    >
      <span aria-hidden="true">🙌</span>
      <span :if={@kudos_left > 0}>
        {@kudos_left} of {Kudos.weekly_budget()} kudos left to give this week
      </span>
      <span :if={@kudos_left == 0}>Weekly kudos budget spent — resets Monday</span>
    </p>
    """
  end
end
