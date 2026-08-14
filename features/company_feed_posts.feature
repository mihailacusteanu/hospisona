Feature: Company feed posts
  This is the "part of something bigger" surface, the emphasis of the whole POC.
  Anyone on staff can post, no roles. Newest first.

  Scenario: posting to the feed
    Given I am logged in and on the Feed tab
    When I write something in the composer and submit
    Then my post appears at the top of the feed with my name and a timestamp

  Scenario: reading the feed
    Given colleagues have posted
    When I open the Feed tab
    Then I see their posts newest first

  Scenario: posts show up live
    Given I have the feed open
    When a colleague posts from another browser
    Then their post appears at the top without me refreshing
