# CROSS-USER ISOLATION coverage — the role-tier invariant AND cross-tenant
# isolation, asserted with both identities live in one scenario (each in its own
# context via "seeded session in their own context") so isolation is proven, not
# faked by swapping a single session.
#
# Two threat surfaces:
#   1. ROLE-TIER LEAK — a plain user must NOT see the MOD tier, and a mod must
#      NOT see the ADMIN tier, even when a more-privileged user is live in the
#      same scenario. The display-layer tier is backed by the bff-api role gate.
#   2. CROSS-TENANT — a domain-B user's bff_ session must not read domain-A
#      data; the user-/mod-bff-api re-enforces role + scope, so the call
#      fails-closed (401 unauth / 403 forbidden) even if the UI were bypassed.
#
# @cluster — ships dark; config filters `not @cluster` so no live stack is needed.
@cluster @mastodon-ui @cross-user
Feature: Cross-user isolation — role-tier leaks and cross-tenant reads are denied
  As the federated social platform
  I must keep each role tier and each tenant isolated from the others
  So an under-privileged or cross-tenant token can neither see nor mutate beyond its grant

  Scenario: a plain user never sees the MOD tier even alongside a live mod
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-mod" has a seeded session in their own context
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon-mod" navigates to "/social/mastodon"
    And "e2e-mastodon" opens the actions menu on the first post
    And "e2e-mastodon-mod" opens the actions menu on the first post
    Then "e2e-mastodon" does not see the "tier-mod" tier
    And "e2e-mastodon-mod" sees the "tier-mod" tier

  Scenario: a mod never sees the ADMIN tier even alongside a live admin
    Given "e2e-mastodon-mod" has a seeded session in their own context
    And "e2e-mastodon-admin" has a seeded session in their own context
    When "e2e-mastodon-mod" navigates to "/social/mastodon"
    And "e2e-mastodon-admin" navigates to "/social/mastodon"
    And "e2e-mastodon-mod" opens the actions menu on the first post
    And "e2e-mastodon-admin" opens the actions menu on the first post
    Then "e2e-mastodon-mod" does not see the "tier-admin" tier
    And "e2e-mastodon-admin" sees the "tier-admin" tier

  Scenario: a plain user is denied the mod-bff moderation queue (403)
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-mod" has a seeded session in their own context
    When "e2e-mastodon" GETs "/bff/mod/moderation"
    Then the response status is 403

  Scenario: a domain-B user cannot server-wide block via the mod-bff (403)
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-tenant2-mastodon" has a seeded session in their own context
    When "e2e-tenant2-mastodon" POSTs "/bff/mod/block"
    Then the response status is 403

  Scenario: an unauthenticated client is rejected by the mod-bff (401)
    Given a clean session
    When the unauthenticated client GETs "/bff/mod/moderation"
    Then the response status is 401
