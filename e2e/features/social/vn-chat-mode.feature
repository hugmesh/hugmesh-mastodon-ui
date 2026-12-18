# VN CHAT MODE — visual-novel presentation of a direct-message conversation
# (vn-chat-view.component.ts behind the per-conversation
# data-testid="conversation-vn-toggle" in the Conversations column). The stage
# is built ENTIRELY from shipped local assets (assets/vn/scenes — SceneService)
# plus the conversation's own accounts/statuses; message bodies pass through the
# SAME DOMPurify gate as toot-card, so nothing here widens the federated-HTML
# surface.
#
# HONESTY CONTRACT:
#   - the conversation asserted here is created by a DIFFERENT persona than the
#     observer (e2e-mastodon-2 direct-messages e2e-mastodon), same as direct-messages.feature —
#     a pass can never be explained by the observer seeing their own draft.
#   - the thread-navigation scenario asserts on REAL ordered statuses it created
#     itself (two tagged messages), not on pre-seeded fixtures.
#   - the scene-persistence scenario proves the durable half (the choice
#     survives a full reload — localStorage + GET/PUT /bff/user/preferences),
#     not merely the same-page signal update.
#   - the VN reply is a REAL child status: the step captures the POST response
#     and asserts visibility=direct + in_reply_to_id set before believing it,
#     then observes it land in the original sender's Conversations.
#
# @cluster — ships dark; the default config filters `not @cluster` so no live
# stack is needed. bddgen still compiles + lists every scenario. Un-tag once the
# env-test-build live wiring lands (same lifecycle as every other @cluster
# feature here).
#
# Step-definitions now live in e2e/features/steps/vn-chat-mode-steps.ts
# (landed alongside voice-video-live-steps.ts, closing the repo-wide 39-step
# validate-gate gap — see that file's header for the other 21). A no-filter
# `npx bddgen` (the same invocation `.gitlab-ci.yml`'s e2e:bdd job runs) now
# exits 0 against the shipped markup (conversations-column.component.html's
# `conversation-vn-toggle` + vn-chat-view.component.ts's `vn-position` /
# `vn-nameplate` / `vn-sprite-*` / `vn-dialog-text` / `vn-scene-bg` testids).
# Still needs a real run against a live stack to verify before un-@cluster-ing.
@cluster @mastodon-ui @cross-user @social
Feature: VN chat mode — a direct conversation presented as a visual novel

  Background:
    Given "e2e-mastodon" has a seeded session in their own context
    And "e2e-mastodon-2" has a seeded session in their own context
    And "e2e-mastodon-2" posts a direct status to "e2e-mastodon" tagged "vn-seed"
    And the "vn-seed" status appears in the conversations of "e2e-mastodon" within 90 seconds

  Scenario: toggling VN mode swaps the conversation into the visual-novel stage and back
    When "e2e-mastodon" navigates to "/social/mastodon/direct"
    And "e2e-mastodon" toggles VN mode on the "vn-seed" conversation
    Then the VN toggle of the "vn-seed" conversation reads pressed
    And the visual-novel stage is shown for the "vn-seed" conversation
    And the VN dialogue box shows the "vn-seed" message attributed to "e2e-mastodon-2"
    And a participant sprite for "e2e-mastodon-2" is highlighted as the speaker
    When "e2e-mastodon" toggles VN mode on the "vn-seed" conversation
    Then the classic conversation row is shown for the "vn-seed" conversation

  Scenario: Prev/Next/Latest walk the real thread one message at a time
    Given "e2e-mastodon-2" replies to the "vn-seed" conversation tagged "vn-step-2"
    And the "vn-step-2" status appears in the conversations of "e2e-mastodon" within 90 seconds
    When "e2e-mastodon" navigates to "/social/mastodon/direct"
    And "e2e-mastodon" toggles VN mode on the "vn-seed" conversation
    Then the VN dialogue box shows the "vn-step-2" message
    When "e2e-mastodon" presses the VN "Prev" control
    Then the VN dialogue box shows the "vn-seed" message
    And the VN "Prev" control is disabled at the oldest message
    When "e2e-mastodon" presses the VN "Latest" control
    Then the VN dialogue box shows the "vn-step-2" message

  Scenario: the scene and prop choice is personal and survives a full reload
    When "e2e-mastodon" navigates to "/social/mastodon/direct"
    And "e2e-mastodon" toggles VN mode on the "vn-seed" conversation
    And "e2e-mastodon" opens the VN scene picker
    And "e2e-mastodon" picks the "Night city" scene
    And "e2e-mastodon" enables the "Lamp" prop
    Then the VN stage background is the "Night city" scene
    When "e2e-mastodon" reloads the page
    And "e2e-mastodon" toggles VN mode on the "vn-seed" conversation
    Then the VN stage background is the "Night city" scene
    And the "Lamp" prop is on the VN stage

  Scenario: replying from the VN dialogue seam delivers a real direct reply to the sender
    When "e2e-mastodon" navigates to "/social/mastodon/direct"
    And "e2e-mastodon" toggles VN mode on the "vn-seed" conversation
    And "e2e-mastodon" replies from the VN reply seam tagged "vn-reply"
    Then the captured "vn-reply" POST response has visibility "direct" and a set in_reply_to_id
    And the VN dialogue box shows the "vn-reply" message
    And the "vn-reply" status appears in the conversations of "e2e-mastodon-2" within 90 seconds
