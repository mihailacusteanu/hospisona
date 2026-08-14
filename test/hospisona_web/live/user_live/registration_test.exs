defmodule HospisonaWeb.UserLive.RegistrationTest do
  use HospisonaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Hospisona.AccountsFixtures

  describe "Registration page" do
    test "renders registration page", %{conn: conn} do
      {:ok, _lv, html} = live(conn, ~p"/users/register")

      assert html =~ "Register"
      assert html =~ "Log in"
    end

    test "redirects if already logged in", %{conn: conn} do
      result =
        conn
        |> log_in_user(user_fixture())
        |> live(~p"/users/register")
        |> follow_redirect(conn, ~p"/feed")

      assert {:ok, _conn} = result
    end

    test "renders errors for invalid data", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      result =
        lv
        |> element("#registration_form")
        |> render_change(user: %{"email" => "with spaces"})

      assert result =~ "Register"
      assert result =~ "must have the @ sign and no spaces"
    end
  end

  describe "register user" do
    test "creates account with email and password and logs the user in", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      email = unique_user_email()

      form =
        form(lv, "#registration_form",
          user: %{"email" => email, "password" => valid_user_password()}
        )

      render_submit(form)
      conn = follow_trigger_action(form, conn)

      assert redirected_to(conn) == ~p"/feed"
      assert get_session(conn, :user_token)

      # the account exists and is immediately usable in the app
      assert Hospisona.Accounts.get_user_by_email(email)
      conn = get(conn, ~p"/feed")
      assert html_response(conn, 200)
    end

    test "adds the new user to the public channel automatically", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      email = unique_user_email()

      lv
      |> form("#registration_form",
        user: %{"email" => email, "password" => valid_user_password()}
      )
      |> render_submit()

      user = Hospisona.Accounts.get_user_by_email(email)
      assert %Hospisona.Chat.Conversation{} = channel = Hospisona.Chat.get_public_channel()
      assert Hospisona.Chat.member?(channel, user)
    end

    test "renders errors for a too short password", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      result =
        lv
        |> form("#registration_form",
          user: %{"email" => unique_user_email(), "password" => "short"}
        )
        |> render_submit()

      assert result =~ "should be at least 12 character(s)"
    end

    test "renders errors for duplicated email", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      user = user_fixture(%{email: "test@email.com"})

      result =
        lv
        |> form("#registration_form",
          user: %{"email" => user.email, "password" => valid_user_password()}
        )
        |> render_submit()

      assert result =~ "has already been taken"
    end
  end

  describe "registration navigation" do
    test "redirects to login page when the Log in button is clicked", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      {:ok, _login_live, login_html} =
        lv
        |> element("main a", "Log in")
        |> render_click()
        |> follow_redirect(conn, ~p"/users/log-in")

      assert login_html =~ "Log in"
    end
  end
end
