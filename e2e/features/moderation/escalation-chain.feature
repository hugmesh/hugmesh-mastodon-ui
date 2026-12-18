# MULTI-USER coverage — the FULL USER→MOD→ADMIN moderation escalation chain
# (audit gap: each link only ever tested in isolation as control-renders or
# API-200s; no scenario drove recommend → queue row → refer → decide end to
# end, and AdminBffService.decide() was exercised nowhere).
#
# The chain, each hop in its OWN persona's context with a REAL click:
#   USER   e2e-mastodon  recommends a block of a remote instance (reason attached) —
#                  POST /bff/user/recommend-instance-block via the actions menu;
#   MOD    e2e-mastodon-mod   opens the moderation queue, sees the row status
#                  'recommended', refers it — POST /bff/mod/moderation/{id}/refer
#                  → 'referred' (a mod CANNOT decide — refer is the only path);
#   ADMIN  e2e-mastodon-admin opens the queue, Approves — POST
#                  /bff/admin/moderation/{id}/decide?approve=true → 'approved',
#                  announced in the live region;
#   MOD    e2e-mastodon-mod   reloads the queue in their own context and sees 'approved' —
#                  the decision is visible across roles, not just to its author.
#
# HONESTY NOTES:
#   - the recommendation targets the INSTANCE of a real cross-domain persona
#     (e2e-tenant2-mastodon): instance() is the domain half of the acct, so the step FAILS
#     LOUDLY unless the runner exports E2E_USER_B_ACCT=user-b@<host> (the same
#     precondition the cross-domain post-visibility legs already carry);
#   - the queue row is located by its TARGET INSTANCE (this run's real
#     recommendation), and each status transition is read from the row's
#     rendered status cell — the API envelope alone is never trusted;
#   - each transition is also announced in the acting persona's live region
#     (the component's ok() copy) and asserted verbatim.
#
# @cluster — ships dark; the default config filters `not @cluster`.
@cluster @mastodon-ui @cross-user @moderation
Feature: Escalation chain — a user's recommendation travels through mod referral to an admin decision

  Scenario: recommend, refer, approve — the row's status advances at every hop and lands for the mod
    Given "e2e-tenant2-mastodon" has a seeded session in their own context
    And "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-mod" has a seeded session in their own context
    And "e2e-mastodon-admin" has a seeded session in their own context
    When "e2e-tenant2-mastodon" navigates to "/social/mastodon"
    And "e2e-tenant2-mastodon" posts a "public" status tagged "esc-src"
    Then the "esc-src" status appears in the federated timeline of "e2e-mastodon" within 90 seconds
    When "e2e-mastodon" opens the actions menu on the "esc-src" status
    And "e2e-mastodon" fills the actions reason with a run-unique note
    And "e2e-mastodon" recommends an instance block from the actions panel
    Then "e2e-mastodon" sees the recommendation acknowledged for the instance of "e2e-tenant2-mastodon"
    When "e2e-mastodon-mod" navigates to "/social/mastodon"
    And "e2e-mastodon-mod" opens the actions menu on the first post
    And "e2e-mastodon-mod" opens the moderation queue
    Then the moderation queue row for the instance of "e2e-tenant2-mastodon" reads status "recommended"
    When "e2e-mastodon-mod" refers that queue row to an admin
    Then the moderation queue row for the instance of "e2e-tenant2-mastodon" reads status "referred"
    And "e2e-mastodon-mod" sees the referral announced
    When "e2e-mastodon-admin" navigates to "/social/mastodon"
    And "e2e-mastodon-admin" opens the actions menu on the first post
    And "e2e-mastodon-admin" opens the moderation queue
    Then the moderation queue row for the instance of "e2e-tenant2-mastodon" reads status "referred"
    When "e2e-mastodon-admin" approves that queue row
    Then "e2e-mastodon-admin" sees the approval announced
    And the moderation queue row for the instance of "e2e-tenant2-mastodon" reads status "approved"
    When "e2e-mastodon-mod" opens the moderation queue
    Then the moderation queue row for the instance of "e2e-tenant2-mastodon" reads status "approved"
