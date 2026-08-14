Feature: Atomic kudos budget enforcement
  Came out of the milestone 3 review: give_kudos is check-then-insert, so two
  very fast concurrent gives from the same user could spend a 4th kudos.
  Enforce the budget atomically, e.g. count and insert inside one transaction
  with the giver's kudos rows locked, so the limit holds under concurrency.

  Scenario: concurrent gives cannot exceed the budget
    Given I have 1 kudos left this week
    When two of my sessions give kudos at exactly the same time
    Then only one kudos is inserted
    And the other attempt gets the budget exhausted error

  Scenario: normal giving still works
    Given I have kudos left this week
    When I give a kudos
    Then it is inserted and my remaining budget goes down by one
