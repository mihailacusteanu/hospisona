Feature: Giving kudos
  Kudos are given privately so people give them freely. The giver stays anonymous,
  only the receiver gets recognized. You can give kudos from wherever you notice
  someone did something great: on a feed post or inside a dm.

  Scenario: giving kudos from a feed post
    Given I see a colleague's post in the feed
    When I click the give kudos action on it
    Then the author receives one kudos from me

  Scenario: giving kudos from a dm
    Given I am in a dm with a colleague
    When I click the give kudos action in the conversation
    Then that colleague receives one kudos from me

  Scenario: the giver is not shown
    Given a colleague received kudos
    Then nobody can see who gave them, not even the receiver

  Scenario: no kudos to yourself
    Given I am logged in
    Then there is no way to give kudos to myself
