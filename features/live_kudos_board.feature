Feature: Live kudos board
  Came out of the milestone 3 review: the board loads on mount only, so a
  board open in another window goes stale until refresh. Broadcast on a kudos
  topic when kudos are given and re-rank the open board live, like the rest
  of the app already behaves.

  Scenario: board updates without refresh
    Given I have the kudos board open
    When a colleague receives a kudos from someone else
    Then their count and position on the board update without me refreshing

  Scenario: givers stay anonymous in the live update
    Given the board updates live
    Then the update carries counts only, never who gave the kudos
