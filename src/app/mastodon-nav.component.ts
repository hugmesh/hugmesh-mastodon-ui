import { Component } from '@angular/core';
import { RouterLink, RouterLinkActive } from '@angular/router';
import { mountRoute } from './mount-route';

/** One section of the Mastodon/Akkoma UI. */
export interface MastodonNavItem { path: string; label: string; }

/**
 * Section navigation for the Mastodon/Akkoma UI. Every top-level page below used to be reachable
 * only by typing its URL: Local and Public timelines, Explore, Search, Notifications, Direct
 * messages, Favourites, Bookmarks and Lists had no link from anywhere. Links are RELATIVE to the
 * remote's mount point, so they are right under the host shell and standalone (see mount-route.ts).
 */
@Component({
  selector: 'hug-mastodon-nav',
  standalone: true,
  imports: [RouterLink, RouterLinkActive],
  template: `
    <nav class="mastodon-nav" aria-label="Mastodon sections" data-testid="mastodon-nav">
      <ul>
        @for (item of items; track item.path) {
          <li>
            <a [routerLink]="[item.path]" [relativeTo]="mount" routerLinkActive="is-active" ariaCurrentWhenActive="page"
               [routerLinkActiveOptions]="{ exact: true }" [attr.data-testid]="'mnav-' + item.path">{{ item.label }}</a>
          </li>
        }
      </ul>
    </nav>
  `,
  styles: [`
    .mastodon-nav ul { display: flex; flex-wrap: wrap; gap: .25rem .5rem; list-style: none; padding: 0; margin: 0 0 .75rem; }
    .mastodon-nav a { display: inline-block; padding: .2rem .6rem; border: 1px solid transparent; border-radius: 12px; text-decoration: none; color: inherit; }
    .mastodon-nav a:hover, .mastodon-nav a:focus-visible { border-color: currentColor; }
    .mastodon-nav a.is-active { border-color: currentColor; font-weight: 600; }
  `],
})
export class MastodonNavComponent {
  readonly mount = mountRoute();
  readonly items: readonly MastodonNavItem[] = [
    { path: 'home', label: 'Home' },
    { path: 'local', label: 'Local' },
    { path: 'public', label: 'Federated' },
    { path: 'explore', label: 'Explore' },
    { path: 'search', label: 'Search' },
    { path: 'notifications', label: 'Notifications' },
    { path: 'direct', label: 'Direct messages' },
    { path: 'favourites', label: 'Favourites' },
    { path: 'bookmarks', label: 'Bookmarks' },
    { path: 'lists', label: 'Lists' },
  ];
}
