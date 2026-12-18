# CROSS-USER coverage — the Notifications column (notifications-column.
# component.ts), which the merged waves never exercised. Covers the four
# status/relationship-driven types the component actually renders
# (NotificationsColumnComponent.verb(): mention / favourite / reblog / follow),
# the type-filter chips, and dismiss / clear-all.
#
# HONESTY CONTRACT:
#   - every notification is triggered by a REAL action from a DIFFERENT
#     persona than the recipient (victim-creates-first: the recipient's own
#     status is created first, then a different actor mentions/favourites/
#     boosts it, or follows them) — a pass can never be explained by the
#     recipient noticing their own activity.
#   - the mention scenario pairs the ALLOW (the mentioned account sees it)
#     with a DENY (an uninvolved bystander's own mailbox never carries it) —
#     mailbox scoping, asserted with a real bystander live in the scenario,
#     not merely assumed.
#   - "e2e-mastodon-mod" is the follow-notification actor (not e2e-tenant2-mastodon/e2e-mastodon-2/e2e-mastodon-domainlocked)
#     because those personas already carry LOAD-BEARING follow-relationship
#     meaning in merged/other-wave features (post-visibility's accepted
#     follower vs. non-follower, follow.feature's UI-follow demo); e2e-mastodon-mod
#     carries no such reservation.
#
# @cluster — ships dark; config filters `not @cluster` so no live stack is
# needed. bddgen still compiles + lists every scenario.
@cluster @mastodon-ui @cross-user @social
Feature: Notifications — cross-user delivery, honest mailbox scoping, filters and dismissal

  Scenario: a mention notifies the mentioned account, never an uninvolved bystander
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-tenant2-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon-2" navigates to "/social/mastodon"
    And "e2e-mastodon-2" posts a "public" status mentioning "e2e-mastodon" tagged "notif-mention"
    Then "e2e-mastodon" sees a "mention" notification from "e2e-mastodon-2" for the "notif-mention" status within 90 seconds
    And "e2e-tenant2-mastodon" never sees a "mention" notification from "e2e-mastodon-2" for the "notif-mention" status

  Scenario: a favourite notifies the post's author
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "public" status tagged "notif-fav"
    And "e2e-mastodon-2" favourites the "notif-fav" status
    Then "e2e-mastodon" sees a "favourite" notification from "e2e-mastodon-2" for the "notif-fav" status within 90 seconds

  Scenario: a boost notifies the post's author
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "public" status tagged "notif-boost"
    And "e2e-mastodon-2" boosts the "notif-boost" status
    Then "e2e-mastodon" sees a "boost" notification from "e2e-mastodon-2" for the "notif-boost" status within 90 seconds

  Scenario: a new follower notifies the followed account
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-mod" has a seeded session in their own context
    When "e2e-mastodon-mod" follows "e2e-mastodon" on mastodon
    Then "e2e-mastodon" sees a "follow" notification from "e2e-mastodon-mod" within 90 seconds

  Scenario: the type-filter chips isolate one notification type from a mixed inbox
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "public" status tagged "notif-filter"
    And "e2e-mastodon-2" favourites the "notif-filter" status
    And "e2e-mastodon-2" boosts the "notif-filter" status
    Then "e2e-mastodon" sees a "favourite" notification from "e2e-mastodon-2" for the "notif-filter" status within 90 seconds
    And "e2e-mastodon" sees a "boost" notification from "e2e-mastodon-2" for the "notif-filter" status within 90 seconds
    When "e2e-mastodon" selects the "Favourites" notification filter
    Then every visible notification for "e2e-mastodon" has type "favourite"
    When "e2e-mastodon" selects the "Boosts" notification filter
    Then every visible notification for "e2e-mastodon" has type "boost"

  Scenario: dismissing one notification removes only that one; clear-all empties the inbox
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "public" status tagged "notif-dismiss-a"
    And "e2e-mastodon" posts a "public" status tagged "notif-dismiss-b"
    And "e2e-mastodon-2" favourites the "notif-dismiss-a" status
    And "e2e-mastodon-2" boosts the "notif-dismiss-b" status
    Then "e2e-mastodon" sees a "favourite" notification from "e2e-mastodon-2" for the "notif-dismiss-a" status within 90 seconds
    And "e2e-mastodon" sees a "boost" notification from "e2e-mastodon-2" for the "notif-dismiss-b" status within 90 seconds
    When "e2e-mastodon" dismisses the notification from "e2e-mastodon-2" for the "notif-dismiss-a" status
    Then "e2e-mastodon" never sees a "favourite" notification from "e2e-mastodon-2" for the "notif-dismiss-a" status
    And "e2e-mastodon" sees a "boost" notification from "e2e-mastodon-2" for the "notif-dismiss-b" status within 30 seconds
    When "e2e-mastodon" clears all notifications
    Then "e2e-mastodon" sees no notifications
