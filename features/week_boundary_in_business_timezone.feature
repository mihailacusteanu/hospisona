Feature: Week boundary in business timezone
  Came out of the milestone 3 review: the weekly reset is midnight UTC, but a
  UK hospitality business expects midnight local time — during BST the budget
  and board would flip an hour off. Compute the week start in the business
  timezone (hardcode Europe/London for the POC) and convert to UTC for the
  query. Budget and board must use the same boundary.

  Scenario: week starts at local midnight
    Given the business timezone is Europe/London
    Then the kudos week starts at midnight local time between Sunday and Monday
    And the budget and the board use that same boundary

  Scenario: BST does not shift the boundary
    Given the UK is on summer time
    Then a kudos given Sunday 23:30 local time still counts for the ending week
