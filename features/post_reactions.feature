Feature: Post reactions
  Emoji reactions on feed posts. Lightweight engagement, no comments for now
  (comments were considered and cut, they are a second mini chat system).

  Scenario: reacting to a post
    Given I see a post in the feed
    When I click one of the emoji reaction buttons
    Then my reaction is added and the count next to that emoji goes up

  Scenario: toggling a reaction off
    Given I already reacted to a post with an emoji
    When I click that same emoji again
    Then my reaction is removed and the count goes down

  Scenario: one reaction per emoji per user
    Given I already reacted to a post with an emoji
    Then clicking it more times never counts me twice
