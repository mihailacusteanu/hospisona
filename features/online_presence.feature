Feature: Online presence
  Phoenix Presence on a single topic. Green dot online, gray dot offline.

  Scenario: seeing who is online
    Given a colleague has the app open
    Then I see a green dot next to their name in the conversation list

  Scenario: going offline
    Given a colleague closes the app
    Then their dot turns gray without me refreshing
