Feature: Direct messages
  1-to-1 conversations for things you handle with one person alone.
  Find-or-create: the first time two people message each other the dm conversation is created,
  after that the same one is reused.

  Scenario: starting a dm
    Given I am logged in
    When I pick a colleague I have never messaged
    Then a dm conversation between the two of us is created and opened

  Scenario: reusing an existing dm
    Given I already have a dm with a colleague
    When I pick that colleague again
    Then I land in the same conversation with the history intact

  Scenario: dms are private
    Given a dm between two colleagues
    Then no other user can see that conversation anywhere
