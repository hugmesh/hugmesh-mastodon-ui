# CROSS-USER coverage — the USER-tier SELF-BLOCK'S OBSERVABLE CONSEQUENCES in
# BOTH directions (audit gap: self-block.feature only clicks the 'internal'
# block and asserts the disclosure text; nothing proved the block DOES
# anything, and the 'mastodon'-platform external push was never exercised).
#
# What a Mastodon-platform self-block must really do:
#   FORWARD  — the blocked account's posts disappear from the BLOCKER'S
#              timelines (victim-creates-first: the post is SEEN before the
#              block — the positive control — and GONE after).
#   REVERSE  — the block force-severs the relationship in BOTH directions, so a
#              blocked account that previously followed the blocker loses
#              follower reach: the blocker's NEW followers-only posts never
#              arrive in the blocked account's home timeline, and the
#              relationship reads following:false from the blocked side.
#
# HONEST-FAILURE-NOTE (same stance as mod-consequences.feature): the
# 'mastodon'-platform self-block's external leg (user-bff BlockService →
# homeserver block) only lands when `block.mastodon.enabled=true` on the
# deployment. These scenarios assert the REAL consequences; on a stack where
# the external leg is disabled the disappearance never happens and the
# scenario FAILS — the honest outcome, never faked by trusting the click.
#
# PERSONA SAFETY: the blocked target is the DEDICATED "e2e-mastodon-3" persona
# (destructive-action target by charter). The blocker is "e2e-mastodon": a USER-tier
# self-block affects only what e2e-mastodon sees, and the one relationship this
# feature creates (e2e-mastodon-3 → e2e-mastodon) is severed by the block itself at the
# end — no other feature relies on e2e-mastodon-3 following e2e-mastodon.
#
# @cluster — ships dark; the default config filters `not @cluster`. bddgen
# still compiles + lists every scenario.
@cluster @mastodon-ui @cross-user @social
Feature: Self-block consequences — blocking really hides them, and really severs their reach back

  Scenario: blocking an account removes their posts from the blocker's timelines (victim-creates-first)
    Given "e2e-mastodon-3" has a seeded session in their own context
    And "e2e-mastodon" has a seeded session in their own context
    When "e2e-mastodon-3" navigates to "/social/mastodon"
    And "e2e-mastodon-3" posts a "public" status tagged "sbc-src"
    Then the "sbc-src" status appears in the federated timeline of "e2e-mastodon" within 90 seconds
    When "e2e-mastodon" opens the actions menu on the "sbc-src" status
    And "e2e-mastodon" clicks the "user-block-mastodon" control in the actions panel
    Then "e2e-mastodon" sees the safety outcome disclosing the external push state
    And the "sbc-src" status disappears from the federated timeline of "e2e-mastodon" within 120 seconds

  Scenario: blocking force-severs the mutual relationship — the blocked follower loses followers-only reach
    Given "e2e-mastodon-3" has a seeded session in their own context
    And "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-3" follows "e2e-mastodon" on mastodon
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "private" status tagged "sbc-priv-before"
    Then the "sbc-priv-before" status appears in the home timeline of "e2e-mastodon-3" within 90 seconds
    When "e2e-mastodon-3" navigates to "/social/mastodon"
    And "e2e-mastodon-3" posts a "public" status tagged "sbc-handle"
    Then the "sbc-handle" status appears in the federated timeline of "e2e-mastodon" within 90 seconds
    When "e2e-mastodon" opens the actions menu on the "sbc-handle" status
    And "e2e-mastodon" clicks the "user-block-mastodon" control in the actions panel
    Then "e2e-mastodon" sees the safety outcome disclosing the external push state
    And the relationship from "e2e-mastodon-3" to "e2e-mastodon" reads not-following within 120 seconds
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "private" status tagged "sbc-priv-after"
    Then the "sbc-priv-after" status appears in the home timeline of "e2e-mastodon" within 30 seconds
    And the "sbc-priv-after" status never appears in the home timeline of "e2e-mastodon-3"
