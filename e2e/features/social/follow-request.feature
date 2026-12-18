# CROSS-USER coverage — FOLLOW REQUESTS on a LOCKED account (audit gap: the
# profile button renders 'Requested' (Relationship.requested) and the
# notifications column renders follow_request rows, but no scenario ever
# exercised a locked target: follow → Requested → approval → private reach.
# post-visibility only ever uses API-seeded ACCEPTED follows).
#
# UI vs API split (honest tooling): the FOLLOW is a real UI click and the
# 'Requested' label is the real rendered Relationship; the LOCK and the
# APPROVAL are API-seeded from the TARGET'S own cookie-authed session because
# the remote ships no profile-editing or follow-request-approval UI (both
# documented UI-absent in the audit's preferences inventory) — the observed
# surfaces are the requester's button state, the target's follow_request
# notification, and the post-approval private reach.
#
# PERSONA SAFETY: the locked target is "e2e-mastodon-3" (the destructive-action
# persona); the requester is "e2e-mastodon-2". e2e-mastodon-2's only reserved relationship
# meaning elsewhere is NON-follower OF USER-A (post-visibility) — a follow of
# e2e-mastodon-3 carries no reservation. The scenario RE-UNLOCKS e2e-mastodon-3 at
# the end so later runs of other features meet an unlocked account; a
# mid-scenario abort can leave the lock in place (re-running this scenario
# re-seeds it deterministically either way).
#
# @cluster — ships dark; the default config filters `not @cluster`.
@cluster @mastodon-ui @cross-user @social
Feature: Follow requests — a locked account gates followers behind approval

  Scenario: following a locked account reads Requested until approved, then private reach opens
    Given "e2e-mastodon-3" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    And "e2e-mastodon-3" sets their account locked "true" via the API
    When "e2e-mastodon-2" navigates to the profile of "e2e-mastodon-3"
    And "e2e-mastodon-2" clicks the follow button expecting a pending request
    Then "e2e-mastodon-2" sees the follow button labelled "Requested" for "e2e-mastodon-3"
    And "e2e-mastodon-3" sees a follow request notification from "e2e-mastodon-2" within 90 seconds
    When "e2e-mastodon-3" approves the follow request from "e2e-mastodon-2" via the API
    Then the relationship from "e2e-mastodon-2" to "e2e-mastodon-3" reads following within 90 seconds
    When "e2e-mastodon-3" navigates to "/social/mastodon"
    And "e2e-mastodon-3" posts a "private" status tagged "fr-private"
    Then the "fr-private" status appears in the home timeline of "e2e-mastodon-2" within 90 seconds
    And "e2e-mastodon-3" sets their account locked "false" via the API
