Feature: Real time message delivery
  Phoenix PubSub, one topic per conversation. No polling, no page refresh.
  The live demo is two browser windows side by side.

  Scenario: messages appear instantly
    Given two users have the same conversation open in two browsers
    When one of them sends a message
    Then the other sees it appear without refreshing

  Scenario: no cross talk between conversations
    Given I have conversation A open
    When a message is sent in conversation B
    Then nothing changes in my view of conversation A
