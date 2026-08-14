defmodule HospisonaWeb.SeededStaffLoginTest do
  use HospisonaWeb.ConnCase, async: true

  alias Hospisona.Seeds

  # The shared demo password documented in the README.
  @shared_password "hospitality123"

  describe "logging in as a seeded user" do
    setup do
      Seeds.run()
      :ok
    end

    test "any seeded email with the shared password lands in the app", %{conn: conn} do
      user = Hospisona.Repo.all(Hospisona.Accounts.User) |> hd()

      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => @shared_password}
        })

      assert get_session(conn, :user_token)
      assert redirected_to(conn) == ~p"/feed"

      conn = get(conn, ~p"/feed")
      assert html_response(conn, 200) =~ user.email
    end
  end
end
