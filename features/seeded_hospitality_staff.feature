Feature: Seeded hospitality staff
  The demo must look alive on first load. Seed a realistic roster for one hospitality business.
  All seeded users share one known password so switching users during the live demo is fast.

  Scenario: seeding the staff
    Given I run mix ecto.setup
    Then around 7 staff members exist, with hospitality flavored names and jobs (front desk, head chef, housekeeping lead, bartender, and so on)
    And they all share the same known password documented in the README

  Scenario: logging in as any seeded user
    Given the seeds have run
    When I log in with a seeded user email and the shared password
    Then I am in the app as that staff member
