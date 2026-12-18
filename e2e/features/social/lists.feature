# USER-SITUATIONAL coverage — Lists (lists-index.component.ts renders GET
# /api/v1/lists + now CREATES via POST /api/v1/lists from its own control; the
# mastodon-timeline `list` source renders GET /api/v1/timelines/list/:id). The
# earlier wave recorded lists as a PRODUCT gap ("only RENDERS existing lists; no
# create-list UI"). That gap is now CLOSED: the create-list control ships, so the
# first scenario drives the REAL UI (fill the title, click "Create list", capture
# the created list's true id off the POST response) instead of the raw-API seed.
# The list-timeline scenario still API-seeds the MEMBER-ADD (there is no add-to-
# list UI yet — a separate, still-open gap), exactly like the follower seed.
#
# HONESTY CONTRACT:
#   - the list is created through the real control and its id is captured off the
#     POST response; the index/timeline assertions read that true id, never a
#     fabricated one.
#   - the list-timeline scenario proves the actual list feed: a member the owner
#     really follows (real follow seed) is added to the list (real add-member
#     call), that member posts a real status, and it is observed in the list
#     timeline — reach the home/public timelines would show regardless is NOT
#     what is asserted; the list route (/lists/:id) is.
#
# PERSONA SAFETY: the owner (e2e-mastodon) FOLLOWS the member (e2e-mastodon-2) — a e2e-mastodon→
# e2e-mastodon-2 outbound follow, orthogonal to the inbound e2e-tenant2-mastodon→e2e-mastodon / e2e-mastodon-2↛
# e2e-mastodon relationships post-visibility.feature relies on, so it cannot poison
# those preconditions on a live stack.
#
# @cluster — ships dark; the default config filters `not @cluster`. bddgen still
# compiles + lists every scenario.
@cluster @mastodon-ui @user-situational @social
Feature: Lists — the lists index and a list's own timeline

  Scenario: creating a list from the in-app control shows it in the index and links to its timeline
    Given "e2e-mastodon" has a seeded session
    When "e2e-mastodon" navigates to "/social/mastodon/lists"
    And "e2e-mastodon" creates a list titled "Close friends" using the create-list control
    Then "e2e-mastodon" sees the "Close friends" list in the lists index
    And the "Close friends" list opens its list timeline when clicked

  Scenario: a list timeline carries a post from a member of that list
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon" follows "e2e-mastodon-2" on mastodon
    And "e2e-mastodon" creates a mastodon list named "Reading" including "e2e-mastodon-2"
    And "e2e-mastodon-2" navigates to "/social/mastodon"
    And "e2e-mastodon-2" posts a "public" status tagged "list-post"
    And "e2e-mastodon" navigates to the "Reading" list timeline
    Then the "list-post" status appears in the "Reading" list timeline for "e2e-mastodon" within 90 seconds
