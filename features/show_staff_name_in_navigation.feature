Feature: Show staff name in navigation
  Came out of the milestone 1 review: the nav identifies you by email but the
  seeded staff have proper names. Names make the demo feel human, emails feel
  like a debug view. Self-registered users only fill email and password today,
  so we need a fallback.

  Scenario: nav shows my name
    Given I am logged in as a seeded staff member
    Then the navigation shows my name instead of my email

  Scenario: fallback to email
    Given I am logged in as a user without a name
    Then the navigation shows my email
