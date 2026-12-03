import { TestBed } from '@angular/core/testing';
import { Component } from '@angular/core';
import { Router, provideRouter } from '@angular/router';
import { MastodonNavComponent } from './mastodon-nav.component';
import { MASTODON_ROUTES } from './mastodon.routes';

describe('MastodonNavComponent', () => {
  it('links every top-level page, so none is reachable only by typing its URL', async () => {
    await TestBed.configureTestingModule({ imports: [MastodonNavComponent], providers: [provideRouter([])] }).compileComponents();
    const fixture = TestBed.createComponent(MastodonNavComponent);
    fixture.detectChanges();
    const el = fixture.nativeElement as HTMLElement;
    const linked = new Set(fixture.componentInstance.items.map((i) => i.path));
    const topLevel = MASTODON_ROUTES.map((r) => r.path ?? '').filter((p) => p && !p.includes(':') && !p.includes('/'));
    // tags/status/account are reached from posts; every other static route needs a link here
    for (const p of topLevel) expect(linked.has(p)).withContext(`route '${p}' has a nav link`).toBeTrue();
    expect(el.querySelectorAll('nav a').length).toBe(fixture.componentInstance.items.length);
    expect(el.querySelector('nav')!.getAttribute('aria-label')).toBe('Mastodon sections');
  });

  it('marks the current section with aria-current for screen readers', async () => {
    @Component({ standalone: true, template: '' })
    class Blank {}
    await TestBed.configureTestingModule({
      imports: [MastodonNavComponent],
      providers: [provideRouter([{ path: 'local', component: Blank }, { path: '**', component: Blank }])],
    }).compileComponents();
    await TestBed.inject(Router).navigateByUrl('/local');
    const fixture = TestBed.createComponent(MastodonNavComponent);
    fixture.detectChanges();
    await fixture.whenStable();
    fixture.detectChanges();
    const current = (fixture.nativeElement as HTMLElement).querySelectorAll('nav a[aria-current="page"]');
    expect(current.length).toBe(1);
    expect(current[0].textContent!.trim()).toBe('Local');
  });
});
