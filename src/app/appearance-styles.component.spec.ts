import { TestBed } from '@angular/core/testing';
import { AppearanceStylesComponent } from './appearance-styles.component';

/**
 * Regression: the per-user appearance rules must travel with the remote's own JS.
 * They once lived in the global styles.scss, which the host shell never loads, so an
 * embedded user's choices set data-mastodon-* attributes that nothing reacted to.
 */
describe('AppearanceStylesComponent', () => {
  it('puts the data-mastodon-* rules in the document when it is rendered', () => {
    TestBed.createComponent(AppearanceStylesComponent).detectChanges();
    const css = Array.from(document.querySelectorAll('style'))
      .map((s) => s.textContent ?? '')
      .join('\n');
    expect(css).toContain('data-mastodon-theme');
    expect(css).toContain('data-mastodon-density');
    expect(css).toContain('data-mastodon-chat-shape');
  });

  it('is not unscoped: every rule keys off the remote roots, never the bare document', () => {
    TestBed.createComponent(AppearanceStylesComponent).detectChanges();
    const mine = Array.from(document.querySelectorAll('style'))
      .map((s) => s.textContent ?? '')
      .filter((t) => t.includes('data-mastodon-theme'))
      .join('\n');
    // No selector may start with a bare [data-mastodon-…] (that would style any element).
    expect(/(^|[},]\s*)\[data-mastodon-/.test(mine)).toBeFalse();
  });
});
