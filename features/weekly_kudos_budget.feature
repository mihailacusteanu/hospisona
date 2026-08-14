Feature: Weekly kudos budget
  Each user can give 3 kudos per week, from anywhere. Scarcity is what makes kudos meaningful.
  We started with three overlapping rules (weekly count, one per day from dms, quick kudos
  from posts) and simplified to this single rule.
  The week is the calendar week, resetting at midnight between Sunday and Monday.
  Implementation note: the budget is computed by querying kudos inserted_at in the current
  week. No cron job, no stored counters, nothing to drift.

  Scenario: spending the budget
    Given I have given 2 kudos this week
    Then I can see I have 1 kudos left to give

  Scenario: budget exhausted
    Given I have given 3 kudos this week
    When I try to give another one
    Then it is not allowed and I can see my budget is spent

  Scenario: budget resets on Monday
    Given I spent all my kudos last week
    When the new week starts at midnight between Sunday and Monday
    Then I have 3 kudos to give again
