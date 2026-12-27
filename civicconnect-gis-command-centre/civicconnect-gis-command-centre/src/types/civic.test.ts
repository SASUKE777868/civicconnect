import { describe, expect, it } from 'vitest';
import {
  SEED_ISSUES,
  formatDate,
  mapCategoryToDept,
  mapDeptLabelToCategory,
  mapFirestoreStatus,
  mapUiStatusToFirestore,
  slug,
} from './civic';
import { detectDuplicateComplaint, runAiTriage } from '../services/civicBackend';

describe('Civic domain mappers', () => {
  it('maps Firestore categories to municipal departments', () => {
    expect(mapCategoryToDept('road_pothole')).toBe('Roads & Infrastructure');
    expect(mapCategoryToDept('garbage')).toBe('Sanitation');
    expect(mapCategoryToDept('water_supply')).toBe('Water Supply');
    expect(mapCategoryToDept('street_light')).toBe('Electrical');
    expect(mapCategoryToDept('unknown')).toBe('Municipal General');
  });

  it('maps UI department labels back to Firestore categories', () => {
    expect(mapDeptLabelToCategory('Road / Infrastructure')).toBe('road_pothole');
    expect(mapDeptLabelToCategory('Sanitation')).toBe('garbage');
    expect(mapDeptLabelToCategory('Drainage')).toBe('drainage');
    expect(mapDeptLabelToCategory('Public Facility')).toBe('other');
  });

  it('maps Firestore and UI statuses bidirectionally across full 6-stage lifecycle', () => {
    expect(mapFirestoreStatus('submitted')).toBe('Pending');
    expect(mapFirestoreStatus('under_review')).toBe('Verified');
    expect(mapFirestoreStatus('assigned')).toBe('Assigned');
    expect(mapFirestoreStatus('in_progress')).toBe('In Progress');
    expect(mapFirestoreStatus('resolved')).toBe('Resolved');
    expect(mapFirestoreStatus('closed')).toBe('Confirmed');

    expect(mapUiStatusToFirestore('Pending')).toBe('submitted');
    expect(mapUiStatusToFirestore('Verified')).toBe('under_review');
    expect(mapUiStatusToFirestore('Assigned')).toBe('assigned');
    expect(mapUiStatusToFirestore('In Progress')).toBe('in_progress');
    expect(mapUiStatusToFirestore('Resolved')).toBe('resolved');
    expect(mapUiStatusToFirestore('Confirmed')).toBe('closed');
  });

  it('runs AI triage and detects nearby duplicate complaints', () => {
    const triage = runAiTriage('Live wire sparks near school road streetlight');
    expect(triage.suggestedCategory).toBe('street_light');
    expect(triage.priority).toBe('Critical');

    const dup = detectDuplicateComplaint(
      {
        description: 'Deep pothole near main junction causing traffic slowdown',
        category: 'road_pothole',
        latitude: 16.5066,
        longitude: 80.6486,
        ward: 'Ward 14',
      },
      SEED_ISSUES,
    );
    expect(dup).not.toBeNull();
    expect(dup?.complaintId).toBe('CC-2026-00142');
  });

  it('creates clean CSS slugs and parses ISO date strings', () => {
    expect(slug('In Progress')).toBe('in-progress');
    const parsed = formatDate('2026-12-01T10:00:00.000Z');
    expect(parsed.ms).toBeGreaterThan(0);
    expect(parsed.label).not.toBe('Just now');
  });
});
