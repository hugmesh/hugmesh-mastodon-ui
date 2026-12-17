import { FitInViewportDirective } from './fit-in-viewport.directive';
import { Component, EventEmitter, Input, OnInit, Output, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { MastodonService, Status } from './mastodon.service';

type Outcome = { kind: 'status' | 'alert'; text: string } | null;

/**
 * Per-post "…" menu. The only controls that act on ONE POST (the ⚙ Actions menu next to it is
 * about the author's account): copy link; for your own posts pin/unpin, mute/unmute the
 * conversation and delete (inline confirmation, no dialog); for anyone else's, report to the
 * moderators with an optional note. Results are inline text (role=status / role=alert).
 */
@Component({
  selector: 'hug-mastodon-status-menu',
  standalone: true,
  imports: [CommonModule, FormsModule, FitInViewportDirective],
  templateUrl: './status-menu.component.html',
  styleUrl: './status-menu.component.scss',
})
export class StatusMenuComponent implements OnInit {
  private readonly mastodon = inject(MastodonService);
  private static seq = 0;
  readonly panelId = `status-menu-${StatusMenuComponent.seq++}`;

  @Input({ required: true }) status!: Status;
  @Output() readonly deleted = new EventEmitter<string>();
  @Output() readonly changed = new EventEmitter<Status>();

  readonly open = signal(false);
  readonly busy = signal(false);
  readonly mine = signal(false);
  readonly confirmingDelete = signal(false);
  readonly reporting = signal(false);
  readonly note = signal('');
  readonly outcome = signal<Outcome>(null);

  async ngOnInit(): Promise<void> {
    const me = await this.mastodon.currentAccount();
    this.mine.set(!!me && me.id === this.status.account.id);
  }

  toggle(): void {
    this.open.update((v) => !v);
    this.outcome.set(null);
    this.confirmingDelete.set(false);
    this.reporting.set(false);
  }

  async copyLink(): Promise<void> {
    const link = this.status.url || this.status.uri;
    try {
      await navigator.clipboard.writeText(link);
      this.outcome.set({ kind: 'status', text: 'Link copied.' });
    } catch {
      this.outcome.set({ kind: 'alert', text: `Could not copy automatically. The link is ${link}` });
    }
  }

  private async run(ok: string, fail: string, fn: () => Promise<void>): Promise<boolean> {
    this.busy.set(true);
    this.outcome.set(null);
    try {
      await fn();
      this.outcome.set({ kind: 'status', text: ok });
      return true;
    } catch {
      this.outcome.set({ kind: 'alert', text: fail });
      return false;
    } finally {
      this.busy.set(false);
    }
  }

  async togglePin(): Promise<void> {
    const pin = !this.status.pinned;
    await this.run(pin ? 'Pinned to your profile.' : 'Unpinned.', 'Could not change the pin. Only public or unlisted posts of yours can be pinned.', async () => {
      this.changed.emit(pin ? await this.mastodon.pinStatus(this.status.id) : await this.mastodon.unpinStatus(this.status.id));
    });
  }

  async toggleMuteConversation(): Promise<void> {
    const mute = !this.status.muted;
    await this.run(mute ? 'Conversation muted: no more notifications from it.' : 'Conversation unmuted.', 'Could not change the conversation mute.', async () => {
      this.changed.emit(mute ? await this.mastodon.muteConversation(this.status.id) : await this.mastodon.unmuteConversation(this.status.id));
    });
  }

  /** Two steps: first press asks, second deletes. */
  async deletePost(): Promise<void> {
    if (!this.confirmingDelete()) {
      this.confirmingDelete.set(true);
      return;
    }
    const done = await this.run('Post deleted.', 'Could not delete the post.', () => this.mastodon.deleteStatus(this.status.id));
    this.confirmingDelete.set(false);
    if (done) this.deleted.emit(this.status.id);
  }

  startReport(): void {
    this.reporting.set(true);
  }

  async sendReport(): Promise<void> {
    const done = await this.run(
      'Reported. The moderators will see it in their report queue.',
      'Could not send the report.',
      () => this.mastodon.reportStatus(this.status.account.id, this.status.id, this.note().trim()),
    );
    if (done) {
      this.reporting.set(false);
      this.note.set('');
    }
  }
}
