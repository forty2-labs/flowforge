// The lifecycle of an entry, stored in its `status` column beside the `draft`
// and `published` JSON. See "An entry keeps its draft and its published
// snapshot in one row" in docs/decisions.md.

export const ENTRY_STATUSES = ['DRAFT', 'CHANGED', 'PUBLISHED', 'ARCHIVED'] as const;
export type EntryStatus = (typeof ENTRY_STATUSES)[number];

// Same labels as StatusMark in packages/ui, whose status names are these in
// lower case.
export const ENTRY_STATUS_LABELS: Record<EntryStatus, string> = {
  DRAFT: 'Draft',
  CHANGED: 'Unpublished changes',
  PUBLISHED: 'Published',
  ARCHIVED: 'Archived',
};

// What can happen to an entry. Phase 2 uses saveDraft, archive and restore;
// publish and unpublish arrive with phase 4.
export const ENTRY_EVENTS = ['saveDraft', 'publish', 'unpublish', 'archive', 'restore'] as const;
export type EntryEvent = (typeof ENTRY_EVENTS)[number];

// The status after an event, or null when the event is not allowed from that
// status (the API answers 409). Archiving also clears the published snapshot,
// so restoring always gives a draft and nothing reappears on the live site.
export function nextEntryStatus(status: EntryStatus, event: EntryEvent): EntryStatus | null {
  if (status === 'ARCHIVED') return event === 'restore' ? 'DRAFT' : null;
  switch (event) {
    case 'saveDraft':
      return status === 'DRAFT' ? 'DRAFT' : 'CHANGED';
    case 'publish':
      return 'PUBLISHED';
    case 'unpublish':
      return status === 'DRAFT' ? null : 'DRAFT';
    case 'archive':
      return 'ARCHIVED';
    case 'restore':
      return null;
  }
}

// Whether the entry has a published snapshot the live site and delivery API
// serve.
export function isLive(status: EntryStatus): boolean {
  return status === 'PUBLISHED' || status === 'CHANGED';
}
