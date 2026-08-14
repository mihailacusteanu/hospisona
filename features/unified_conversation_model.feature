Feature: Unified conversation model
  One model for both the public channel and DMs. A conversation has a type (channel or dm),
  members and messages. A DM is just a 2-member conversation. One message pipeline, one
  PubSub topic pattern, one UI component. We deliberately rejected separate dm/group schemas.

  Scenario: conversations hold messages
    Given a conversation with members
    When a member sends a message
    Then the message belongs to that conversation with author and timestamp

  Scenario: only members can read and write
    Given a dm conversation between two users
    When a third user tries to open it
    Then they cannot see it or post to it
