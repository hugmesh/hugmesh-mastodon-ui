# USER-SITUATIONAL coverage — the ROLE_MASTODON platform access gate + the
# role-tiered action surface, ALLOW + DENY + disabled+helptext.
#
# The mastodon-ui is a native-federation REMOTE the host mounts at
# /social/mastodon ONLY for a session carrying the ROLE_MASTODON platform role
# (the host's social guard). A role-absent user is bounced to /login. Within the
# remote, the role-actions menu renders three ADDITIVE tiers driven by
# SessionService.isUser/isMod/isAdmin:
#   tier-user  — every authed user (self-block + recommend-instance-block).
#   tier-mod   — mod OR admin (server-wide block + moderation queue).
#   tier-admin — admin only; decide (approve/deny) is wired to admin-bff-api's
#                POST /bff/admin/moderation/{id}/decide (mastodon-ui#36), NOT a
#                stub. The scenario below asserts the real decide-effect
#                disclosure text (role-actions-menu.component.html's
#                admin-stub-note no longer carries a data-stub attribute).
#
# @cluster — wave 2b ships DARK. These need the host shell serving the federated
# remote + a live session (and a rendered toot for the menu to mount on), so
# they're tagged @cluster and the config filters them out (`tags: 'not @cluster'`)
# so the default run requires no live stack. They still COMPILE + DISCOVER (a
# no-filter bddgen + `playwright test --list` proves it) — unlike playwright-bdd's
# reserved @skip, which drops a scenario from generation entirely.
@cluster @mastodon-ui @user-situational
Feature: Mastodon social surface — platform-role access and role-tiered actions
  As the hugmesh.net host mounting the Mastodon remote
  I must admit only ROLE_MASTODON sessions and show each action tier only to its role
  So the social surface and its moderation powers never leak to an under-privileged user

  Scenario: a ROLE_MASTODON user reaches the social timeline (ALLOW)
    Given "e2e-mastodon" has a seeded session
    When "e2e-mastodon" navigates to "/social/mastodon"
    Then "e2e-mastodon" sees the "mastodon-view" view

  Scenario: a user without ROLE_MASTODON is bounced from the social surface (DENY)
    Given "e2e-user" has a seeded session
    When "e2e-user" navigates to "/social/mastodon"
    Then "e2e-user" is redirected to the login page

  Scenario: a plain social user gets only the USER tier (ALLOW + DENY floor)
    Given "e2e-mastodon" has a seeded session
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" opens the actions menu on the first post
    Then "e2e-mastodon" sees the "tier-user" tier
    And "e2e-mastodon" can use the "user-block-mastodon" control
    And "e2e-mastodon" does not see the "tier-mod" tier
    And "e2e-mastodon" does not see the "tier-admin" tier

  Scenario: a mod gets the USER and MOD tiers but never the ADMIN tier
    Given "e2e-mastodon-mod" has a seeded session
    When "e2e-mastodon-mod" navigates to "/social/mastodon"
    And "e2e-mastodon-mod" opens the actions menu on the first post
    Then "e2e-mastodon-mod" sees the "tier-user" tier
    And "e2e-mastodon-mod" sees the "tier-mod" tier
    And "e2e-mastodon-mod" can use the "mod-block-user" control
    And "e2e-mastodon-mod" does not see the "tier-admin" tier

  Scenario: an admin gets all three tiers, with the real decide-effect disclosure
    Given "e2e-mastodon-admin" has a seeded session
    When "e2e-mastodon-admin" navigates to "/social/mastodon"
    And "e2e-mastodon-admin" opens the actions menu on the first post
    Then "e2e-mastodon-admin" sees the "tier-user" tier
    And "e2e-mastodon-admin" sees the "tier-mod" tier
    And "e2e-mastodon-admin" sees the "tier-admin" tier
    And "e2e-mastodon-admin" sees the admin decide-effect disclosure
