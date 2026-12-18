# CROSS-USER coverage — the per-status action bar (toot-card.component.html):
# boost, favourite, bookmark, reply. Every status acted on here is created by a
# DIFFERENT persona than the one boosting/favouriting/bookmarking/replying
# (victim-creates-first), so a pass can never be explained by an actor
# observing their own content.
#
# HONESTY CONTRACT:
#   - BOOST is a REACH action: the booster's own home timeline shows the boost
#     (Mastodon's home-timeline contract includes self + follows), and the
#     ORIGINAL author observes the real reblogs_count climb — read off the
#     server, not the booster's optimistic local toggle.
#   - FAVOURITE and BOOKMARK are PRIVATE-to-actor lists (GET /api/v1/favourites
#     and /api/v1/bookmarks always scope to the caller). Each scenario proves
#     the ALLOW (the actor's own list carries it) THEN the DENY (no one else's
#     list ever does, re-checked across full reload cycles) — the honest
#     ALLOW+DENY pair for a privacy-scoped feature.
#   - REPLY posts a real child status and is observed both as a real
#     descendant on the parent's permalink thread and as an incremented reply
#     count on the parent, read by the parent's OWN author.
#
# @cluster — ships dark; config filters `not @cluster` so no live stack is
# needed. bddgen still compiles + lists every scenario.
@cluster @mastodon-ui @cross-user @social
Feature: Status actions — boost, favourite, bookmark and reply, observed cross-user

  Scenario: boosting another user's post reaches the booster's own timeline and the author sees the count climb
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "public" status tagged "boost-src"
    Then the "boost-src" status appears in the federated timeline of "e2e-mastodon-2" within 90 seconds
    When "e2e-mastodon-2" boosts the "boost-src" status
    Then "e2e-mastodon-2" sees their own boost of the "boost-src" status in their home timeline within 30 seconds
    And the "boost-src" status shows a boost count of 1 for "e2e-mastodon" within 90 seconds

  Scenario: favouriting a post is visible only to the favouriter (ALLOW + DENY)
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-tenant2-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "public" status tagged "fav-src"
    Then the "fav-src" status appears in the federated timeline of "e2e-mastodon-2" within 90 seconds
    When "e2e-mastodon-2" favourites the "fav-src" status
    Then "e2e-mastodon-2" sees the "fav-src" status in their favourites within 30 seconds
    And "e2e-mastodon" never sees the "fav-src" status in their favourites
    And "e2e-tenant2-mastodon" never sees the "fav-src" status in their favourites

  Scenario: bookmarking a post is visible only to the bookmarker, even to the post's own author (ALLOW + DENY)
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "public" status tagged "bookmark-src"
    Then the "bookmark-src" status appears in the federated timeline of "e2e-mastodon-2" within 90 seconds
    When "e2e-mastodon-2" bookmarks the "bookmark-src" status
    Then "e2e-mastodon-2" sees the "bookmark-src" status in their bookmarks within 30 seconds
    And "e2e-mastodon" never sees the "bookmark-src" status in their bookmarks

  Scenario: a reply from another user lands on the thread and increments the parent's reply count
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon" navigates to "/social/mastodon"
    And "e2e-mastodon" posts a "public" status tagged "reply-src"
    Then the "reply-src" status appears in the federated timeline of "e2e-mastodon-2" within 90 seconds
    When "e2e-mastodon-2" replies to the "reply-src" status tagged "reply-child"
    Then "e2e-mastodon" sees the "reply-child" status among the replies to the "reply-src" status within 90 seconds
    And the reply count for the "reply-src" status reaches 1 for "e2e-mastodon" within 90 seconds
