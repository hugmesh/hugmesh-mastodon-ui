import { Component, ViewEncapsulation } from '@angular/core';

/**
 * Carries the per-user appearance rules (appearance-rules.scss) with the remote.
 *
 * The host shell loads `remoteEntry.json` and the exposed routes only, never this remote's
 * global `styles.css`, so rules that lived there never reached an embedded user: the
 * preferences service set `data-mastodon-*` attributes and nothing reacted. Rendering this
 * (empty) component once puts the rules in the document, wherever the remote runs.
 * ViewEncapsulation.None is deliberate: the rules are scoped by their own `.hug-mastodon`
 * root selector, and must reach every child component under it.
 *
 * The host element MUST NOT take part in layout. The timeline's host is a CSS grid on wide
 * viewports, and an empty custom element that is its first child is still a grid item: it
 * took the first track, pushed the feed into the narrow companion track and dropped the
 * notifications column onto a second row. The rules are in the document's <style>, so the
 * host itself can be `display: none` without losing them.
 */
@Component({
  selector: 'hug-mastodon-appearance-styles',
  standalone: true,
  host: { style: 'display: none' },
  template: '',
  styleUrl: './appearance-rules.scss',
  encapsulation: ViewEncapsulation.None,
})
export class AppearanceStylesComponent {}
