import { TestBed } from '@angular/core/testing';
import { AppearanceStylesComponent } from './appearance-styles.component';

describe('AppearanceStylesComponent', () => {
  it('takes no part in layout, so it cannot occupy a track of the timeline grid', () => {
    const fixture = TestBed.createComponent(AppearanceStylesComponent);
    fixture.detectChanges();
    const host = fixture.nativeElement as HTMLElement;
    expect(getComputedStyle(host).display).toBe('none');
  });
});
