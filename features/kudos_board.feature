Feature: Kudos board
  A weekly board of kudos received. Counts only, sorted desc. Givers stay anonymous.
  We show the full list for now; if ranking feels harsh on people at zero, the cheap
  fix is showing only the top 5. Noted, not built.

  Scenario: viewing the board
    Given colleagues received kudos this week
    When I open the Kudos board tab
    Then I see staff members with their kudos received count for the current week
    And they are sorted by count, highest first

  Scenario: the board is weekly
    Given a colleague received many kudos last week and none this week
    When I open the board this week
    Then their count shows for this week only

  Scenario: counts only, no givers
    Given the board shows counts
    Then nowhere does it reveal who gave any kudos
