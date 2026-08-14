Feature: Remove all-time received count
  Came out of the milestone 3 review: Kudos.received_count/1 counts all-time
  and is only used by tests since weekly_board took over. Misleading next to
  a weekly product rule. Remove it and point its tests at the weekly board,
  or scope it to the week if a caller actually needs it.

  Scenario: no dead kudos API
    Given the kudos context
    Then there is no all-time received count function left
    And every test that used it asserts through the weekly board instead
