import test from 'node:test';
import assert from 'node:assert/strict';
import { standaloneAssetBaseUrl } from './assetBase.js';

test('uses the app HTTP(S) origin for scene assets', () => {
  assert.equal(
    standaloneAssetBaseUrl({
      appBaseUrl: 'https://example.test/app/?token=discarded',
      documentBaseUrl: 'file:///app/index.html',
    }),
    'https://example.test/scene-assets/',
  );
});

test('uses the public HTTPS asset origin for a file-based iOS WebView', () => {
  assert.equal(
    standaloneAssetBaseUrl({
      appBaseUrl: undefined,
      documentBaseUrl: 'file:///private/app/www/index.html',
      locationHost: '',
    }),
    'https://godseyeview.ai/scene-assets/',
  );
});

test('maps a localhost custom WebView origin to HTTPS localhost', () => {
  assert.equal(
    standaloneAssetBaseUrl({
      appBaseUrl: undefined,
      documentBaseUrl: 'app://localhost/index.html',
      locationHost: 'localhost',
    }),
    'https://localhost/scene-assets/',
  );
});
