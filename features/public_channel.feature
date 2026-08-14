Feature: Public channel
  Exactly one public channel for now. It is for things everyone should see.
  DMs exist so this channel does not get overloaded with 1-to-1 stuff.

  Scenario: everyone is in the public channel
    Given the seeds have run
    Then a single public channel exists
    And every staff member is a member of it automatically

  Scenario: posting to the channel
    Given I am logged in
    When I open the public channel and send a message
    Then everyone in the org can see it

  Scenario: new users join the channel
    Given a new user registers
    Then they are added to the public channel automatically
