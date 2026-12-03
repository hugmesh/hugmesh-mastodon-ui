import { ComponentFixture, TestBed } from '@angular/core/testing';
import { StatusMenuComponent } from './status-menu.component';
import { MastodonService, Status } from './mastodon.service';

function st(over: Partial<Status> = {}): Status {
  return { id: '5', uri: 'https://x/5', url: 'https://x/@a/5', account: { id: 'a1', acct: 'alice' }, pinned: false, muted: false, ...over } as unknown as Status;
}

describe('StatusMenuComponent', () => {
  let fixture: ComponentFixture<StatusMenuComponent>;
  let svc: jasmine.SpyObj<MastodonService>;

  async function setup(status: Status, meId: string | null) {
    svc = jasmine.createSpyObj<MastodonService>('MastodonService', [
      'currentAccount', 'deleteStatus', 'pinStatus', 'unpinStatus', 'muteConversation', 'unmuteConversation', 'reportStatus',
    ]);
    svc.currentAccount.and.resolveTo(meId ? ({ id: meId } as never) : null);
    svc.deleteStatus.and.resolveTo();
    svc.reportStatus.and.resolveTo();
    svc.pinStatus.and.resolveTo(st({ pinned: true }));
    await TestBed.configureTestingModule({ imports: [StatusMenuComponent], providers: [{ provide: MastodonService, useValue: svc }] }).compileComponents();
    fixture = TestBed.createComponent(StatusMenuComponent);
    fixture.componentInstance.status = status;
    fixture.detectChanges();
    await fixture.whenStable();
    (fixture.nativeElement.querySelector('[data-testid="status-menu-trigger"]') as HTMLElement).click();
    fixture.detectChanges();
  }
  const q = (id: string) => fixture.nativeElement.querySelector(`[data-testid="${id}"]`) as HTMLButtonElement | null;
  const flush = async () => { await fixture.whenStable(); fixture.detectChanges(); };

  it('offers pin, mute and delete on my own post, and no report', async () => {
    await setup(st(), 'a1');
    expect(q('status-pin')).not.toBeNull();
    expect(q('status-mute-convo')).not.toBeNull();
    expect(q('status-delete')).not.toBeNull();
    expect(q('status-report')).toBeNull();
  });

  it("offers copy link and report, but not delete, on someone else's post", async () => {
    await setup(st(), 'me');
    expect(q('status-copy-link')).not.toBeNull();
    expect(q('status-report')).not.toBeNull();
    expect(q('status-delete')).toBeNull();
    expect(q('status-pin')).toBeNull();
  });

  it('deleting asks first and sends nothing until confirmed, then emits deleted', async () => {
    await setup(st(), 'a1');
    const deleted: string[] = [];
    fixture.componentInstance.deleted.subscribe((id) => deleted.push(id));
    q('status-delete')!.click(); fixture.detectChanges();
    expect(svc.deleteStatus).not.toHaveBeenCalled();
    q('status-delete-confirm')!.click(); await flush();
    expect(svc.deleteStatus).toHaveBeenCalledOnceWith('5');
    expect(deleted).toEqual(['5']);
  });

  it('cancelling the delete confirmation sends nothing', async () => {
    await setup(st(), 'a1');
    q('status-delete')!.click(); fixture.detectChanges();
    q('status-delete-cancel')!.click(); fixture.detectChanges();
    expect(svc.deleteStatus).not.toHaveBeenCalled();
    expect(q('status-delete')).not.toBeNull();
  });

  it('a failed delete says so and does not emit deleted', async () => {
    await setup(st(), 'a1');
    svc.deleteStatus.and.rejectWith(new Error('500'));
    const deleted: string[] = [];
    fixture.componentInstance.deleted.subscribe((id) => deleted.push(id));
    q('status-delete')!.click(); fixture.detectChanges();
    q('status-delete-confirm')!.click(); await flush();
    expect(q('status-menu-outcome')!.getAttribute('role')).toBe('alert');
    expect(deleted).toEqual([]);
  });

  it('reports with the typed note', async () => {
    await setup(st(), 'me');
    q('status-report')!.click(); fixture.detectChanges();
    fixture.componentInstance.note.set('spam');
    q('status-report-send')!.click(); await flush();
    expect(svc.reportStatus).toHaveBeenCalledOnceWith('a1', '5', 'spam');
    expect(q('status-menu-outcome')!.textContent).toContain('Reported');
  });

  it('pins and emits the updated status', async () => {
    await setup(st(), 'a1');
    const got: Status[] = [];
    fixture.componentInstance.changed.subscribe((s) => got.push(s));
    q('status-pin')!.click(); await flush();
    expect(svc.pinStatus).toHaveBeenCalledOnceWith('5');
    expect(got[0].pinned).toBeTrue();
  });
});
