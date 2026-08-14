Feature: User authentication
  Use mix phx.gen.auth for this, don't hand-roll auth. No roles for now, everyone is a regular user.
  We reconsidered a pick-a-user login but gen.auth is more realistic and reviewers know it.

  Scenario: registering an account
    Given I am on the registration page
    When I fill in my email and password
    Then an account is created and I am logged in

  Scenario: logging in
    Given I have an account
    When I submit my email and password on the login page
    Then I am logged in and redirected into the app

  Scenario: protected pages
    Given I am not logged in
    When I try to visit the feed or chat
    Then I am redirected to the login page
