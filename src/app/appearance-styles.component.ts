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
 */
@Component({
  selector: 'hug-mastodon-appearance-styles',
  standalone: true,
  template: '',
  styleUrl: './appearance-rules.scss',
  encapsulation: ViewEncapsulation.None,
})
export class AppearanceStylesComponent {}
