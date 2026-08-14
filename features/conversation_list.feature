Feature: Conversation list
  The chat tab sidebar. Public channel pinned on top, then my dms.

  Scenario: listing my conversations
    Given I am logged in and open the Chat tab
    Then I see the public channel first
    And below it my dm conversations
    And each row shows a preview of the last message

  Scenario: opening a conversation
    Given I see the conversation list
    When I click a row
    Then that conversation opens with its message history

  Scenario: starting a new dm from the list
    Given I see the conversation list
    Then I have a way to pick any colleague and start a dm from there
