Feature: App navigation
  The shell of the app. Keep it to three tabs, nothing more.

  Scenario: main navigation
    Given I am logged in
    Then I see a top navigation with Feed, Chat and Kudos board tabs
    And I see who I am logged in as
    And I can log out from there

  Scenario: landing page
    Given I am logged in
    When I visit the root path
    Then I land on the Feed
