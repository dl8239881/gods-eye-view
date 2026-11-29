import test from 'node:test';
import assert from 'node:assert/strict';
import {
  REDUCED_CABLE_DETAIL_QUERY,
  cableDetailForViewport,
} from './submarineCables.js';

test('phones and touch-only small screens build reduced cable detail', () => {
  assert.equal(
    cableDetailForViewport({ matchMedia: () => ({ matches: true }) }),
    'reduced',
  );
});

test('desktop viewports keep the full cable collection', () => {
  assert.equal(
    cableDetailForViewport({ matchMedia: () => ({ matches: false }) }),
    'full',
  );
});

test('a missing or throwing matchMedia falls back to full detail', () => {
  assert.equal(cableDetailForViewport(undefined), 'full');
  assert.equal(
    cableDetailForViewport({
      matchMedia: () => {
        throw new Error('unsupported');
      },
    }),
    'full',
  );
});

test('the reduced query covers small screens and coarse pointers', () => {
  assert.match(REDUCED_CABLE_DETAIL_QUERY, /max-width/);
  assert.match(REDUCED_CABLE_DETAIL_QUERY, /pointer: coarse/);
});
