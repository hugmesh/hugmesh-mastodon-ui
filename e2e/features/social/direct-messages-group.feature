# CROSS-USER coverage — GROUP (3+ participant) direct messages (audit gap:
# direct-messages.feature is strictly 1:1 + bystander DENY; the VN view even
# ships an 8-sprite cap for group DMs, yet nothing proved a direct status
# mentioning TWO accounts reaches both).
#
# The honesty trap this feature pins: Mastodon direct reach is MENTION-BASED.
# A reply that keeps every mention reaches everyone; a reply that DROPS a
# mention silently stops reaching the dropped account — that narrowing is the
# real product behaviour and the DENY leg here proves it with the dropped
# persona live in their own context.
#
# HONESTY CONTRACT (inherited from direct-messages.feature):
#   - the group thread is created by a DIFFERENT persona (e2e-mastodon-2) than both
#     observers; every reply is captured off the POST response (visibility
#     asserted 'direct') before any delivery claim;
#   - every DENY ("never appears") runs only AFTER the same scenario proved
#     the sibling delivery (the positive control), re-checked across reloads.
#
# @cluster — ships dark; the default config filters `not @cluster`.
@cluster @mastodon-ui @cross-user @social
Feature: Group direct messages — mention-based reach for three participants

  Scenario: a direct status mentioning two accounts reaches both conversations
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-tenant2-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon-2" navigates to "/social/mastodon"
    And "e2e-mastodon-2" posts a direct status to "e2e-mastodon" and "e2e-tenant2-mastodon" tagged "dm-group"
    Then the "dm-group" status appears in the conversations of "e2e-mastodon" within 90 seconds
    And the "dm-group" status appears in the conversations of "e2e-tenant2-mastodon" within 90 seconds

  Scenario: a reply keeping every mention reaches all participants; dropping a mention drops that account
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-tenant2-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    When "e2e-mastodon-2" navigates to "/social/mastodon"
    And "e2e-mastodon-2" posts a direct status to "e2e-mastodon" and "e2e-tenant2-mastodon" tagged "dm-group-src"
    Then the "dm-group-src" status appears in the conversations of "e2e-mastodon" within 90 seconds
    When "e2e-mastodon" replies to the group conversation "dm-group-src" keeping mentions of "e2e-mastodon-2" and "e2e-tenant2-mastodon" tagged "dm-group-keep"
    Then the "dm-group-keep" status appears in the conversations of "e2e-mastodon-2" within 90 seconds
    And the "dm-group-keep" status appears in the conversations of "e2e-tenant2-mastodon" within 90 seconds
    When "e2e-mastodon" replies to the group conversation "dm-group-src" mentioning only "e2e-mastodon-2" tagged "dm-group-narrow"
    Then the "dm-group-narrow" status appears in the conversations of "e2e-mastodon-2" within 90 seconds
    And the "dm-group-narrow" status never appears in the conversations of "e2e-tenant2-mastodon"
