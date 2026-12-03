import { Component, OnInit, computed, signal, inject } from '@angular/core';

import { ActivatedRoute } from '@angular/router';
import { MastodonService, Status, Context } from './mastodon.service';
import { TootCardComponent } from './toot-card.component';
import { ComposeBoxComponent } from './compose-box.component';

/** Mastodon Status (thread) feature: focused status with ancestors above and
 *  descendants below, plus an inline reply composer prefilled with in_reply_to_id. */
@Component({
  selector: 'hug-mastodon-status-detail',
  standalone: true,
  imports: [TootCardComponent, ComposeBoxComponent],
  templateUrl: './status-detail.component.html',
  styleUrl: './status-detail.component.scss',
})
export class StatusDetailComponent implements OnInit {
  private readonly mastodon = inject(MastodonService);
  private readonly route = inject(ActivatedRoute);

  readonly focused = signal<Status | null>(null);
  readonly context = signal<Context>({ ancestors: [], descendants: [] });
  readonly loading = signal(false);

  /** id -> status for everything on screen, to resolve who each reply answers. */
  private readonly byId = computed(() => {
    const m = new Map<string, Status>();
    const f = this.focused();
    if (f) m.set(f.id, f);
    for (const x of [...this.context().ancestors, ...this.context().descendants]) m.set(x.id, x);
    return m;
  });

  /** The @acct a status answers, from the parent shown in this thread. */
  parentAcct(s: Status): string {
    const parent = s.in_reply_to_id ? this.byId().get(s.in_reply_to_id) : undefined;
    return (parent?.reblog ?? parent)?.account.acct ?? '';
  }

  /** Nesting depth of a reply below the focused post (1 = direct reply), capped for layout. */
  depth(s: Status): number {
    const focusedId = this.focused()?.id;
    let d = 0;
    let cur: Status | undefined = s;
    while (cur?.in_reply_to_id && cur.id !== focusedId && d < 12) {
      d++;
      if (cur.in_reply_to_id === focusedId) break;
      cur = this.byId().get(cur.in_reply_to_id);
    }
    return Math.min(d, 6);
  }

  /** The id of the focused status (from the `:id` route param). */
  private statusId = '';

  /**
   * Track-by for ancestor and descendant lists.
   *
   * @param _ - Unused list index.
   * @param s - The status item.
   * @returns The status's string id.
   */
  trackId = (_: number, s: Status): string => s.id;

  /**
   * Subscribe to the `:id` route param and load the thread on navigation.
   * Fetches the focused status and its context in parallel.
   */
  ngOnInit(): void {
    this.route.paramMap.subscribe((p) => {
      const id = p.get('id');
      if (id) {
        this.statusId = id;
        this.load().catch((err: unknown) => console.error('Failed to load status thread', err));
      }
    });
  }

  /**
   * Fetch the focused status and its thread context in parallel.
   * Calls GET /api/v1/statuses/{id} and GET /api/v1/statuses/{id}/context.
   */
  private async load(): Promise<void> {
    this.loading.set(true);
    try {
      // Parallel fetch for faster thread rendering.
      const [status, ctx] = await Promise.all([
        this.mastodon.getStatus(this.statusId),
        this.mastodon.getContext(this.statusId),
      ]);
      this.focused.set(status);
      this.context.set(ctx);
    } finally {
      this.loading.set(false);
    }
  }

  /**
   * Refresh the thread context after the user posts a reply so the new reply
   * appears in the descendants list.
   * Calls GET /api/v1/statuses/{id}/context.
   */
  async onReplyPosted(): Promise<void> {
    const ctx = await this.mastodon.getContext(this.statusId);
    this.context.set(ctx);
  }
}
