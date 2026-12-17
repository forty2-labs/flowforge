import { describe, expect, it } from 'vitest';
import { ENTRY_EVENTS, ENTRY_STATUSES, type EntryEvent, type EntryStatus, isLive, nextEntryStatus } from './entry-status.js';

describe('nextEntryStatus', () => {
  // Rows: current status. Columns: saveDraft, publish, unpublish, archive, restore.
  const table: Record<EntryStatus, (EntryStatus | null)[]> = {
    DRAFT: ['DRAFT', 'PUBLISHED', null, 'ARCHIVED', null],
    PUBLISHED: ['CHANGED', 'PUBLISHED', 'DRAFT', 'ARCHIVED', null],
    CHANGED: ['CHANGED', 'PUBLISHED', 'DRAFT', 'ARCHIVED', null],
    ARCHIVED: [null, null, null, null, 'DRAFT'],
  };

  for (const status of ENTRY_STATUSES) {
    ENTRY_EVENTS.forEach((event: EntryEvent, i) => {
      it(`${status} + ${event} → ${table[status][i] ?? 'refused'}`, () => {
        expect(nextEntryStatus(status, event)).toBe(table[status][i]);
      });
    });
  }

  it('walks a whole lifecycle', () => {
    let status: EntryStatus = 'DRAFT';
    const steps: EntryEvent[] = ['saveDraft', 'publish', 'saveDraft', 'publish', 'archive', 'restore'];
    const seen = steps.map((event) => (status = nextEntryStatus(status, event) ?? status));
    expect(seen).toEqual(['DRAFT', 'PUBLISHED', 'CHANGED', 'PUBLISHED', 'ARCHIVED', 'DRAFT']);
  });
});

describe('isLive', () => {
  it('is true only while a published snapshot is served', () => {
    expect(ENTRY_STATUSES.filter(isLive)).toEqual(['CHANGED', 'PUBLISHED']);
  });
});
