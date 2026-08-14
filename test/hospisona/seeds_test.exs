defmodule Hospisona.SeedsTest do
  use Hospisona.DataCase, async: true

  alias Hospisona.Accounts
  alias Hospisona.Accounts.User
  alias Hospisona.Chat
  alias Hospisona.Chat.Conversation
  alias Hospisona.Seeds

  # The shared demo password documented in the README.
  @shared_password "hospitality123"

  describe "run/0" do
    test "seeds around 7 hospitality staff members with names and jobs" do
      Seeds.run()

      users = Repo.all(User)
      assert length(users) == 7

      for user <- users do
        assert is_binary(user.name) and user.name != ""
        assert is_binary(user.job_title) and user.job_title != ""
      end

      job_titles = Enum.map(users, & &1.job_title)
      assert "Head Chef" in job_titles
      assert "Bartender" in job_titles
      assert "Housekeeping Lead" in job_titles
      assert Enum.any?(job_titles, &(&1 =~ "Front Desk"))
    end

    test "all seeded users share the documented password" do
      Seeds.run()

      for user <- Repo.all(User) do
        assert %User{} = Accounts.get_user_by_email_and_password(user.email, @shared_password)
      end
    end

    test "running seeds twice does not duplicate or fail" do
      Seeds.run()
      Seeds.run()

      assert Repo.aggregate(User, :count) == 7
    end

    test "creates a single public channel with every staff member in it" do
      Seeds.run()

      assert %Conversation{type: :channel} = channel = Chat.get_public_channel()
      assert Repo.aggregate(from(c in Conversation, where: c.type == :channel), :count) == 1

      for user <- Repo.all(User) do
        assert Chat.member?(channel, user)
      end
    end

    test "running seeds twice keeps a single public channel" do
      Seeds.run()
      Seeds.run()

      assert Repo.aggregate(from(c in Conversation, where: c.type == :channel), :count) == 1
    end
  end
end
